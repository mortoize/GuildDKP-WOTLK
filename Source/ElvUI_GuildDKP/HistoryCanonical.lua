local _,A=...
-- The optional Loot log is a projection of ORIGINAL equipment. Financial and
-- operational records retain their own storage and evidence requirements.
local stamps={}
local function managed()
 local s=A.Active();return s and s.active and s.rolesAccepted and A.HasLootPolicy(s)and A.LMContextValid(s)and s
end
function A.RecordCanonicalLoot(s,d,visit)
 if A.sim or not s or not d or not A.HasLootPolicy(s)then return end
 local db=A.ObservedHistory();if not db then return end
 local entry
 for _,r in ipairs(db.loot)do if r.originDrop==d.id then entry=r;break end end
 if not entry then
  if A.LootLogItemEligible(d.item)==false or d.logDisenchantable==false then return end
  visit=visit or A.ObserveRaidHistory()
  if not visit or visit.session~=s.id and not(d.origin and visit.session==d.origin.session)then return end
  visit.logSeen=visit.logSeen or {};local seen=visit.logSeen[d.id]
  if not seen then seen={minimum=A.LootRecordMinimum(),at=time()};visit.logSeen[d.id]=seen end
  if seen.skip then return end
  local q=d.quality or A.HistoryItemQuality(d.item,d.label)
  if not q or A.LootLogItemEligible(d.item)==nil then if time()-seen.at>30 then seen.skip=true end;return end
  if q<seen.minimum then seen.skip=true;return end
  db.serial=db.serial+1
  entry={id='ORIGIN:'..A.Name(A.Viewer())..':'..d.id,originDrop=d.id,item=d.item,label=d.label,quality=q,quantity=d.quantity or 1,
   historyRaid=visit.id,session=d.raidSession or s.id,raid=d.origin and d.origin.raid or s.name,stamp=d.observedAt or time(),source='ORIGINAL_ITEM',observed=true}
  db.loot[#db.loot+1]=entry
 end
 local character,mode,received,cost,roll
 if d.status=='AWARDED'then character=d.winner;received=true;cost=d.cost
  local awardID=d.id..':AWARD'
  for _,e in ipairs(A.ActiveBook().loot or {})do if e.id==awardID then mode=e.mode;roll=e.roll;break end end
 elseif s.round and s.round.drop==d.id and s.round.phase=='AWARD'and s.round.winner then
  character=s.round.winner.character;mode=s.round.mode;cost=s.round.mode=='DKP'and s.round.winner.amount or 0
 elseif A.MandatoryLootRoute(s,d)=='NATIVE'and d.receiptProof then character=d.custodian;mode='NATIVE';received=true
 end
 local changed=entry.character~=character or entry.mode~=mode or entry.received~=(received or false)or entry.cost~=cost
 entry.character=character;entry.mode=mode;entry.received=received or false;entry.cost=cost;entry.roll=roll
 if changed then db.revision=(db.revision or 0)+1 end
 return entry
end
local function sync(s)
 if not s or not A.HasLootPolicy(s)then return end
 local stamp=table.concat({tostring(s.revision),tostring(s.lootRevision),tostring(#s.drops),tostring(A.ActiveBook().lootSerial)},':')
 if stamps[s.id]==stamp then return end;stamps[s.id]=stamp
 local visit=A.ObserveRaidHistory()
 for _,d in ipairs(s.drops)do A.RecordCanonicalLoot(s,d,visit)end
end
local wins=A.UpdateProvisionalWins
function A.UpdateProvisionalWins(s,...)local result=wins(s,...);if not A.sim then sync(s)end;return result end
local award=A.RecordObservedAward
function A.RecordObservedAward(item,...)
 if managed()or not A.LootLogItemEligible(item)then return end
 return award(item,...)
end
local native=A.ObserveLootHistory
local deferred={}
function A.ObserveLootHistory(message)
 if managed()then return end
 local item=A.ItemID(message)
 if not item then return end
 local eligible=A.LootLogItemEligible(item)
 if eligible==nil then
  local visit=A.ObserveRaidHistory();if not visit then return end
  for i=#deferred,1,-1 do if GetTime()-deferred[i].at>30 then table.remove(deferred,i)end end
  if #deferred<32 then deferred[#deferred+1]={item=item,message=message,visit=visit.id,at=GetTime(),minimum=A.LootRecordMinimum()}end
  return
 end
 if not eligible then return end
 return native(message)
end
local window=A.ObserveLootWindow
function A.ObserveLootWindow()
 if managed()then return end
 local db=A.ObservedHistory();local r=db and db.raids[db.active or''];local before={}
 for k in pairs(r and r.lootWindows or {})do before[k]=true end
 local result=window();r=db and db.raids[db.active or'']
 for k,e in pairs(r and r.lootWindows or {})do if not before[k]and not A.LootLogItemEligible(e.item)then r.lootWindows[k]=nil end end
 return result
end
local rows=A.HistoryLootRows
function A.HistoryLootRows()
 local book=A.ActiveBook();if not A.sim then for _,s in pairs(book.raids or {})do sync(s)end;sync(A.Active())end
 local originals,keys={},{}
 for _,r in ipairs(book.observedHistory and book.observedHistory.loot or {})do if r.originDrop then keys[r.originDrop]=true end end
 for _,r in ipairs(rows())do
  local dropID=type(r.id)=='string'and r.id:gsub(':AWARD$','')
  if A.LootLogItemEligible(r.item)and not r.originDrop and not keys[dropID]then originals[#originals+1]=r end
 end
 for _,r in ipairs(book.observedHistory and book.observedHistory.loot or {})do if r.originDrop and A.LootLogItemEligible(r.item)then originals[#originals+1]=A.Copy(r)end end
 table.sort(originals,function(a,b)return(a.stamp or 0)>(b.stamp or 0)end)
 return originals
end
local drops=A.HistoryDropRows
function A.HistoryDropRows()
 local out={};for _,r in ipairs(drops())do if A.LootLogItemEligible(r.item)then out[#out+1]=r end end;return out
end
local f=CreateFrame('Frame');f:RegisterEvent('GET_ITEM_INFO_RECEIVED')
f:SetScript('OnEvent',function()
 stamps={};local todo=deferred;deferred={};local visit=A.ObserveRaidHistory()
 for _,r in ipairs(todo)do if not managed()and visit and visit.id==r.visit and GetTime()-r.at<=30 then
  local eligible=A.LootLogItemEligible(r.item)
  if eligible==nil then deferred[#deferred+1]=r
  elseif eligible then
   local minimum=A.LootRecordMinimum;A.LootRecordMinimum=function()return r.minimum end
   pcall(native,r.message);A.LootRecordMinimum=minimum
  end
 end end
end)
