local _,A=...
local E=ElvUI[1]
local zoneRaids={[533]='NAXX',[616]='EOE',[615]='OS',[603]='ULDUAR',[649]='TOC',[249]='ONY',[631]='ICC',[724]='RS',[624]='VOA'}
function A.MigrateLMReserves(prefs)
 prefs.lmReserves=prefs.lmReserves or {};prefs.reserves=prefs.reserves or {}
 for _,r in ipairs(prefs.lmReserves) do
  if r.kind=='CATEGORY' or not r.kind and not A.ItemID(r.item) and not r.upgrade and (not r.profile or r.profile=='') then
   r.kind='CATEGORY';r.categoryRetired=true;r.enabled=false
  end
 end
 for key,old in pairs(prefs.reserves) do
  local found
  for _,r in ipairs(prefs.lmReserves) do if r.legacyKey==key then found=r;break end end
  if found then prefs.reserves[key]=found else
   local raid,diff,id=key:match('^([^/]+)/([^/]+)/(%d+)$')
   if raid then
    old.legacyKey=key;old.raid=raid;old.difficulty=diff;old.item=tonumber(id);old.category=old.category or 'ANY';old.class=old.class or 'ANY';old.spec=old.spec or 'MS'
    if old.enabled==nil then old.enabled=true end
    prefs.lmReserves[#prefs.lmReserves+1]=old
   end
  end
 end
end
function A.LMDefaults()
 return {boeMode='AUCTION',qualities={[2]=true,[3]=true,[4]=true,[5]=true},flow='DEFER',autoCollect=false,autoAward=true,channel='RAID_WARNING',countdown='MANUAL',seconds=25,maximum=0,opening=10,step=10,mode='DKP',spec='MS',quality=4}
end
function A.NormalizeLMPolicy(p)
 if not p.matrix then p.opening=10 end
 if not p.channels then p.channels={[p.channel or 'RAID_WARNING']=true} end
 if not p.qualities then p.qualities={};for q=3,5 do p.qualities[q]=q>=(p.quality or 4) end end
 return p
end
function A.LMSettings()
 local prefs=A.Prefs();A.MigrateLMReserves(prefs)
 if not prefs.lm then
  prefs.lm=A.LMDefaults()
  for _,k in ipairs({'opening','step','seconds','maximum'}) do if prefs[k]~=nil then prefs.lm[k]=prefs[k] end end
  prefs.lm.mode=prefs.defaultMode or 'DKP';prefs.lm.spec=prefs.defaultSpec or 'MS'
 end
 for k,v in pairs(A.LMDefaults()) do if prefs.lm[k]==nil then prefs.lm[k]=v end end
 return A.InitializeLootRouting(A.NormalizeLMPolicy(prefs.lm))
end
function A.LMPolicy()
 local s=A.Active();return s and s.active and s.lm or A.LMSettings()
end
function A.LMAnnouncementChannels()
 local p=A.NormalizeLMPolicy(A.LMPolicy());local seen,out={},{}
 local function add(c) if not seen[c] then seen[c]=true;out[#out+1]=c end end
 if p.channels.RAID_WARNING then
  local r=A.GetRoster()[A.Name(UnitName('player'))];add(r and (r.rank or 0)>0 and 'RAID_WARNING' or 'RAID')
 end
 if p.channels.GUILD and (not IsInGuild or IsInGuild()) then add('GUILD') end
 if p.channels.RAID then add('RAID') end
 if #out==0 then add('RAID') end
 return out
end
function A.LMAnnouncementChannel() return A.LMAnnouncementChannels()[1] end
function A.AnnounceLM(text)
 if A.LocalizeText then text=A.LocalizeText(text,true) end
 if A.sim then A.sim.chat=text;return end
 local message=text:match('^%[GuildDKP%]') and text or "[Mortoize's GuildDKP] "..text
 for _,channel in ipairs(A.LMAnnouncementChannels()) do SendChatMessage(message,channel) end
end
function A.LMInstance()
 -- Original 3.3.5 returns seven fields; the eighth map ID is optional.
 local name,kind,d,_,size,dynamic,isDynamic,instance=GetInstanceInfo()
 if kind~='raid'then return nil,nil,kind end
 local raid=zoneRaids[instance];local real=GetRealZoneText and GetRealZoneText()
 if not raid then
  for key,def in pairs(A.EncounterDefs or {})do
   if name==def.name or real==def.name then raid=key;break end
  end
 end
 if not raid then
  local aliases={['Ruby Sanctum']='RS',['Eye of Eternity']='EOE',['Obsidian Sanctum']='OS',['Trial of the Grand Crusader']='TOC'}
  raid=aliases[name]or aliases[real]
 end
 local hc=(d==3 or d==4 or (isDynamic==true or isDynamic==1) and dynamic==1)
 local n=(d==1 or d==3) and 10 or (d==2 or d==4) and 25 or (size==10 or size==25)and size
 return raid,n and tostring(n)..(hc and ' HC' or ' NM'),kind
end
function A.LMContextValid(s)
 if A.sim then return true end
 local raid,diff,kind=A.LMInstance()
 return s and kind=='raid' and raid==s.name and diff and diff:match('^%d+')==tostring(s.difficulty):match('^%d+')
end
function A.LMReservePresent(rule)
 local s=A.Active();local roster=A.sim and s and s.roster or A.GetRoster()
 return rule and roster and roster[A.Name(rule.character)]~=nil
end
function A.LMReserveEligible(rule,drop)
 if rule.item and rule.item~='' and A.ItemID(rule.item)~=drop.item then return false end
 if rule.category and rule.category~='ANY' and rule.category~=A.LMLootCategory(drop.item) then return false end
 local name=A.Name(rule.character);local s=A.Active();local roster=A.sim and s and s.roster or A.GetRoster();local row=roster and roster[name]
 if name=='' or not row then return false end
 local class=rule.class and rule.class~='ANY' and row.unit and select(2,UnitClass(row.unit))
 if rule.class and rule.class~='ANY' and class~=rule.class then return false end
 if rule.profile and rule.profile~='' then
  local record=E.InspectData and E.InspectData:GetCharacter(rule.character)
  local own=name==A.Name(UnitName('player'))
  local profile=own and E.GearLens and E.GearLens.context and E.GearLens.context.activeProfile or record and record.activeProfile
  if not profile then local estimate=A.Evaluate(rule.character,drop.item,rule.spec=='OS');profile=estimate and estimate.profile end
  if profile~=rule.profile then return false end
  if rule.kind=='PROFILE' then
   local gl=E.GearLens;local selected=gl and gl.byID and gl.byID[rule.profile]
   local item=gl and gl.Item and gl:Item('item:'..drop.item)
   local context={level=80,class=selected and selected.class}
   if not selected or not item or not gl.Eligible or not gl:Eligible(item,selected,context) or not gl.Score then return false end
   local score=gl:Score(item,selected,context);if not score or score<=0 then return false end
  end
 end
 if rule.upgrade then
  local result=A.Evaluate(rule.character,drop.item,rule.spec=='OS')
  if not result or not result.good or (result.pct or 0)<=0 then return false end
 end
 return true
end
function A.LMItemAllowed(id)
 local s=A.Active();local w=A.lootWindow
 if s and s.active and w and A.LMContextValid(s) then
  for slot,d in pairs(w.slots or {}) do
   if d.item==id and d.window==w.id and A.ItemID(GetLootSlotLink(slot))==id then return true end
  end
 end
 return A.RaidLootKnown(id)
end
function A.LMLootCategory(id)
 if id==49908 then return 'PRIMORDIAL' end
 if id==50226 or id==50231 then return 'BLOOD' end
 if id>=52025 and id<=52030 then return 'TOKEN' end
 local name,_,_,_,_,_,_,_,slot=GetItemInfo(id)
 if not name then return nil end
 return (not slot or slot=='') and 'OTHER' or 'GEAR'
end
function A.LMRuleContext(s,drop)
 if not s.mixedDifficulty then return s end
 local raid,diff=A.LMInstance();local size=s.size or tostring(s.difficulty):match('^%d+')
 diff=drop and drop.difficulty or raid==s.name and diff and diff:match('^%d+')==size and diff or size..' NM'
 return {name=s.name,difficulty=diff}
end
function A.MatchLMReserve(settings,s,drop)
 local context=A.LMRuleContext(s,drop)
 local exact=settings.reserves and (settings.reserves[A.ItemKey(context,drop.item)] or settings.reserves[A.ItemKey(s,drop.item)])
 if exact and exact.enabled~=false and A.LMReservePresent(exact) and
  (not exact.raid or exact.raid==s.name or exact.raid=='ANY') and
  (not exact.difficulty or exact.difficulty==context.difficulty or exact.difficulty==s.difficulty or exact.difficulty=='ANY') and
  (not exact.item or A.ItemID(exact.item)==drop.item) and
  (not exact.category or exact.category=='ANY' or exact.category==A.LMLootCategory(drop.item)) then
  local copy=A.Copy(exact);copy.blocked=not A.LMReserveEligible(exact,drop);return copy
 end -- absent recipients do not reserve loot
 for _,r in ipairs(settings.lmReserves or {}) do
  if r.kind~='CATEGORY' and not r.categoryRetired and r.enabled~=false and A.LMReservePresent(r) and (r.raid=='ANY' or r.raid==s.name) and
   (not r.difficulty or r.difficulty=='ANY' or r.difficulty==context.difficulty or r.difficulty==s.difficulty) and
   (not r.boss or r.boss=='' or r.boss==drop.boss) and (not r.item or r.item=='' or A.ItemID(r.item)==drop.item) and
   (not r.category or r.category=='ANY' or r.category==A.LMLootCategory(drop.item)) then
   local copy=A.Copy(r);copy.item=A.ItemID(r.item);copy.blocked=not A.LMReserveEligible(r,drop);return copy
  end
 end
end
function A.BeginLMCountdown()
 local s=A.Active();local r=s and s.round
 if not A.IsHost() or not r or r.phase~='OPEN' and r.phase~='TIE' then return false end
 r.counting=true;r.ends=GetTime()+(r.seconds or 25);A.Touch(s);A.Publish()
 A.AnnounceLM('Lezárás '..(r.seconds or 25)..' másodperc múlva.')
 if A.Refresh then A.Refresh() end
 return true
end
function A.CancelLMAuction()
 local s=A.Active();local r=s and s.round;local drop=r and A.FindDrop(s,r.drop)
 if not A.IsHost() or not drop or drop.pending then return false end
 s.lastAuction={drop=drop.id,mode=r.mode,spec=r.spec,opening=r.opening,step=r.step,maximum=r.maximum,seconds=r.seconds}
 if r.phase=='AWARD' then drop.status='WAIT';s.round=nil;A.Touch(s)
 elseif not A.CancelRound(s) then return false end
 drop.autoSuppressed=true;A.roundAuto=nil;A.Publish(drop);A.AnnounceLM(drop.label..' · megszakítva.')
 if A.Refresh then A.Refresh() end
 return true
end
function A.RestartLMAuction()
 local s=A.Active();if not A.IsHost() then return false end
 local previous=s.round and {drop=s.round.drop,mode=s.round.mode,spec=s.round.spec,opening=s.round.opening,step=s.round.step,maximum=s.round.maximum,seconds=s.round.seconds} or s.lastAuction
 if not previous then return false end
 local d=A.FindDrop(s,previous.drop)
 if not d or d.pending or d.custodyPending or d.status=='AWARDED' then return false end
 if s.round then
  if s.round.phase=='AWARD' then s.round=nil;A.Touch(s) else A.CancelLMAuction() end
 end
 d.status='WAIT';d.autoSuppressed=nil
 A.Start(d,previous.mode,previous.spec,previous)
 return s.round~=nil
end
function A.RetryLMCustody(drop)
 local p=drop and drop.custodyPending
 if not A.IsHost() or not p or GetTime()-p.time<8 then return false end
 if A.Name(p.target)==A.Name(UnitName('player')) and (GetItemCount(drop.item) or 0)>p.before then return A.ConfirmLMCustody(drop.item,UnitName('player')) end
 if not A.lootWindow or drop.window~=A.lootWindow.id or A.ItemID(GetLootSlotLink(drop.slot))~=drop.item then
  return A.Message('Nyisd meg az eredeti lootot a begyűjtés ellenőrzéséhez.')
 end
 drop.custodyPending=nil;return true
end
function A.LMQueueSummary()
 local s=A.Active();local n=0
 for _,d in ipairs(s and s.drops or {}) do if d.status~='AWARDED' then n=n+1 end end
 return n..' rendezendő loot'
end
function A.SelectLMDrop(offset)
 local s=A.Active();if not s or s.round then return end
 local rows={};for _,d in ipairs(s.drops) do if d.status~='AWARDED' then rows[#rows+1]=d end end
 if #rows==0 then return end
 A.lmQueueIndex=((A.lmQueueIndex or 1)-1+offset)%#rows+1
 A.SelectRLDrop(rows[A.lmQueueIndex])
end
function A.LMPrice(drop)
 local p=A.NormalizeLMPolicy(A.LMPolicy())
 return {opening=10,maximum=p.maximum,step=p.step,seconds=p.seconds}
end
local startRaid,start,finish,commit,transfer,endRaid,newDrop=A.StartRaid,A.Start,A.Finish,A.Commit,A.Transfer,A.EndRaid,A.NewDrop
function A.StartRaid(name,difficulty)
 startRaid(name,difficulty)
 local s=A.Active()
 if s and s.active and A.IsHost() and not s.lm then
  s.lm=A.NormalizeLMPolicy(A.Copy(A.lmDraft or A.LMSettings()));s.configVersion=2;s.rewardPolicies=A.Copy(A.RewardRaidTemplates(name))
  local size=tostring(difficulty):match('^(%d+)$')
  if size then
   s.size=size;s.mixedDifficulty=true;s.rewardPolicy=A.Copy(A.rewardDraft or A.RewardRaidTemplate(name,size))
   for _,suffix in ipairs({' NM',' HC'}) do local key=size..suffix
    if A.rewardDrafts and A.rewardDrafts[key] then s.rewardPolicies[key]=A.Copy(A.rewardDrafts[key]) end
   end
  else
   -- Compatibility for saved sessions and callers using the earlier explicit-difficulty API.
   s.rewardPolicy=A.Copy(A.rewardDraft or A.RewardTemplate(name,difficulty));s.rewardPolicies[difficulty]=A.Copy(s.rewardPolicy)
  end
  s.rewardState={bosses={},deferred={},batches={}};A.lmDraft=nil;A.rewardDraft=nil;A.rewardDrafts=nil
  A.Touch(s);A.Publish(nil,nil,true)
 end
end
function A.Start(drop,mode,spec,override)
 local session=A.Active();if not drop or drop.custodyPending or drop.status=='AWARDED' or not session or not session.active or not A.IsHost() then return end
 if not A.sim and not drop.heldId and not A.LMItemAllowed(drop.item) then return A.Message('A raidloot forrásadata még nem ismert. Várd meg az AtlasLoot-indexet.') end
 if not A.sim and drop.status=='WAIT' then A.ReserveDrop(A.Prefs(),A.Active(),drop) end
 local protected=A.GuildBankBoEProtected(drop)
 if protected==nil then return A.Message('A BoE-adat betöltésére várunk.') end
 if protected then return A.Message('Guild bank számára foglalt BoE: nem indítható rá licit vagy roll.') end
 local policy=A.LMPolicy();local price=A.sim and A.Copy(override or {}) or A.LMPrice(drop)
 for k,v in pairs(override or {}) do if k~='drop' and k~='mode' and k~='spec' then price[k]=v end end
 if not A.sim then
  if price.opening==nil then price.opening=policy.opening end
  if price.step==nil then price.step=policy.step end
  if price.maximum==nil then price.maximum=policy.maximum end
  if price.seconds==nil then price.seconds=policy.seconds end
  price.opening=10
  price.manualCountdown=policy.countdown=='MANUAL'
 end
 price.opening=10
 start(drop,mode,spec,price)
 local s=A.Active();local r=s and s.round
 if r and r.drop==drop.id then s.lastAuction={drop=drop.id,mode=r.mode,spec=r.spec,opening=r.opening,maximum=r.maximum,step=r.step,seconds=r.seconds} end
end
function A.Finish()
 local before=A.Active();local ending=before and before.round and A.FindDrop(before,before.round.drop)
 finish()
 local s=A.Active();local r=s and s.round
 if r and r.phase=='AWARD' and A.IsHost() and s.lm and A.LMImmediate() and s.lm.autoAward then
  local d=A.FindDrop(s,r.drop)
  if d and d.slot and not d.pending then A.Transfer(d,true) end
 elseif s and not s.round then
  -- No bidder: don't restart the same item forever.
  for _,d in ipairs(s.drops) do if d.status=='WAIT' and d.started then
   if s.lm and s.lm.routingVersion==2 and d==ending then d.unclaimedDE=true;d.autoSuppressed=nil else d.autoSuppressed=true end
  end end
 end
end
function A.FindHeldLoot(id)
 local book=A.ActiveBook()
 for key,d in pairs(book and book.heldLoot or {}) do if d.item==id then return d,key end end
end
function A.NewDrop(value,boss,slot,window,source)
 local held,key
 if not slot then held,key=A.FindHeldLoot(A.ItemID(value)) end
 if held and held.guildBank then A.Message('Ez a BoE a guild bank számára van félretéve az LM-nél.');return end
 local d=newDrop(value,held and held.boss or boss,slot,window,source)
 if d and A.Active().mixedDifficulty then d.difficulty=held and (held.difficulty or held.origin and held.origin.difficulty) or A.LMRuleContext(A.Active()).difficulty end
 if d and held then
  d.custody='LM';d.heldId=key;d.origin=held.origin
  if held.reserve and A.LMReservePresent(held.reserve) then d.reserve=A.Copy(held.reserve);d.status='RESERVED' end
 end
 return d
end
function A.Commit(drop,quiet)
 if drop.guildBank then return end
 if drop.custodyPending then return end -- collecting is custody, never an award/debit
 local entry=commit(drop,quiet)
 if entry then
  local book=A.ActiveBook();if book.heldLoot then book.heldLoot[drop.heldId or drop.id]=nil end
 end
 return entry
end
function A.Transfer(drop,automatic)
 if not drop or drop.custodyPending or not A.IsHost() then return end
 local protected=A.GuildBankBoEProtected(drop)
 if protected==nil then return end
 if protected then return end
 if automatic and not A.sim then local quality=select(3,GetItemInfo(drop.item));if not quality or not A.NormalizeLMPolicy(A.LMPolicy()).qualities[quality] and A.RaidBoEAction(drop)~='AUCTION' then return end end
 if not A.sim and not drop.heldId and not A.LMItemAllowed(drop.item)and not(A.ProfilePhysicalLootVerified and A.ProfilePhysicalLootVerified(A.Active(),drop))then return A.Message('A loot raidforrásának ellenőrzésére várunk.')end
 if drop.reserve and not drop.pending and not A.LMReservePresent(drop.reserve) then
  drop.reserve=nil;drop.status='WAIT';local s=A.Active();A.Touch(s);A.Publish(drop)
  return A.Message('A reserve átvevője nincs a raidben; normál licit/roll következhet.')
 end
 local target,cost,_,_,bank=A.AwardTarget(A.Active(),drop)
 if target and cost>0 and A.RewardBankBusy and A.RewardBankBusy(bank or A.Bank(target)) then return A.Message('A DKP-bank jóváírása még visszaigazolásra vár.') end
 if drop.reserve and drop.reserve.blocked then
  if not A.LMReserveEligible(drop.reserve,drop) then return A.Message('Reserve: az átvevő / kaszt / profil / GLS-feltétel kézi ellenőrzésre vár.') end
  drop.reserve.blocked=nil
 end
 if automatic and not A.sim and A.Active() and A.Active().lm then
  if not A.LMContextValid(A.Active()) then return A.Message('Az automatikus kiosztás nem az aktuális raidhez tartozik.') end
  -- The authoritative master-slot/candidate check still runs in the original transfer.
  return transfer(drop,false)
 end
 return transfer(drop,automatic)
end
function A.EndRaid()
 local s=A.Active();if not s or not A.IsHost() then return end
 if s.round then return A.Message('Előbb rendezd a futó licitet.') end
 for _,d in ipairs(s.drops) do if d.pending or d.custodyPending then return A.Message('Függő lootátadás van.') end end
 if A.FinalizeRaidRewards and not A.FinalizeRaidRewards(s) then return end
 return endRaid()
end
function A.ConfirmLMCustody(id,name)
 local s=A.Active();if not s then return false end
 for _,d in ipairs(s.drops) do
  if d.item==id and d.custodyPending and A.Name(name)==A.Name(d.custodyPending.target) then
   local pending=d.custodyPending
   if pending.route=='DE' then
    d.custodyPending=nil;d.custody='DE';d.status='AWARDED';d.deRecipient=name;d.slot=nil;d.window=nil
    local book=A.ActiveBook();book.disenchantLoot=book.disenchantLoot or {}
    book.disenchantLoot[#book.disenchantLoot+1]={id=d.id,item=d.item,character=name,raid=s.name,stamp=time()}
    while #book.disenchantLoot>200 do table.remove(book.disenchantLoot,1) end
    A.Touch(s);A.Publish(d);if A.Refresh then A.Refresh() end;return true
   end
   d.custodyPending=nil;d.custody=pending.route=='GUILD_BANK' and 'GUILD_BANK' or 'LM';d.slot=nil;d.window=nil
   if pending.route=='GUILD_BANK' then d.guildBank=true;d.status='AWARDED' end
   local book=A.ActiveBook();book.heldLoot=book.heldLoot or {}
   d.origin=d.origin or {raid=s.name,difficulty=s.difficulty,boss=d.boss,session=s.id}
   book.heldLoot[d.id]=A.Copy(d)
   if d.guildBank then
    book.guildBankLoot=book.guildBankLoot or {}
    book.guildBankLoot[d.id]={id=d.id,item=d.item,character=name,raid=s.name,stamp=time(),guildBank=true}
   end
   A.Touch(s);A.Publish(d)
   if A.Refresh then A.Refresh() end
   return true
  end
 end
 return false
end
local nextTick=0
function A.LMTick()
 if GetTime()<nextTick then return end;nextTick=GetTime()+0.3
 local s=A.Active();if not s or not s.active or not A.IsHost() or A.sim or not s.lm or not A.LMContextValid(s) then return end
 if s.policy and s.policy.schema==4 then return A.ProfileCollectionTick(s)end
 for _,d in ipairs(s.drops) do
  if d.status=='RESERVED' and not d.pending and d.reserve and not A.LMReservePresent(d.reserve) then d.reserve=nil;d.status='WAIT';A.Touch(s);A.Publish(d) end
 end
 local window=A.lootWindow;if not window then return end
 if s.round then
  local r=s.round
  if r.phase=='AWARD' and A.LMImmediate() and s.lm.autoAward then
   local d=A.FindDrop(s,r.drop)
   if d and not d.pending and (not d.lastAutoTransfer or GetTime()-d.lastAutoTransfer>3) then d.lastAutoTransfer=GetTime();A.Transfer(d,true) end
  end
  return
 end
 for _,d in ipairs(s.drops) do
  if d.custodyPending then
   if A.Name(d.custodyPending.target)==A.Name(UnitName('player')) and GetTime()-d.custodyPending.time>3 and (GetItemCount(d.item) or 0)>d.custodyPending.before then A.ConfirmLMCustody(d.item,UnitName('player')) end
   return
  end
  if d.pending then return end
 end
 for slot=1,GetNumLootItems() do
  local d=window.slots[slot]
  if d and d.window==window.id and A.ItemID(GetLootSlotLink(slot))==d.item and not d.autoSuppressed and d.status~='AWARDED' then
   local _,_,quality=GetItemInfo(d.item)
   local enabled=quality and A.NormalizeLMPolicy(s.lm).qualities[quality]
   if quality and quality>=2 and s.lm.boeMode then
    local boe=A.RaidBoEAction(d,s.lm);if boe==nil then return end
    if boe then enabled=true end
   end
   if quality and enabled and A.LMItemAllowed(d.item) then
    if d.status=='WAIT' and not d.started then A.ReserveDrop(A.Prefs(),s,d) end
    if s.lm.routingVersion==2 then
     if A.RouteLMDrop(s,d) then return end
    elseif d.status=='RESERVED' and s.lm.flow=='IMMEDIATE' then
     if d.reserve.auto then A.Transfer(d,true);return end
    elseif (d.status=='WAIT' or d.status=='RESERVED') and not d.custody then
     if s.lm.flow=='IMMEDIATE' then
      d.started=true;A.Start(d,s.lm.mode,s.lm.spec);return
     elseif s.lm.autoCollect then
      local candidate=A.MasterLootSlot(d,UnitName('player'))
      if candidate then
       d.custodyPending={target=UnitName('player'),time=GetTime(),before=GetItemCount(d.item) or 0}
       local ok=pcall(GiveMasterLoot,d.slot,candidate)
       if not ok then d.custodyPending=nil;d.autoSuppressed=true;A.Message('LM gyűjtés elutasítva; kézi rendezés kell.') end
       return
      end
     end
    end
   end
  end
 end
end
function A.OpenLMSettings()
 if E.ToggleOptionsUI then E:ToggleOptionsUI('mortoizeGuildDKP,raid,current') else A.Message('/ec -> GuildDKP -> RL / Loot Master -> Raid indítása') end
end
