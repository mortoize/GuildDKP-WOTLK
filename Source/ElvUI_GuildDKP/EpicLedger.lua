local _,A=...
local newDrop,held,confirm,commit,publish,transfer=A.NewDrop,A.FindHeldLoot,A.ConfirmLMCustody,A.Commit,A.Publish,A.Transfer
local function modern(s) return s and s.protocol==3 end
function A.StoredRaid(id)
 local s=A.Active();if s and s.id==id then return s end
 return A.ActiveBook().raids and A.ActiveBook().raids[id]
end
function A.RaidLootAuthority(s,role)
 return modern(s) and s.rolesAccepted and s.roles and A.Name(A.Viewer())==A.Name(s.roles[role]) and
  (A.sim or A.GetRoster()[A.Name(A.Viewer())]~=nil)and(role~='rl'or A.sim or s.financial==false or A.OfficerEditable())
end
function A.RaidRolePeer(s,sender,role)
 local key=A.Name(sender)
 return modern(s) and s.rolesAccepted and key==A.Name(s.roles[role]) and
  (A.GetRoster()[key]~=nil or s.rewardsClosed and (s.members or s.roster) and (s.members or s.roster)[key]~=nil)
end
function A.WithRaidLootSession(id,fn,...)
 local active=A.Active();local args={...};local d=args[1]
 if active and active.id~=id and type(d)=='table' and d.id then
  local projected=A.FindDrop(active,d.id)
  if projected and projected.auctionContext==active.id then return fn(...) end
  if fn==A.Start or fn==A.Transfer then
   local copy,err=A.ProjectArchivedLoot(id,d.id);if not copy then return nil,err end
   args[1]=copy;return fn(unpack(args))
  end
 end
 local s=A.StoredRaid(id);if not s or not A.RaidLootAuthority(s,'lm') then return nil,'NO_AUTHORITY' end
 local previous=A.session
 if previous~=s and previous and previous.round and previous.round.phase~='AWARD' then return nil,'BUSY' end
 A.session=s
 local ok,result,err=pcall(fn,...)
 A.session=previous
 if not ok then error(result) end
 return result,err
end
function A.PublicEpicDrop(d)
 local out={}
 for _,key in ipairs({'id','item','label','boss','source','status','winner','cost','difficulty','quantity','quality','custody','custodian',
  'disposition','observedAt','receivedAt','deliveredAt','origin','lootMode','heldId','noWinner','provenance','ledgerRevision','raidSession','auctionContext','confirmedCustodian',
  'manualDecision','manualAllocation','closure','classification','bossBatch','inspectionComplete','receiptProof','routeOverride','nativeBOP','logDisenchantable','nativeOnly','nativeCompleted'}) do out[key]=A.Copy(d[key]) end
 if d.reserve then out.reserve={character=d.reserve.character,cost=d.reserve.cost,note=d.reserve.note,blocked=d.reserve.blocked,auto=d.reserve.auto} end
 if d.pending then out.deliveryPending=true;out.deliveryError=d.pending.error;out.receiptConfirmed=d.pending.received end
 if d.custodyPending then out.collecting=d.custodyPending.target end
 local r=A.ActiveBook().fundReservations and A.ActiveBook().fundReservations[d.id]
 out.heldCost=r and (r.state=='HELD' and r.cost or 0) or d.heldCost or 0
 out.chargedCost=d.status=='AWARDED' and (d.cost or 0) or 0
 return out
end
function A.LootProgress(d)
 local hold=A.ActiveBook().fundReservations and A.ActiveBook().fundReservations[d.id]
 return {
  receipt=(d.receiptProof=='CHAT_MSG_LOOT'or d.receiptProof=='GROUP_RECEIPT'or d.deliveryProof=='CHAT_MSG_LOOT'or d.deliveryProof=='NATIVE_TRADE_COMPLETE'or d.pending and d.pending.received==true)and'CONFIRMED'or'UNCONFIRMED',
  allocation=d.status=='AWARDED'and'DELIVERED'or d.status=='CLOSED'and'CLOSED'or(d.winner or d.reserve)and'SELECTED'or'PENDING',
  finance=d.status=='AWARDED'and'POSTED'or(hold and hold.state=='HELD'or(d.heldCost or 0)>0)and'HELD'or'UNPOSTED',
  cost=d.status=='AWARDED'and(d.cost or d.chargedCost or 0)or hold and hold.state=='HELD'and hold.cost or d.heldCost or 0,
 }
end
function A.EpicRows(id,includeProjected)
 local s=id and A.StoredRaid(id) or A.Active();local rows={}
 for _,d in ipairs(s and s.drops or {}) do if d.quality==4 and not A.IsCurrencyItem(d.item)and (includeProjected or not d.raidSession or d.raidSession==s.id) then rows[#rows+1]=A.PublicEpicDrop(d) end end
 table.sort(rows,function(a,b) return a.id<b.id end);return rows
end
function A.ReconcileProjectedLoot(session)
 if A.InvalidateFinanceBlockers then A.InvalidateFinanceBlockers() end
 local book=A.ActiveBook();book.raids=book.raids or {};book.raids[session.id]=session
 for _,d in ipairs(session.drops)do
  local owner=d.raidSession
  if owner and owner~=session.id and d.origin and d.origin.session==owner then
   local original=book.raids[owner]
   if not original then
    original={id=owner,name=d.origin.raid,difficulty=d.origin.difficulty,revision=0,drops={},active=false,rewardsClosed=true,readOnlyProjection=true}
    book.raids[owner]=original
   end
   local found=false
   for index,row in ipairs(original.drops)do if row.id==d.id then original.drops[index]=d;found=true;break end end
   if not found then original.drops[#original.drops+1]=d end
  end
 end
end
function A.ProjectArchivedLoot(id,dropID)
 local current=A.Active();local original=A.StoredRaid(id);local d=original and A.FindDrop(original,dropID)
 if not current or current.protocol~=3 or current.id==id or not d or not original.rewardsClosed or not A.IsHost() or not A.RaidLootAuthority(original,'lm') or
  A.Name(current.roles.lm)~=A.Name(original.roles.lm) then return nil,'NO_AUTHORITY' end
 if d.pending or d.custodyPending or d.status~='WAIT' and d.status~='RESERVED' or current.round then return nil,'BUSY' end
 if d.custody=='LM' and A.Name(d.confirmedCustodian or d.custodian or original.roles.lm)~=A.Name(A.Viewer()) then return nil,'NO_CUSTODY' end
 d.raidSession=id;d.auctionContext=current.id
 d.origin=d.origin or {session=id,raid=original.name,difficulty=d.difficulty or original.difficulty,boss=d.boss}
 if not A.FindDrop(current,d.id)then current.drops[#current.drops+1]=d end
 A.Touch(current);A.Publish(d,nil,true);return d
end
function A.EditEpicRecord(id,dropID,changes,reason)
 local s=A.StoredRaid(id);local d=s and A.FindDrop(s,dropID)
 if not d or not (A.RaidLootAuthority(s,'lm') or A.RaidLootAuthority(s,'rl')) then return nil,'NO_AUTHORITY' end
 local why,err=A.RequiredReason(reason);if not why then return nil,err end
 if d.pending or d.custodyPending or d.status=='AWARDED' then return nil,'BUSY' end
 local before={custodian=d.custodian,disposition=d.disposition}
 if changes.custodian then
  if not A.GetRoster()[A.Name(changes.custodian)] then return nil,'NOT_IN_RAID' end
  d.custodian=changes.custodian -- an administrative annotation is never receipt proof
 end
 if changes.disposition then
  if not ({MANUAL=true,AUCTION=true,DE=true,GUILD_BANK=true})[changes.disposition] then return nil,'INVALID_OPERATION' end
  d.disposition=changes.disposition
 end
 s.ledgerHistory=s.ledgerHistory or {};s.ledgerHistory[#s.ledgerHistory+1]={drop=dropID,before=before,after=A.Copy(changes),reason=why,actor=A.Viewer(),at=time()}
 d.ledgerRevision=(d.ledgerRevision or 0)+1;A.Touch(s)
 if s==A.Active() and A.IsHost() then A.Publish(d) else A.SendLedgerPage(s) end
 return d
end
function A.SendLedgerPage(s,target,after)
 if A.sim or not s or not (A.RaidLootAuthority(s,'lm') or A.RaidLootAuthority(s,'rl')) then return end
 if not target and GetNumRaidMembers()==0 then return end
 local rows=A.EpicRows(s.id);local page={};after=after or 0
 for i=after+1,math.min(after+8,#rows) do page[#page+1]=rows[i] end
 A.Transmit('LEDGER_PAGE',{session=s.id,epoch=s.roles.epoch,revision=s.revision,after=after,rows=page,more=after+#page<#rows,
  name=s.name,difficulty=s.difficulty,roles=s.roles},target and 'WHISPER' or 'RAID',target)
end
function A.FindHeldLoot(id,dropID)
 if A.IsCurrencyItem(id)then return nil end
 if not modern(A.Active()) then return held(id) end
 local found,key
 for k,d in pairs(A.ActiveBook().heldLoot or {}) do
  if d.item==id and (not dropID or k==dropID) then if found then return nil,nil,'AMBIGUOUS_COPY' end;found,key=d,k end
 end
 return found,key
end
function A.NewDrop(value,boss,slot,window,source)
 if A.IsCurrencyItem(value)then return nil,'CURRENCY'end
 local s=A.Active();if not modern(s) then return newDrop(value,boss,slot,window,source) end
 if not A.IsHost() then return nil,'NO_AUTHORITY' end
 local item=A.ItemID(value);local quality=item and select(3,GetItemInfo(item))
 if quality~=4 and not(s.policy and quality and A.ProfileTrackQuality(s,quality))then return nil,quality and 'NOT_EPIC'or 'WAIT_ITEM_INFO'end
 if not slot then
  local d,key,err=A.FindHeldLoot(item)
  if err then return nil,err end
  if d then
   if d.origin and d.origin.session~=s.id then return nil,'USE_ARCHIVED_DROP' end
   return A.FindDrop(s,key)
  end
 end
 local d=newDrop(value,boss,slot,window,source)
 if d then
  d.quality=quality;d.quantity=1;d.raidSession=s.id;d.observedAt=time();d.provenance=slot and 'CORPSE'or 'MANUAL';d.ledgerRevision=1
  A.ObserveResultAuthorization(s);A.Touch(s);A.Publish(d)
 end
 return d
end
function A.CaptureEpicLoot()
 local s,w=A.Active(),A.lootWindow;if not modern(s) or not w or not A.IsHost() then return end
 local used={};for _,d in pairs(w.slots) do used[d.id]=true end
 for slot=1,GetNumLootItems() do
  local link=GetLootSlotLink(slot);local item=A.ItemID(link);local quality=item and select(3,GetItemInfo(item))
  if not A.IsCurrencyItem(item)and(quality==4 or s.policy and quality and A.ProfileTrackQuality(s,quality))and not w.slots[slot]then
   local match
   if w.guid then
    for _,d in ipairs(s.drops) do
     if d.physicalSource==w.guid and d.item==item and not used[d.id] and not d.custody and d.status~='AWARDED' then
      if not match or d.originalSlot==slot then match=d end
      if d.originalSlot==slot then break end
     end
    end
   end
   local d=match or A.NewDrop(link,w.boss,slot,w.id,w.boss)
   if d then
    d.slot=slot;d.window=w.id;d.physicalSource=w.guid;d.originalSlot=d.originalSlot or slot
    d.provenance=w.guid and 'TARGET_GUID_HINT' or 'UNCERTAIN_SOURCE'
    d.quantity=GetLootSlotInfo and tonumber(select(3,GetLootSlotInfo(slot))) or 1
    d.quantity=math.max(1,d.quantity or 1);w.slots[slot]=d;used[d.id]=true
    A.Publish(d)
   end
  end
 end
end
function A.RouteModernDrop(s,d)
 if A.IsCurrencyItem(d.item)then return false end
 if s.policy and s.policy.schema==4 then return A.ProfileCollectDrop(s,d)end
 if not A.IsHost() or d.quality~=4 or d.custody or d.pending or d.custodyPending or d.status=='AWARDED' then return false end
 if d.reserve then
  if d.reserve.auto and not d.reserve.blocked then A.ObserveResultAuthorization(s);A.Publish(d,nil,true);return A.Transfer(d,true) end
  return false
 end
 local action=d.disposition or A.LMQualityAction(d,s.lm)
 if not action then return false end
 if action=='AUCTION' and not s.lm.autoCollect then return false end
 local target=s.roles.lm;local route=action=='GUILD_BANK' and 'GUILD_BANK' or 'LM'
 if action=='DISENCHANT' or action=='DE' then
  local de=A.GetRoster()[A.Name(s.lm.disenchanter)]
  if de and A.LMDisenchantable(d.item) then target=de.name;route='DE' end
 end
 local candidate=A.MasterLootSlot(d,target);if not candidate then return false end
 d.custodyPending={target=target,route=route,time=GetTime(),before=GetItemCount(d.item) or 0}
 if not pcall(GiveMasterLoot,d.slot,candidate) then d.custodyPending=nil;return nil,'WRITE_REJECTED' end
 A.Touch(s);A.Publish(d);return true
end
function A.AssignUnclaimedLoot(drop,target,disposition,reason)
 local s=A.Active();if not modern(s) or not A.IsHost() or not drop or not drop.noWinner or drop.pending or drop.custodyPending or drop.status=='AWARDED' then return nil,'NO_AUTHORITY' end
 if disposition~='MANUAL' and disposition~='DE' then return nil,'INVALID_OPERATION' end
 local why,err=A.RequiredReason(reason);if not why then return nil,err end
 local member=A.GetRoster()[A.Name(target)];if not member then return nil,'NO_RECIPIENT' end
 drop.manualAllocation={actor=A.Viewer(),target=member.name,reason=why,disposition=disposition,at=time()}
 drop.reserve={character=member.name,cost=0,note=why,auto=false};drop.status='RESERVED';drop.disposition=disposition
 A.Touch(s);A.ObserveResultAuthorization(s);A.Publish(drop,nil,true);return drop
end
function A.ReleaseLootReservation(drop,reason)
 local s=A.Active();if not modern(s) or not A.IsHost() or not drop or drop.status~='RESERVED' or drop.pending or drop.custodyPending then return nil,'BUSY' end
 local why,err=A.RequiredReason(reason);if not why then return nil,err end
 drop.reservationRelease={actor=A.Viewer(),at=time(),reason=why,reserve=A.Copy(drop.reserve)};drop.reserve=nil;drop.status='WAIT'
 local hold=A.ActiveBook().fundReservations and A.ActiveBook().fundReservations[drop.id];if hold then hold.state='RELEASED'end
 A.ObserveResultAuthorization(s);A.Touch(s);A.Publish(drop,nil,true);return true
end
function A.CloseEpicObservation(id,dropID,disposition,reason)
 local s=A.StoredRaid(id);local d=s and A.FindDrop(s,dropID)
 if not d or not (A.RaidLootAuthority(s,'lm') or A.RaidLootAuthority(s,'rl')) then return nil,'NO_AUTHORITY' end
 local why,err=A.RequiredReason(reason);if not why then return nil,err end
 if disposition~='LEFT' and disposition~='LOST' or d.pending or d.custodyPending or d.status~='WAIT' then return nil,'BUSY' end
 local hold=A.ActiveBook().fundReservations and A.ActiveBook().fundReservations[d.id];if hold and hold.state=='HELD'then return nil,'BUSY'end
 d.status='CLOSED';d.disposition=disposition;d.closedAt=time();d.closure={actor=A.Viewer(),reason=why,at=time()}
 if A.ActiveBook().heldLoot then A.ActiveBook().heldLoot[d.id]=nil end
 A.Touch(s);if s==A.Active() then A.Publish(d)else A.SendLedgerPage(s)end;return true
end
function A.ConfirmLMCustody(id,name,dropID,proof)
 if not modern(A.Active()) then return confirm(id,name) end
 if proof~='CHAT_MSG_LOOT' and proof~='GROUP_RECEIPT' then return false end
 local s=A.Active();local found
 for _,d in ipairs(s.drops) do
  if d.item==id and (not dropID or d.id==dropID) and d.custodyPending and A.Name(d.custodyPending.target)==A.Name(name) then
   if found then return false end;found=d
  end
 end
 if not found then return false end
 if proof=='CHAT_MSG_LOOT' and found.slot and not found.custodyPending.slotCleared then return false end
 local ok=confirm(id,name)
 if ok then
  found.custodian=name;found.receivedAt=time();found.receiptProof=proof
  found.confirmedCustodian=name
  if found.custody=='LM' then found.heldId=found.id;A.ActiveBook().heldLoot[found.id]=A.Copy(found) end
  if found.custody=='DE' then found.disposition='DE';found.deliveredAt=time();found.cost=0 end
  if found.guildBank then found.disposition='GUILD_BANK' end
  A.Publish(found)
 end
 return ok
end
local deferredReceipts={}
function A.ObserveEpicReceipt(id,name,text,quantity)
 if A.IsDisenchantMaterial(id)then return false end
 if A.IsCurrencyItem(id)then return false end -- History.lua retains the native receipt.
 local s=A.Active();local quality=select(3,GetItemInfo(id))
 if A.HasLootPolicy(s)and(A.sim or not A.LMContextValid(s))then return false end
 if modern(s)and A.IsHost()and not quality then
  for i=#deferredReceipts,1,-1 do if GetTime()-deferredReceipts[i].at>30 then table.remove(deferredReceipts,i)end end
  if #deferredReceipts<32 then deferredReceipts[#deferredReceipts+1]={id=id,name=name,text=text,quantity=quantity,session=s.id,epoch=s.roles.epoch,at=GetTime()}end
  return false
 end
 if not modern(s)or not A.IsHost()or quality~=4 and not(s.policy and quality and A.ProfileTrackQuality(s,quality))then return false end
 if not A.GetRoster()[A.Name(name)] then return false end
 for _,d in ipairs(s.drops)do
  local p=d.custodyPending or d.pending
  if d.item==id and p and A.Name(p.target)==A.Name(name) and d.slot and not p.slotCleared then
   p.lootReceiptObserved={id=id,name=name,text=text,quantity=quantity};return true
  end
 end
 if A.ConfirmLMCustody(id,name,nil,'CHAT_MSG_LOOT') then return true end
 local found
 for _,d in ipairs(s.drops) do
  if d.item==id and d.pending and A.Name(d.pending.target)==A.Name(name) then if found then return false end;found=d end
 end
 if found then found.deliveryProof='CHAT_MSG_LOOT';found.pending.received=true;A.Commit(found);return true end
 -- Group Loot is recorded from actual receipt; Need/Pass alone proves no custody.
 local method=GetLootMethod()
 if method=='group' then
  local d
  for _,row in ipairs(s.drops) do if row.item==id and not row.custody and not row.pending and not row.custodyPending and row.status~='AWARDED'and(row.status~='CLOSED'or row.nativeOnly and not row.receiptProof)then
   if d then s.receiptAmbiguity={item=id,recipient=name,quantity=quantity,at=time()};return false end;d=row
  end end
  if not d then
   d=A.Drop(s,id,A.Label(id),'Group Loot',A.Category(id));d.quality=quality;d.quantity=quantity or 1;d.raidSession=s.id;d.observedAt=time();d.provenance='GROUP_RECEIPT';A.ReserveDrop(A.Prefs(),s,d)
  end
  if d then
   d.custodian=name;d.custody=A.Name(name)==A.Name(s.roles.lm) and 'LM' or 'RAID_MEMBER';d.receivedAt=time();d.receiptProof='CHAT_MSG_LOOT';d.slot=nil;d.window=nil
   d.confirmedCustodian=name
   d.origin={raid=s.name,difficulty=d.difficulty or s.difficulty,boss=d.boss,session=s.id}
   local route=A.MandatoryLootRoute(s,d)
   if A.HasLootPolicy(s)and(route=='NATIVE'or route=='DE'or route=='GUILD_BANK')then
    d.nativeOnly=true;d.status='CLOSED';d.disposition=route=='DE'and'DE_PENDING'or route;d.closedAt=time()
    if route=='GUILD_BANK'and d.custody=='LM'then d.guildBank=true;d.custody='GUILD_BANK'end
   end
   if d.custody=='LM'and not d.nativeOnly then d.heldId=d.id;A.ActiveBook().heldLoot=A.ActiveBook().heldLoot or {};A.ActiveBook().heldLoot[d.id]=A.Copy(d) end
   A.Touch(s);A.Publish(d);return true
  end
 end
 return false
end
function A.Commit(drop,quiet)
 if drop and A.IsCurrencyItem(drop.item)then return nil,'CURRENCY'end
 local s=A.Active()
 if modern(s) and not A.sim and not (drop.pending and drop.pending.received) and not drop.deliveryProof then return nil,'RECEIPT_REQUIRED' end
 local entry,err=commit(drop,quiet)
 if entry and modern(s) then
  if A.ActiveBook().heldLoot then A.ActiveBook().heldLoot[drop.heldId or drop.id]=nil end
  drop.deliveredAt=time();drop.disposition=drop.manualAllocation and drop.manualAllocation.disposition or entry.mode=='FOGLALT' and 'RESERVED' or 'AWARDED'
  if drop.disposition=='DE' then drop.deRecipient=entry.character end
  A.Publish(drop)
 end
 return entry,err
end
function A.Transfer(drop,automatic)
 if drop and A.IsCurrencyItem(drop.item)then return nil,'CURRENCY'end
 local s=A.Active();if modern(s)then local ok,err=A.CheckDeliveryFunds(s,drop);if not ok then return nil,err end end
 return transfer(drop,automatic)
end
function A.Publish(drop,target,snapshot)
 local s=A.Active();if modern(s) then A.UpdateProvisionalWins(s) end
 if modern(s) and not A.sim and not target and GetNumRaidMembers()==0 and GetNumPartyMembers()==0 then return end
 if modern(s) and A.book.live and s.id~=A.book.live.id then return A.SendLedgerPage(s,target) end
 return publish(drop,target,snapshot)
end
local previous=A.HandleRoleProtocol
function A.HandleRoleProtocol(kind,d,channel,sender)
 if kind=='LEDGER_REQUEST' or kind=='LEDGER_PAGE' then
  local s=type(d)=='table' and A.StoredRaid(d.session)
  if not modern(s) or not s.roles or d.epoch~=s.roles.epoch or not (A.GetRoster()[A.Name(sender)] or s.rewardsClosed and (s.members or s.roster or {})[A.Name(sender)]) then return true end
  if kind=='LEDGER_REQUEST' then
   if channel=='WHISPER' and (A.RaidLootAuthority(s,'lm') or A.RaidLootAuthority(s,'rl')) and A.Number(d.after or 0,0,100000) then A.SendLedgerPage(s,sender,d.after) end
  elseif channel=='RAID' or channel=='WHISPER' then
   if A.Name(sender)~=A.Name(s.roles.lm) and A.Name(sender)~=A.Name(s.roles.rl) then return true end
   if type(d.rows)~='table' or #d.rows>8 or not A.Number(d.revision,0,1000000000) or d.revision<(s.ledgerRevision or 0) then return true end
   if A.InvalidateFinanceBlockers then A.InvalidateFinanceBlockers() end
   s.ledgerRevision=d.revision
   for _,row in ipairs(d.rows) do
    if type(row)=='table' and type(row.id)=='string' and row.quality==4 and A.ItemID(row.item) then
     local old=A.FindDrop(s,row.id)
     if old then for k,v in pairs(row) do old[k]=A.Copy(v) end else s.drops[#s.drops+1]=A.Copy(row) end
    end
   end
   if d.more and channel=='WHISPER' then A.Transmit('LEDGER_REQUEST',{session=s.id,epoch=s.roles.epoch,after=(d.after or 0)+#d.rows},'WHISPER',sender) end
   if A.Refresh then A.Refresh() end
  end
  return true
 end
 return previous(kind,d,channel,sender)
end
local frame=CreateFrame('Frame');frame:RegisterEvent('GET_ITEM_INFO_RECEIVED')
frame:RegisterEvent('LOOT_SLOT_CLEARED')
frame:SetScript('OnEvent',function(_,event,rollID)
 if event=='LOOT_SLOT_CLEARED' then
  local w=A.lootWindow;local d=w and w.slots[rollID];local p=d and (d.custodyPending or d.pending)
  if p then
   p.slotCleared=true;local receipt=p.lootReceiptObserved
   if receipt then A.ObserveEpicReceipt(receipt.id,receipt.name,receipt.text,receipt.quantity)end
  end
  return
 end
 if event=='GET_ITEM_INFO_RECEIVED' then
  local todo=deferredReceipts;deferredReceipts={};local s=A.Active()
  for _,r in ipairs(todo)do if s and s.id==r.session and s.roles.epoch==r.epoch and GetTime()-r.at<=30 and GetItemInfo(r.id)then A.ObserveEpicReceipt(r.id,r.name,r.text,r.quantity)else if GetTime()-r.at<=30 and s and s.id==r.session and s.roles.epoch==r.epoch then deferredReceipts[#deferredReceipts+1]=r end end end
  if A.IsHost()then A.CaptureLMLoot()end;return
 end

end)

-- The LM selects the exact ledger copy, then places the item in the native trade UI.
-- Closing the trade window or a changing bag count is not delivery evidence.
function A.PrepareBagDelivery(sessionID,dropID)
 local s=A.StoredRaid(sessionID);local d=s and A.FindDrop(s,dropID)
 local current=A.Active()
 if current and current.id~=sessionID and d and d.auctionContext==current.id and A.FindDrop(current,d.id)then return A.PrepareBagDelivery(current.id,dropID)end
 if not d or not A.RaidLootAuthority(s,'lm') or d.pending or d.custodyPending or d.status=='AWARDED' then return nil,'BUSY' end
 if d.custody~='LM' or A.Name(d.custodian or s.roles.lm)~=A.Name(A.Viewer()) then return nil,'NO_CUSTODY' end
 local target,cost,mode,spec,bank=A.AwardTarget(s,d)
 if not target or not A.GetRoster()[A.Name(target)] then return nil,'NO_RECIPIENT' end
 local funded,err=A.CheckDeliveryFunds(s,d);if not funded then return nil,err end
 if A.tradeDelivery then return nil,'BUSY' end
 A.tradeDelivery={session=s.id,drop=d.id,item=d.item,quantity=d.quantity or 1,target=target,cost=cost,bank=bank}
 d.pending={target=target,bank=bank,time=GetTime(),trade=true}
 if s==A.Active() then A.Publish(d) else A.SendLedgerPage(s) end
 return A.tradeDelivery
end
function A.AttestDelivery(sessionID,dropID,reason)
 local s=A.StoredRaid(sessionID);local d=s and A.FindDrop(s,dropID)
 if not d or not A.RaidLootAuthority(s,'lm') or d.status=='AWARDED' or d.custodyPending then return nil,'NO_AUTHORITY' end
 local why,err=A.RequiredReason(reason);if not why then return nil,err end
 local target,cost,_,_,bank=A.AwardTarget(s,d);if not target then return nil,'NO_RECIPIENT' end
 d.manualDelivery={actor=A.Viewer(),reason=why,target=target,cost=cost,at=time()}
 d.pending=d.pending or {target=target,bank=bank,time=GetTime()};d.pending.received=true;d.deliveryProof='LM_ATTESTATION'
 if A.tradeDelivery and A.tradeDelivery.drop==d.id then A.tradeDelivery=nil end
 return A.WithRaidLootSession(s.id,A.Commit,d)
end
local function tradeItems(p)
 if not GetTradePlayerItemLink or not GetTradePlayerItemInfo then return false end
 local count=0
 for slot=1,6 do
  if A.ItemID(GetTradePlayerItemLink(slot))==p.item then count=count+(tonumber(select(3,GetTradePlayerItemInfo(slot))) or 1) end
 end
 return count==p.quantity
end
local function cancelTradeSelection()
 local p=A.tradeDelivery;if not p then return end
 local s=A.StoredRaid(p.session);local d=s and A.FindDrop(s,p.drop)
 if d and d.pending and not d.pending.received then d.pending=nil end
 A.tradeDelivery=nil
 if s then if s==A.Active() then A.Publish(d) else A.SendLedgerPage(s) end end
end
function A.ObserveDeliveryTrade(event,a,b)
 local p=A.tradeDelivery;if not p then return false end
 if event=='TRADE_SHOW' then
  p.partner=A.Name(UnitName('NPC'));p.closed=nil;p.accepted=nil;p.ready=nil
 elseif (event=='TRADE_PLAYER_ITEM_CHANGED' or event=='TRADE_TARGET_ITEM_CHANGED') and not p.closed then p.accepted=nil;p.ready=nil
 elseif event=='TRADE_ACCEPT_UPDATE' then
  p.ready=p.partner==A.Name(p.target) and tradeItems(p)
  p.accepted=a==1 and b==1 and p.ready
 elseif event=='TRADE_CLOSED' then p.closed=GetTime()
 elseif event=='UI_ERROR_MESSAGE' or event=='TRADE_REQUEST_CANCEL' then cancelTradeSelection()
 elseif event=='UI_INFO_MESSAGE' and (a==ERR_TRADE_COMPLETE or b==ERR_TRADE_COMPLETE) and ERR_TRADE_COMPLETE then
  if not p.accepted or not p.ready or p.partner~=A.Name(p.target) or p.closed and GetTime()-p.closed>2 then return false end
  local s=A.StoredRaid(p.session);local d=s and A.FindDrop(s,p.drop)
  if not d or not d.pending or not A.RaidLootAuthority(s,'lm') then return false end
  d.pending.received=true;d.deliveryProof='NATIVE_TRADE_COMPLETE';d.receivedAt=time();A.tradeDelivery=nil
  A.WithRaidLootSession(s.id,A.Commit,d);return true
 end
 return false
end
local trade=CreateFrame('Frame')
for _,event in ipairs({'TRADE_SHOW','TRADE_PLAYER_ITEM_CHANGED','TRADE_TARGET_ITEM_CHANGED','TRADE_ACCEPT_UPDATE','TRADE_CLOSED','TRADE_REQUEST_CANCEL','UI_INFO_MESSAGE','UI_ERROR_MESSAGE'}) do trade:RegisterEvent(event) end
trade:SetScript('OnEvent',function(_,event,...) A.ObserveDeliveryTrade(event,...) end)
trade:SetScript('OnUpdate',function()
 local p=A.tradeDelivery;if p and p.closed and GetTime()-p.closed>2 then cancelTradeSelection() end
end)
