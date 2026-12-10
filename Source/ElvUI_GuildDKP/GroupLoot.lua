local _,A=...
local pending,serial={},0
local terminal,terminalOrder={},{}
local frame=CreateFrame('Frame')
local nextTick=0
local function actor()return UnitGUID and UnitGUID('player')or A.Name(A.Viewer())end
local function hidePopup(id)
 if StaticPopup_Hide then pcall(StaticPopup_Hide,'CONFIRM_LOOT_ROLL',id)end
 local e=_G.ElvUI and _G.ElvUI[1]
 if e and e.StaticPopup_Hide then pcall(e.StaticPopup_Hide,e,'CONFIRM_LOOT_ROLL',id)end
end
local function finishNativeObservation(i)
 local s=A.Active();if not i or not s or not s.roles or A.sim or s.id~=i.sessionID or s.roles.epoch~=i.rolesEpoch then return end
 local d=i.drop and A.FindDrop(s,i.drop);if not d or d.pending or d.custodyPending or d.status=='AWARDED'then return end
 local route=A.MandatoryLootRoute(s,d)
 if route=='NATIVE'or route=='DE'or route=='GUILD_BANK'then
  d.nativeOnly=true;d.nativeCompleted='NATIVE_ROLL_ENDED';d.status='CLOSED';d.closedAt=time()
  d.disposition=route=='DE'and'DE_PENDING'or route
  A.Touch(s);A.Publish(d)
 end
end
local function clear(id,ended)
 if ended then finishNativeObservation(pending[id])end
 if not terminal[id]then
  if #terminalOrder>=64 then terminal[table.remove(terminalOrder,1)]=nil end
  terminalOrder[#terminalOrder+1]=id
 end
 terminal[id]=GetTime()+2
 pending[id]=nil;hidePopup(id)
 if not next(pending)then frame:SetScript('OnUpdate',nil)end
end
local function context()
 local s=A.Active();local p=s and s.lm
 local valid=s and s.protocol==3 and s.active and s.rolesAccepted and A.HasLootPolicy(s)and A.LMContextValid(s)
 local lm=valid and A.GetRoster()[A.Name(s.roles.lm)]
 if not lm or lm.unit and UnitIsConnected and not UnitIsConnected(lm.unit)then valid=false end
 return s,p,valid and true or false
end
function A.NativeRollDecision(id)
 if pending[id]and pending[id].manual then return {state='MANUAL',reason='MANUAL_CHOICE'}end
 local s,p,valid=context()
 local link=GetLootRollItemLink and GetLootRollItemLink(id);local item=A.ItemID(link)
 local _,_,_,q,bop,need,greed,de=GetLootRollItemInfo(id)
 q=q or item and select(3,GetItemInfo(item))
 local mode=p and p.groupDistribution
 local equipment,boe
 if item and GetItemInfo(item)then equipment=A.LMDisenchantable(item)and true or false end
 if bop then boe=false elseif item and mode=='NATIVE_NEED'then boe=A.RaidItemIsBoE(item)end
 local choice=A.DecideNativeLoot({method=GetLootMethod(),valid=valid,simulation=A.sim~=nil and A.sim~=false,
  mode=mode,quality=q,bop=bop,boe=boe,equipment=equipment,
  currency=item and A.IsCurrencyItem(item),material=item and A.IsDisenchantMaterial(item),
  lm=s and s.roles and A.Name(s.roles.lm)==A.Name(A.Viewer()),optIn=A.Prefs().autoPassToLM==true,
  collect=p and p.autoCollect,canNeed=need,canGreed=greed,canDE=de})
 choice.itemID=item;choice.sessionID=s and s.id;choice.rolesEpoch=s and s.roles and s.roles.epoch
 choice.policyRevision=p and p.revision;choice.actorGUID=actor()
 -- An older consumer cannot yield its own green-BoE autoRoll. Never add a
 -- competing native choice; leave the incompatible local automation visible.
 local e=_G.ElvUI and _G.ElvUI[1]
 if choice.state=='DKP'and e and e.db and e.db.general.autoRoll and q==2 and not bop then
  local ok,m=pcall(e.GetModule,e,'Misc');if not ok or not m or m.nativeRollOwnerBridge~=1 then choice.state='MANUAL';choice.rollType=nil;choice.reason='ELVUI_AUTO_ROLL_CONFLICT'end
 end
 return choice
end
local function current(intent)
 local s,p,valid=context()
 return valid and not A.sim and s.id==intent.sessionID and s.roles.epoch==intent.rolesEpoch and
  (p.revision or 0)==intent.policyRevision and actor()==intent.actorGUID and GetLootMethod()=='group'and
  A.ItemID(GetLootRollItemLink(intent.id))==intent.item
end
local function observe(intent)
 local s=A.Active();if not A.IsHost()or not current(intent)then return end
 local _,label,count,q,bop,_,_,_,_,_,deReason=GetLootRollItemInfo(intent.id)
 if not q or q<2 or q>4 or A.IsCurrencyItem(intent.item)or A.IsDisenchantMaterial(intent.item)then return end
 for _,d in ipairs(s.drops)do if d.localRollActor==intent.actorGUID and d.localRollID==intent.id and d.item==intent.item then intent.drop=d.id;return end end
 local d=A.Drop(s,intent.item,GetLootRollItemLink(intent.id)or label,'Group Loot')
 d.quality=q;d.quantity=count or 1;d.nativeBOP=bop;d.raidSession=s.id;d.observedAt=time();d.provenance='GROUP_ORIGIN'
 d.inspectionComplete=true;d.localRollActor=intent.actorGUID;d.localRollID=intent.id
 if deReason==3 then d.logDisenchantable=false end
 intent.drop=d.id;A.Publish(d)
 if A.RecordCanonicalLoot then A.RecordCanonicalLoot(s,d)end
end
function A.NotifyManualNativeRoll(id,kind)
 if type(id)~='number'or not A.Number(kind,0,3)then return false end
 local i=pending[id];if not i then return false end
 -- Keep a tombstone until terminal/expiry so duplicate START cannot re-arm.
 i.manual=true;i.confirm=nil;hidePopup(id);return true
end
function A.GroupLootTick()
 if GetTime()<nextTick then return end;nextTick=GetTime()+.05
 for id,i in pairs(pending)do
  if GetTime()>=i.expires or not current(i)then clear(id,GetTime()>=i.expires)
  elseif not i.manual then
   if not i.drop then observe(i)end
   if i.confirm and i.sent and i.confirm==i.kind then
    local kind=i.confirm;i.confirm=nil;i.confirmed=true
    if ConfirmLootRoll then pcall(ConfirmLootRoll,id,kind)end
    hidePopup(id)
   elseif not i.sent then
    local choice=A.NativeRollDecision(id)
    if choice.state=='DKP'and choice.rollType~=nil then
     i.kind=choice.rollType;i.sent=true -- native callbacks can be synchronous
     local ok=pcall(RollOnLoot,id,i.kind)
     if not ok then i.manual=true;i.error='NATIVE_REJECTED'end
    elseif choice.state~='DKP'then i.manual=true end
   end
  end
 end
 if not next(pending)then frame:SetScript('OnUpdate',nil)end
end
local function wake()nextTick=0;frame:SetScript('OnUpdate',function()A.GroupLootTick()end)end
function A.GroupLootEvent(event,id,value)
 if event=='START_LOOT_ROLL'then
  if terminal[id]and terminal[id]>GetTime()then return end
  if pending[id]then return end
  local decision=A.NativeRollDecision(id)
  if decision.state=='NONE'or not decision.itemID then return end
  local s,p,valid=context();if not valid or A.sim then return end
  local count=0;for _ in pairs(pending)do count=count+1 end;if count>=64 then return end
  local left=GetLootRollTimeLeft and GetLootRollTimeLeft(id)or value
  if type(left)~='number'or left<=0 then return end
  serial=serial+1
  pending[id]={id=id,item=decision.itemID,sessionID=s.id,rolesEpoch=s.roles.epoch,policyRevision=p.revision or 0,
   actorGUID=actor(),generation=serial,expires=GetTime()+math.min(left,tonumber(value)or left)/1000,
   manual=decision.state=='MANUAL'}
  observe(pending[id]);wake()
 elseif event=='CONFIRM_LOOT_ROLL'or event=='CONFIRM_DISENCHANT_ROLL'then
  local i=pending[id];local kind=tonumber(value)or(event=='CONFIRM_DISENCHANT_ROLL'and 3)
  if i and i.sent and not i.manual and not i.confirmed and i.kind==kind and current(i)then i.confirm=kind;wake()end
 elseif event=='CANCEL_LOOT_ROLL'then clear(id,true)
 elseif event=='PLAYER_ENTERING_WORLD'then for key in pairs(pending)do clear(key)end;terminal={};terminalOrder={}
 else if next(pending)then wake()end end
end
for _,event in ipairs({'START_LOOT_ROLL','CONFIRM_LOOT_ROLL','CONFIRM_DISENCHANT_ROLL','CANCEL_LOOT_ROLL','GET_ITEM_INFO_RECEIVED','PLAYER_ENTERING_WORLD','RAID_ROSTER_UPDATE','PARTY_MEMBERS_CHANGED'})do frame:RegisterEvent(event)end
frame:SetScript('OnEvent',function(_,event,...)A.GroupLootEvent(event,...)end)
