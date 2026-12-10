local _,A=...
local function configured(s)return s and s.policy and s.policy.schema==4 end
function A.ProfilePhysicalLootVerified(s,d)
 local w=A.lootWindow
 return configured(s)and d and w and d.slot and d.window==w.id and w.slots[d.slot]==d and A.LMContextValid(s)and A.ItemID(GetLootSlotLink(d.slot))==d.item or false
end
function A.ProfileTrackQuality(s,q)
 if A.HasLootPolicy(s)and(q==2 or q==3)then return true end
 if q==4 then return true end
 local r=s.lm.matrix and s.lm.matrix[q];return r and(r.NM~='IGNORE'or r.HC~='IGNORE')or false
end
function A.LMProcessingRows(s)
 if not configured(s)or not(A.RaidLootAuthority(s,'lm')or A.RaidLootAuthority(s,'rl'))then return end
 local rows={};for _,d in ipairs(s.drops)do if not A.IsCurrencyItem(d.item)then rows[#rows+1]=A.PublicEpicDrop(d)end end
 table.sort(rows,function(a,b)return a.id<b.id end);return rows
end
function A.ProfileLootAction(s,d)
 if A.IsCurrencyItem(d.item)then return 'IGNORE'end
 local mandatory,why=A.MandatoryLootRoute(s,d)
 if mandatory then return mandatory end;if why=='WAIT_ITEM_INFO'then return nil end
 if d.reserve then return 'RESERVE'end
 if s.lm.boeMode=='GUILD_BANK'then local b=A.RaidBoEAction(d,s.lm);if b==nil then return nil end;if b=='GUILD_BANK'then return b end end
 if d.noWinner then return s.lm.noWinner=='DE'and 'DE'or 'MANUAL'end
 if d.routeOverride then return d.routeOverride.action end
 local row=s.lm.matrix[d.quality or select(3,GetItemInfo(d.item))];if not row then return 'IGNORE'end
 if row.NM==row.HC then return row.NM end
 local mode=A.ItemLootMode(d);return mode and row[mode]or 'MANUAL'
end
function A.SetManualLootRoute(drop,action,reason)
 local s=A.Active();if not configured(s)or not A.IsHost()or not drop or not A.ProfileActions[action]or drop.pending or drop.custodyPending or drop.status=='AWARDED'then return nil,'BUSY'end
 if action=='DKP'and not s.financial then return nil,'NO_WRITE'end
 local why,e=A.RequiredReason(reason);if not why then return nil,e end
 drop.routeOverride={action=action,reason=why,actor=A.Viewer(),at=time()};drop.queueBlocked=nil
 A.Touch(s);A.Publish(drop);return true
end
local transfer=A.Transfer
function A.Transfer(drop,automatic)
 if drop and A.IsCurrencyItem(drop.item)then return nil,'CURRENCY'end
 local s=A.Active()
 if configured(s)and drop and drop.reserve and not A.LMReservePresent(drop.reserve)then return nil,'NO_RECIPIENT'end
 return transfer(drop,automatic)
end
function A.ProfileCollectDrop(s,d)
 if A.sim then return false end
 if not A.IsHost()or d.custody or d.pending or d.custodyPending or d.status=='AWARDED'or d.status=='CLOSED'then return false end
 local action=A.ProfileLootAction(s,d)
 if action=='RESERVE'then if d.reserve.auto and not d.reserve.blocked then A.ObserveResultAuthorization(s);return A.Transfer(d,true)end;return false end
 if not action or action=='IGNORE'or(action=='ROLL'or action=='DKP'or action=='MANUAL')and not s.lm.autoCollect then return false end
 local target,route=s.roles.lm,'LM'
 if action=='GUILD_BANK'then target=s.roles.lm;route='GUILD_BANK';d.guildBank=true
 elseif action=='DE'then
  local de=A.GetRoster()[A.Name(s.lm.disenchanter)]
  local available=de and(not UnitIsConnected or de.unit and UnitIsConnected(de.unit))and A.LMDisenchantable(d.item)
  if available and A.MasterLootSlot(d,de.name)then target=de.name;route='DE';d.deFallback=nil
  else d.deFallback='HOLD_AT_LM'end
 end
 local candidate=A.MasterLootSlot(d,target);if not candidate then return false end
 d.custodyPending={target=target,route=route,time=GetTime(),before=GetItemCount(d.item)or 0}
 if not pcall(GiveMasterLoot,d.slot,candidate)then d.custodyPending=nil;d.autoSuppressed=true;return nil,'WRITE_REJECTED'end
 A.Touch(s);A.Publish(d);return true
end
function A.ProfileCollectionTick(s)
 local window=A.lootWindow;if not window then return end
 if s.round then
  if s.round.phase=='AWARD'and s.lm.autoAward then
   local d=A.FindDrop(s,s.round.drop)
   if d and not d.pending and d.slot and(not d.lastAutoTransfer or GetTime()-d.lastAutoTransfer>3)then d.lastAutoTransfer=GetTime();A.Transfer(d,true)end
  end
  return
 end
 for _,d in ipairs(s.drops)do if d.pending or d.custodyPending then return end end
 for slot=1,GetNumLootItems()do local d=window.slots[slot]
  if d and d.window==window.id and A.ItemID(GetLootSlotLink(slot))==d.item and not d.autoSuppressed and A.ProfileCollectDrop(s,d)then return end
 end
end
local function queue(s)
 s.auctionQueue=s.auctionQueue or {mode=s.lm.auctionStart,running=false,completed={},batches={}};return s.auctionQueue
end
function A.ControlLootQueue(command)
 local s=A.Active();if not configured(s)or not A.IsHost()then return nil,'NO_AUTHORITY'end
 local q=queue(s)
 if command=='START'then q.running=true;q.paused=false;q.manualScope=true
 elseif command=='PAUSE'then q.paused=true
 elseif command=='RESUME'then q.running=true;q.paused=false
 elseif command=='STOP'then q.running=false;q.paused=true
 else return nil,'INVALID_OPERATION'end
 q.reason=nil;A.Touch(s);A.Publish();return true
end
function A.RecordProfileLootBoss(s,boss)
 if not configured(s)or not A.CanonicalBoss(s.name,boss)then return end
 local q=queue(s);q.batches[boss]=q.batches[boss]or {boss=boss,killedAt=time(),at=GetTime()};return q.batches[boss]
end
local killed=A.OnLMBossDefeated
function A.OnLMBossDefeated(boss,source)
 local s=A.Active();local result=killed(boss,source)
 if configured(s)and A.LMContextValid(s)and(A.IsRL()or A.IsHost())and A.CanonicalBoss(s.name,boss)then
  local old=s.auctionQueue and s.auctionQueue.batches[boss];A.RecordProfileLootBoss(s,boss)
  if not old and A.IsRL()and not A.sim then A.Transmit('PROFILE_BOSS_BATCH',{session=s.id,epoch=s.roles.epoch,boss=boss,at=time()},'RAID')end
 end
 return result
end
local function catalogBoss(s,item)
 local found
 for _,row in ipairs(A.RaidCatalog(A.Prefs().catalog or 'Merfin',s.name,'ALL')or {})do
  if row.item==item then local name=A.CanonicalBoss(s.name,row.boss);if name then if found and found~=name then return end;found=name end end
 end
 return found
end
local receipt=A.ObserveEpicReceipt
function A.ObserveEpicReceipt(...)
 local result=receipt(...);local s=A.Active()
 if result and configured(s)then
  local q=queue(s)
  for _,d in ipairs(s.drops)do if d.receiptProof and not d.bossBatch then
   local boss=A.CanonicalBoss(s.name,d.boss)or catalogBoss(s,d.item);local batch=boss and q.batches[boss]
   if batch then d.bossBatch=boss;d.inspectionComplete=true;batch.inspected=true;batch.readyAt=GetTime()+.75;d.queueReadyAt=batch.readyAt end
  end end
 end
 return result
end
local capture=A.CaptureEpicLoot
function A.CaptureEpicLoot()
 local result=capture();local s,w=A.Active(),A.lootWindow
 if not configured(s)or not w or not A.IsHost()then return result end
 local signature,complete={},true;local q=queue(s)
 for slot=1,GetNumLootItems()do
  local link=GetLootSlotLink(slot);local id=A.ItemID(link)
  if id and not GetItemInfo(id)or not link and LootSlotIsItem and LootSlotIsItem(slot)then complete=false end
  local d=w.slots[slot]
  if d then
   signature[#signature+1]=d.id
   local boss=A.CanonicalBoss(s.name,d.boss)or catalogBoss(s,d.item)
   if boss and q.batches[boss]then d.bossBatch=boss end
  end
 end
 local key=table.concat(signature,'/');if w.profileSignature~=key then w.profileSignature=key;w.profileChanged=GetTime()end
 w.profileComplete=complete;w.profileReadyAt=(w.profileChanged or GetTime())+.75
 for _,d in pairs(w.slots)do d.inspectionComplete=complete;d.queueReadyAt=w.profileReadyAt
  if d.bossBatch then local b=q.batches[d.bossBatch];b.inspected=complete;b.readyAt=w.profileReadyAt end
 end
 return result
end
function A.ProfileLootQueueTick(s)
 if not A.IsHost()or not A.LMContextValid(s)then return end
 local q=queue(s);if not q.running or q.paused then return end
 if InCombatLockdown and InCombatLockdown()then q.reason='COMBAT';return end
 if s.round then q.reason=s.round.paused and 'AUCTION_PAUSED'or s.round.phase;return end
 for _,d in ipairs(s.drops)do if d.pending or d.custodyPending then q.reason='WAIT_RECEIPT';return end end
 if q.current then
  local d=A.FindDrop(s,q.current)
  if d and(d.status=='AWARDED'or d.status=='CLOSED')then q.completed[d.id]=true;q.current=nil
  else q.reason=d and d.noWinner and 'NO_WINNER'or 'WAIT_SETTLEMENT';q.paused=true;return end
 end
 for _,d in ipairs(s.drops)do
  if not q.completed[d.id]and d.status~='AWARDED'and d.status~='CLOSED'then
   local batch=d.bossBatch and q.batches[d.bossBatch]
   local inScope=q.mode~='AFTER_BOSS'or q.manualScope or batch and batch.inspected
   if inScope then
    local action=A.ProfileLootAction(s,d)
    if action=='NATIVE'or action=='IGNORE'or action=='HOLD'or action=='GUILD_BANK'or action=='DE'then
     -- Collection is independent. These routes never become auctions.
    elseif d.reserve then q.reason='RESERVATION';return
    elseif not action then q.reason='WAIT_ITEM_INFO';return
    elseif action=='MANUAL'or d.queueBlocked or d.noWinner then q.reason=d.queueBlocked or 'MANUAL_DECISION';q.paused=true;return
    elseif not d.inspectionComplete and not d.receiptProof then q.reason='WAIT_ITEM_INFO';return
    elseif GetTime()<(d.queueReadyAt or batch and batch.readyAt or 0)then q.reason='WAIT_LOOT_BATCH';return
    else
     local w=A.lootWindow;local corpse=w and d.window==w.id and A.ItemID(GetLootSlotLink(d.slot or 0))==d.item
     local custody=d.custody=='LM'and A.Name(d.confirmedCustodian or d.custodian)==A.Name(s.roles.lm)
     if not corpse and not custody then q.reason='WAIT_CUSTODY';return end
     local r,e=A.Start(d,action,s.lm.spec or 'MS')
     if r then q.current=d.id;q.reason='RUNNING'else q.reason=e or 'START_REJECTED';q.paused=true end
     return
    end
   end
  end
 end
 q.reason='WAIT_LOOT'
end
local start=A.Start
function A.Start(drop,mode,spec,override)
 local s=A.Active()
 if configured(s)then
  mode=A.ProfileLootAction(s,drop)
  if mode~='ROLL'and mode~='DKP'then return nil,'MANUAL_DECISION'end
  if mode=='DKP'and not s.financial then return nil,'NO_WRITE'end
 end
 local r,e=start(drop,mode,spec,override)
 if r and configured(s)then drop.queueBlocked=nil;if queue(s).running then queue(s).current=drop.id end end
 return r,e
end
local cancel=A.CancelLMAuction
function A.CancelLMAuction()
 local s=A.Active();local d=s and s.round and A.FindDrop(s,s.round.drop);local ok,e=cancel()
 if ok and configured(s)then local q=queue(s);q.paused=true;q.reason='CANCELLED';q.current=nil;if d then d.queueBlocked='CANCELLED'end end
 return ok,e
end
local handler=A.HandleRoleProtocol
function A.HandleRoleProtocol(kind,d,channel,sender)
 if kind=='PROFILE_BOSS_BATCH'then
  local s=A.Active()
  if configured(s)and channel=='RAID'and type(d)=='table'and d.session==s.id and d.epoch==s.roles.epoch and A.TrustedRolePeer(sender,'rl')and type(d.at)=='number'and math.abs(time()-d.at)<60 then A.RecordProfileLootBoss(s,d.boss)end
  return true
 end
 return handler(kind,d,channel,sender)
end
