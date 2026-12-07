local function __m(value) local L=_G["ElvUI_GuildDKP_DocumentationLocale"];return L and L:Source(value)or value end
local _,A=...
local E=ElvUI[1]
local cache,bagLinks,owned={},nil,{}
local jobs,jobOrder={},{}
local revision=0
local osInventory,baselineContexts=nil,{}
local baselineCount=0
local itemRequests,itemQueue,itemOrder={}, {}, {}
local itemReader,nextItemQuery=nil,0
function A.RequestBidItem(id)
 local request=itemRequests[id]
 if not request then
  if #itemOrder>=512 then itemRequests[table.remove(itemOrder,1)]=nil end
  request={attempts=0};itemRequests[id]=request;itemOrder[#itemOrder+1]=id
 end
 if not request.queued and request.attempts<3 and #itemQueue<128 then
  request.queued=true;itemQueue[#itemQueue+1]=id
 end
end
function A.PumpBidItemRequests()
 if GetTime()<nextItemQuery or not itemQueue[1] then return end
 nextItemQuery=GetTime()+0.2
 local id=table.remove(itemQueue,1);local request=itemRequests[id]
 if not request then return end
 request.queued=nil;request.attempts=request.attempts+1
 itemReader=itemReader or CreateFrame('GameTooltip','MortoizeGuildDKP_ItemQuery',UIParent,'GameTooltipTemplate')
 itemReader:SetOwner(UIParent,'ANCHOR_NONE')
 itemReader:SetHyperlink('item:'..id);itemReader:Hide()
end
function A.InitializeBidderSettings(s)
 s.bidder=s.bidder or {MS={min=10,max=100,step=10},OS={min=10,max=100,step=10}}
 for _,spec in ipairs({'MS','OS'}) do
  s.bidder[spec]=s.bidder[spec] or {min=10,max=100,step=10}
 end
 s.tiers=s.tiers or {[7]=true,[8]=true,[9]=true,[10]=true}
 s.osProfile=s.osProfile or 'NONE'
 -- Old ANY/WISH preferences never grant new automatic bidding permission.
 s.bidderVersion=1
end
function A.BidRule(item,spec)
 local prefs=A.Prefs();A.InitializeBidderSettings(prefs)
 local saved=A.Watch(prefs,item,spec)
 local scoped=prefs.wishlist[item] and prefs.wishlist[item][spec]==saved
 for _,provider in ipairs({'Merfin','Atlas'}) do
  if prefs.lists[provider] and prefs.lists[provider][spec]==saved then scoped=true end
 end
 local default=prefs.bidder[spec] or prefs.bidder.MS
 return {min=saved and saved.min or default.min,max=saved and saved.max or default.max,
  step=saved and saved.step and saved.step>0 and saved.step or default.step,auto=scoped and saved and saved.auto==true or false}
end
function A.ValidBidRule(r)
 return r and A.Number(r.min,1) and A.Number(r.max,r.min) and A.Number(r.step,1) and true or false
end
function A.BidDecision(rule,round,leader,own,balance)
 if not A.ValidBidRule(rule) then return nil,'INVALID' end
 if round.mode~='DKP' or round.phase~='OPEN' or round.passed==true or round.paused then return nil,'CLOSED' end
 if leader and A.Name(leader.character)==A.Name(A.Viewer()) then return nil,'LEADING' end
 if leader and own and leader.amount<=own then return nil,'WAIT' end
 local unit=round.unit or 1
 local nextAmount=leader and math.max(rule.min,leader.amount+math.max(rule.step,round.step or 1)) or math.max(rule.min,round.opening)
 nextAmount=math.ceil(nextAmount/unit)*unit
 if balance==nil then return nil,'BALANCE' end
 local limit=math.min(rule.max,math.max(0,balance),round.maximum and round.maximum>0 and round.maximum or math.huge)
 if nextAmount>limit then return nil,'LIMIT',nextAmount end
 return nextAmount,'BID'
end
function A.BidderBalance(s,request)
 if s and s.protocol==3 and not A.sim and A.ResolveBank then
  local resolved=A.ResolveBank(A.Viewer(),true)
  if resolved then return resolved.net,resolved.bank,resolved.spent or (A.CurrentRaidSpend and A.CurrentRaidSpend(resolved.bank,s.id))or 0 end
  if request and A.RequestFinanceBalance then A.RequestFinanceBalance(A.Viewer())end
  return nil,s.private and s.private.bank,0
 end
 if not s or not s.legacy or A.sim then return A.MyBalance() end
 local balance,bank=A.OfficerBalance(A.Viewer())
 if balance~=nil then return balance,bank,0 end
 local q=A.balanceQuery;local saved=A.ownBalance
 if saved and saved.round==s.round.id and saved.host==A.Name(s.host) and GetTime()-saved.at<=10 then
  return saved.net,saved.bank,0
 end
 if q and q.kind=='PEER' and GetTime()-q.at<5 then return nil,nil,0 end
 if request and (not q or q.round~=s.round.id or GetTime()-q.at>=5) then
  local attempts=q and q.round==s.round.id and q.attempts or 0
  if attempts>=3 then return nil,nil,0 end
  A.balanceQuery={round=s.round.id,host=A.Name(s.host),at=GetTime(),attempts=attempts+1,kind='SELF'}
  SendChatMessage('?dkp','WHISPER',nil,s.host)
 end
 return nil,nil,0
end
function A.ObserveBidderBalance(text,sender)
 local s=A.legacy;local q=A.balanceQuery
 if not s or not q or q.round~=s.round.id or q.host~=A.Name(sender) or GetTime()-q.at>10 then return end
 local bank,net=text:match('^Main/DKP bank: ([^,]+), Nettó: (%-?%d+), Bruttó: %d+$')
 if not bank then bank,net=text:match('^Main/DKP bank: ([^,]+), Net: (%-?%d+), Gross: %d+$') end
 net=A.Number(net,-1000000)
 if bank and net then
  if q.kind=='PEER' then
   local expected=A.PersonMain and A.PersonMain(q.target) or q.target
   local binding=A.book and A.book.directory and A.book.directory[q.target]
   if binding and binding.state=='APPROVED' then expected=binding.bank end
   if A.Name(bank)~=A.Name(expected) then
    A.bidderStatus=A.Text('A régi whisper-válasz célja nem igazolható; az automatika vár.','Cannot verify the legacy reply target; automation is waiting.')
    return true
   end
   A.ResolveLegacyPeer(q.target,net,A.Name(bank));A.balanceQuery=nil
  else
   q.net=net;q.bank=A.Name(bank);q.at=GetTime();A.ownBalance=A.Copy(q)
  end
  A.bidderStatus=nil;return true
 end
 if q.kind=='SELF' and (text:find('DKP balance not found:',1,true)==1 or text:find('Nem található DKP egyenleg:',1,true)==1) then
  q.error=true;A.bidderStatus=A.Text('A DKP-egyenleg nem található. Ellenőrizd a mainkötést.','DKP balance not found. Check your main link.')
  if A.roundAuto then A.roundAuto.auto=false end
  return true
 end
 if q.kind=='PEER' and (text:find('DKP balance not found:',1,true)==1 or text:find('Nem található DKP egyenleg:',1,true)==1) then
  A.ResolveLegacyPeer(q.target,nil);A.balanceQuery=nil;return true
 end
end
function A.InvalidateBidder()
 revision=revision+1;osInventory=nil;baselineContexts={};baselineCount=0;A.InvalidateComparisonMemory();cache={};bagLinks=nil;owned={};jobs={};jobOrder={}
 if A.InvalidateCatalogScan then A.InvalidateCatalogScan() end
end
local function bags()
 if bagLinks then return bagLinks end
 bagLinks={};owned={}
 for slot=1,19 do
  local link=GetInventoryItemLink and GetInventoryItemLink('player',slot)
  local id=A.ItemID(link);if id then owned[id]=true end
 end
 for bag=0,4 do for slot=1,(GetContainerNumSlots and GetContainerNumSlots(bag) or 0) do
  local link=GetContainerItemLink(bag,slot);local id=A.ItemID(link)
  if id then owned[id]=true;bagLinks[#bagLinks+1]=link end
 end end
 return bagLinks
end
function A.OwnsBidItem(item)
 bags()
 return owned[item] or GetItemCount and (GetItemCount(item,true) or 0)>0
end
local function shallow(t) local r={};for k,v in pairs(t or {}) do r[k]=v end;return r end
local function numericComparison(r)
 return r and type(r.delta)=='number' and r.delta==r.delta and math.abs(r.delta)<math.huge
end
-- Cooperative shared bag index: each physical bag entry is decoded once per profile/context.
local function osItems(gl,p,c)
 if not osInventory or osInventory.context~=c or osInventory.profile~=p.id or osInventory.rev~=c.revision then
  osInventory={context=c,profile=p.id,rev=c.revision,links=bags(),next=1,slots={},items={}}
 end
 local index=osInventory
 while not index.complete do
  local link=index.links[index.next];index.next=index.next+1
  if not link then index.complete=true;break end
  local candidate=gl:Item(link)
  if not candidate then
   local name,_,_,_,_,_,_,_,location=GetItemInfo(link)
   if not name or location and location~='' then index.missing=true;A.RequestBidItem(A.ItemID(link)) end
  elseif gl:Eligible(candidate,p,c) then
   index.items[link]=candidate
   for _,slot in ipairs(gl:CandidateSlots(candidate,c)) do
    index.slots[slot]=index.slots[slot] or {};index.slots[slot][#index.slots[slot]+1]=link
   end
  end
  coroutine.yield()
 end
 return index
end
function A.CancelCatalogBidJobs()
 local remaining={}
 for _,key in ipairs(jobOrder) do
  if jobs[key] and jobs[key].owner=='CATALOG' then jobs[key]=nil
  elseif jobs[key] then remaining[#remaining+1]=key end
 end
 jobOrder=remaining
end
local function compare(gl,item,p,c,slot,link,offhand,baselineItem)
 local baseline=baselineItem or link and gl:Item(link)
 if not link then
  local meta=shallow(item.meta)
  meta.s={};meta.sockets={};meta.bonus={};meta.set=0;meta.special=false;meta.unique=false;meta.limit=0
  meta.effects={};meta.effectBounds={};meta.unknownEffects=false;meta.identity='empty:'..slot
  baseline={id=0,enchant=0,meta=meta,link='item:0:0:0:0:0:0:0:0:80'}
 end
 if not baseline then return nil,'DATA' end
 local bc=c
 if offhand or link and c.equipped[slot]~=link then
  local key=tostring(slot)..'/'..tostring(link)..'/'..tostring(offhand)
  local entry=baselineContexts[key]
  if entry and entry.context==c and entry.rev==c.revision then bc=entry.value else
  bc=shallow(c);bc.equipped=shallow(c.equipped);bc.equipped[slot]=link
  if offhand then bc.equipped[17]=offhand end
  bc.profileContexts=nil;bc.revision=nil
  gl:ReadGearContext(bc)
  if baselineCount>=512 then baselineContexts={};baselineCount=0 end
  baselineContexts[key]={context=c,rev=c.revision,value=bc};baselineCount=baselineCount+1
  end
 end
 return gl:Compare(item,baseline,slot,p,bc)
end
local function computeUpgrade(itemID,spec)
 if A.sim then
  local row=A.sim.gear[itemID];row=row and row[A.Name(A.Viewer())]
  return row and row[spec],row and nil or 'DATA'
 end
 if not A.RaidItemAllowed(itemID) then return nil,'TIER' end
 if A.OwnsBidItem(itemID) then return nil,'OWNED' end
 if A.BidWinPending(itemID) then return nil,'AWAITING_LOOT' end
 local gl=E.GearLens;local c=gl and gl.context
 if not c or not gl.Compare or not gl.ReadGearContext then return nil,'DATA' end
 local profile=spec=='OS' and A.Prefs().osProfile or c.activeProfile
 local p=gl.byID[profile]
 if not p or p.class~=c.class then return nil,'PROFILE' end
 local key=table.concat({itemID,spec,profile,c.revision or 0,revision},'/')
 local found=cache[key]
 if found and found.expires>GetTime() then return found.result,found.why,found.detail end
 local item=gl:Item('item:'..itemID)
 if not item then
  local name,_,_,_,_,_,_,_,location=GetItemInfo('item:'..itemID)
  if name and (not location or location=='') then return nil,'NOT_EQUIPMENT' end
  A.RequestBidItem(itemID)
  return nil,'DATA'
 end
 if not gl:Eligible(item,p,c) then return nil,'INELIGIBLE' end
 local result,missing,evaluation
 local pc=gl:ProfileContext(p,c)
 local inventory=spec=='OS' and osItems(gl,p,pc)
 if inventory and inventory.missing then missing=true end
 for _,slot in ipairs(gl:CandidateSlots(item,pc)) do
  local baselines={}
  local paired=item.meta.inv==11 or item.meta.inv==12
  if spec=='OS' and paired then
   local slots=item.meta.inv==11 and {11,12} or {13,14}
   for _,s in ipairs(slots) do if pc.equipped[s] then baselines[#baselines+1]=pc.equipped[s] end end
  elseif pc.equipped[slot] then baselines[#baselines+1]=pc.equipped[slot] end
  if inventory then
   for _,link in ipairs(inventory.slots[slot] or {}) do baselines[#baselines+1]=link end
  end
  local good=#baselines>0;local smallest;local blockers=0
  local maximumBlockers=spec=='OS' and paired and 1 or 0
  local seenUnique={}
  if #baselines==0 and not (GetInventoryItemLink and GetInventoryItemLink('player',slot)) then
   local r=compare(gl,item,p,pc,slot,nil)
   if numericComparison(r) and r.status=='upgrade' then smallest=r;good=true end
  end
  for _,link in ipairs(baselines) do
   coroutine.yield()
   local old=inventory and inventory.items[link] or gl:Item(link)
   -- An unusable MS piece cannot serve as an OS baseline.
   if old and gl:Eligible(old,p,pc) then
    local repeated=old.meta.unique and seenUnique[old.id]
    seenUnique[old.id]=true
    if not repeated then
    local r=compare(gl,item,p,pc,slot,link,nil,old)
    if numericComparison(r) and spec=='OS' and slot==16 and item.meta.inv==17 and old.meta.inv~=17 and not pc.titansGrip then
     for _,offlink in ipairs(inventory.slots[17] or {}) do
      coroutine.yield()
      if offlink~=link then
       local pairedResult=compare(gl,item,p,pc,slot,link,offlink,old)
       if not numericComparison(pairedResult) then r=nil;break end
       if pairedResult.delta<r.delta then r=pairedResult end
      end
     end
    end
    if not numericComparison(r) then missing=true;good=false;break end
    if not evaluation or r.delta>evaluation.delta then
     evaluation={delta=r.delta,pct=r.pct,partial=r.partial or r.uncertain or false,reason=r.reason,profile=profile}
    end
    if r.status~='upgrade' or (r.delta or 0)<=0 then
     blockers=blockers+1;if blockers>maximumBlockers then good=false;break end
    elseif not smallest or (r.pct or r.delta)<(smallest.pct or smallest.delta) then smallest=r end
    end
   elseif not old then missing=true;good=false end
  end
  if good and smallest then result={good=true,pct=smallest.pct,delta=smallest.delta,profile=profile,
   label=p.short..string.format(' %+.1f%%',smallest.pct or 0),partial=smallest.partial or smallest.uncertain or false,reason=smallest.reason,state='U'};break end
 end
 if spec=='OS' and missing then result=nil end
 local why=not result and (missing and 'DATA' or 'NOT_UPGRADE') or nil
 return result,why,evaluation
end
function A.BidUpgrade(itemID,spec,cacheOnly,owner)
 if A.sim then return computeUpgrade(itemID,spec) end
 local gl=E.GearLens;local c=gl and gl.context
 if not c then return nil,'DATA' end
 local profile=spec=='OS' and A.Prefs().osProfile or c.activeProfile
 local key=table.concat({itemID,spec,profile or '',c.revision or 0,revision},'/')
 if not A.RaidItemAllowed(itemID) then return nil,'TIER' end
 if A.OwnsBidItem(itemID) then return nil,'OWNED' end
 if A.BidWinPending(itemID) then return nil,'AWAITING_LOOT' end
 local found=cache[key]
 if found and found.expires>GetTime() then return found.result,found.why,found.detail end
 local saved=A.ReadBidComparison(itemID,spec,c,profile)
 if saved then
  cache[key]={result=saved.result,why=saved.why,detail=saved.detail,expires=math.huge}
  return saved.result,saved.why,saved.detail
 end
 if cacheOnly then return nil,'PENDING' end
 if jobs[key] and not cacheOnly and owner~='CATALOG' then jobs[key].owner='BID' end
 if not jobs[key] and #jobOrder<32 then
  jobs[key]={owner=owner or 'BID',context=c,contextRevision=c.revision,co=coroutine.create(function()
   local result,why,detail=computeUpgrade(itemID,spec)
   A.SaveBidComparison(itemID,spec,c,profile,result,why,detail)
   local n=0;for _ in pairs(cache) do n=n+1 end;if n>=4096 then cache={} end
   cache[key]={result=result,why=why,detail=detail,expires=(why=='DATA' or why=='TIER') and GetTime()+1 or math.huge}
  end)}
  jobOrder[#jobOrder+1]=key
 end
 return nil,'PENDING'
end
function A.PumpBidderJobs()
 local started=debugprofilestop and debugprofilestop() or 0
 for _=1,(debugprofilestop and 200 or 16) do
  local key=jobOrder[1];local work=key and jobs[key];local job=work and work.co
  if not job then return end
  local gl=E.GearLens
  local stale=not gl or work.context~=gl.context or work.contextRevision~=gl.context.revision
  local ok,err=true,nil
  if not stale then ok,err=coroutine.resume(job) end
  if stale or not ok or coroutine.status(job)=='dead' then
   jobs[key]=nil;table.remove(jobOrder,1)
   if A.NotifyBidderConfiguration then A.NotifyBidderConfiguration() end
   if not ok then A.bidderError=tostring(err);cache[key]={why='DATA',expires=GetTime()+2} end
  else table.remove(jobOrder,1);jobOrder[#jobOrder+1]=key
  end
  if debugprofilestop and debugprofilestop()-started>=2 then return end
 end
end
function A.ArmBidder(min,max,step)
 local s=A.PlayerSession();local r=s and s.round
 local rule={min=tonumber(min),max=tonumber(max),step=tonumber(step),auto=true}
 if not r or r.mode~='DKP' or r.phase~='OPEN' or A.BidderPassed(s,r) then return nil,'Ebben a körben nem indítható autolicit.' end
 if A.BidCountdownActive(s) and GetTime()>=r.ends then return nil,'A visszaszámlálás lejárt.' end
 if not A.ValidBidRule(rule) then return nil,'MIN ≤ MAX; a MIN és STEP pozitív egész.' end
 local upgrade=A.BidParticipation(r.item,r.spec)
 if not upgrade or not upgrade.good then return nil,'A tárgy még nem értékelhető, vagy nem engedélyezett új raidloot / felszerelés-upgrade.' end
 rule.id=r.id;A.roundAuto=rule;A.autoAttempt=nil;A.bidderStatus=nil
 if A.balanceQuery and A.balanceQuery.round==r.id and A.balanceQuery.kind=='SELF' and
    A.balanceQuery.net==nil and GetTime()-A.balanceQuery.at>=5 then A.balanceQuery=nil end
 return true
end
function A.BidderPassed(s,r)
 if not r then return false end
 if s.legacy then return r.passed==true end
 if A.IsHost() then return r.passed and r.passed[A.RoundParticipantKey(r,A.Viewer(),A.Bank(A.Viewer()))] or false end
 return A.reply and A.reply.round==r.id and A.reply.passed or false
end
local nextWork,nextIndex=0,0
function A.BidderTick()
 A.PumpBidItemRequests()
 A.PumpBidderJobs()
 if A.PollBidderConfiguration then A.PollBidderConfiguration() end
 local now=GetTime()
 if now>=nextIndex then nextIndex=now+0.1;if A.PumpCatalogIndex() then A.CheckRaidConfiguration() end end
 if now<nextWork then return end;nextWork=now+0.6
 local s=A.PlayerSession();local r=s and s.round
 if r and A.RevealRound then A.RevealRound() end
 if r and (r.mode=='ROLL' and r.phase=='OPEN' or r.phase=='TIE') then
  if (not A.sim and GetNumRaidMembers()==0) or A.sim and A.sim.offline or not A.CanPlayerRoll() then return end
  local rule=A.roundAuto and A.roundAuto.id==r.id and A.roundAuto or A.BidRule(r.item,r.spec)
  if not rule.auto then return end
  local info=A.BidParticipation(r.item,r.spec)
  if info and info.good then
   rule.id=r.id;A.roundAuto=rule;A.RequestPlayerRoll()
  end
  return
 end
 if not r or r.phase~='OPEN' or r.mode~='DKP' or A.BidderPassed(s,r) or
    (not A.sim and GetNumRaidMembers()==0) or (A.sim and A.sim.offline) then return end
 if r.ends and now>=r.ends and not (s.legacy and r.peerQueue and r.peerQueue[1]) then return end
 local rule=A.roundAuto and A.roundAuto.id==r.id and A.roundAuto
 if not rule then
  rule=A.BidRule(r.item,r.spec)
  if not rule.auto then return end
  rule.id=r.id;A.roundAuto=rule;A.bidderStatus=nil
 end
 if not rule.auto then return end
 if r.unknownAllIn then A.bidderStatus='Ismeretlen all-in összeg: az automatika vár.';return end
 local upgrade=A.BidParticipation(r.item,r.spec)
 if not upgrade or not upgrade.good then return end
 local own=s.legacy and r.sent or A.reply and A.reply.round==r.id and A.reply.own
 if type(own)~='number' then own=nil end
 local balance,_,spent=A.SpendableBidderBalance(s,true)
 if balance==nil then A.bidderStatus='Várakozás a nettó DKP-egyenlegre (RL ?dkp).';return end
 if s.legacy and A.LegacyPeerPending(s) then return end
 local leader=s.legacy and r.leader or A.IsHost() and A.BidRows(r)[1] or r.leader
 if leader and A.Bank(leader.character)==A.Bank(A.Viewer()) then return end
 if A.bidderStatus and A.bidderStatus:find('nettó DKP',1,true) then A.bidderStatus=nil end
 if A.Prefs().autoRaidCap>0 then balance=math.min(balance or rule.max,A.Prefs().autoRaidCap-(spent or 0)) end
 local amount,status,needed=A.BidDecision(rule,r,leader,own,balance)
 if status=='LIMIT' then
  rule.auto=false;rule.stopped=true
  A.bidderStatus='Plafon elérve · következő '..needed..' DKP. Emeld a MAX-ot és Indítás, vagy Passz.'
  if A.OpenPlayer then A.OpenPlayer() end
  return
 end
 if amount then
  local key=r.id..'/'..tostring(leader and leader.amount or 0)..'/'..amount
  if key~=A.autoAttempt and A.SubmitPlayer('BID',amount,true) then A.autoAttempt=key end
 end
end
local raidIDs={[533]='NAXX',[616]='EOE',[615]='OS',[603]='ULDUAR',[649]='TOC',[249]='ONY',[631]='ICC',[724]='RS',[624]='VOA'}
local enteredRaid,warned
function A.CheckRaidConfiguration()
 if A.sim then return end
 local _,kind,_,_,_,_,_,id=GetInstanceInfo()
 local raid=kind=='raid' and GetNumRaidMembers()>0 and raidIDs[id]
 if raid~=enteredRaid then enteredRaid=raid;warned=nil end
 if not raid or warned then return end
 warned=true
 local origins=A.ItemsFromRaid(raid)
 for item,raids in pairs(origins) do if raids[raid] and A.RaidItemAllowed(item) then
  for _,spec in ipairs({'MS','OS'}) do
   local watch=A.Watch(A.Prefs(),item,spec)
   local gl=E.GearLens
   local profileOK=spec=='MS' or gl and gl.byID[A.Prefs().osProfile]
   if watch and profileOK and A.ValidBidRule(A.BidRule(item,spec)) then return end
  end
 end end
 local message='GuildDKP · '..raid..': nincs licitálásra konfiguráció. /ec -> GuildDKP -> Licitáló'
 if RaidNotice_AddMessage and RaidWarningFrame then RaidNotice_AddMessage(RaidWarningFrame,message,{r=1,g=0.65,b=0.1}) end
 A.Message(message)
end
local events=CreateFrame('Frame')
for _,event in ipairs({'BAG_UPDATE','PLAYER_EQUIPMENT_CHANGED','PLAYER_TALENT_UPDATE','ACTIVE_TALENT_GROUP_CHANGED','GET_ITEM_INFO_RECEIVED','BANKFRAME_OPENED','PLAYERBANKSLOTS_CHANGED','BANKFRAME_CLOSED','PLAYER_ENTERING_WORLD','ADDON_LOADED'}) do events:RegisterEvent(event) end
events:SetScript('OnEvent',function(_,event)
 if event=='GET_ITEM_INFO_RECEIVED' then
  if osInventory and osInventory.missing then osInventory=nil end
  -- New candidate data must not discard completed comparisons for other items.
  for key,entry in pairs(cache) do if entry.why=='DATA' then cache[key]=nil end end
 elseif event=='ADDON_LOADED' then A.QueueCatalogIndex()
 else A.InvalidateBidder() end
end)
function A.BidderSettingsOptions()
 local groups={type='group',name=function() return __m('Licitbeállítások') end,order=0.5,inline=true,args={}}
 for i,spec in ipairs({'MS','OS'}) do
  local scope=spec
  local args={}
  for n,key in ipairs({'min','max','step'}) do
   local field=key
   args[field]={type='input',name=({min='Minimum DKP',max='Maximum DKP',step='Emelés DKP'})[field],order=n,
    get=function() return tostring(A.Prefs().bidder[scope][field]) end,
    set=function(_,v)
     local rule=A.Copy(A.Prefs().bidder[scope]);rule[field]=tonumber(v)
     if A.ValidBidRule(rule) then A.Prefs().bidder[scope]=rule else A.Message('1 ≤ MIN ≤ MAX; STEP ≥ 1.') end
    end}
  end
  groups.args[scope]={type='group',name=scope,order=i,inline=true,args=args}
 end
 groups.args.profile={type='select',name=function() return __m('OS GearLens-profil') end,order=3,
  values=function()
   local list={NONE='Válassz OS profilt'};local gl=E.GearLens
   local _,class=UnitClass('player')
   for _,p in ipairs(gl and gl.byClass and gl.byClass[class] or {}) do
    if p.id then list[p.id]=(p.short or p.name or p.id)..' ('..p.id..')' end
   end
   return list
  end,
  get=function() return A.Prefs().osProfile end,
  set=function(_,v) A.Prefs().osProfile=v;A.InvalidateBidder() end}
 groups.args.explain={type='description',order=4,name=function() return __m('Alap: 10 / 100 / 10. Szabály nélkül csak az Indítás gomb engedélyezi a licitet. MS és OS szabályok külön élnek. A Passz végleges; a Szünet és a plafon miatti megállás után újraindítható.') end}
 groups.args.host={type='input',order=5,name=function() return __m('GuildDKP licitvezető (opcionális)') end,
  desc=function() return __m('Üresen raidvezető/asszisztens indíthat kört. Ha a guild lootosztója ezek nélkül licitáltat, add meg a pontos karakternevét.') end,
  get=function() return A.Prefs().legacyHost or '' end,
  set=function(_,v) A.Prefs().legacyHost=A.Trim(v) end}
 return groups
end
