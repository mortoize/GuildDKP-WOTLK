local _,A=...
local T=A.Text
local statistics,lootWindow
local viewStamp={serial=0}
-- Cache display models only. Financial decisions keep their fresh readers.
-- Revisions update immediately; the two-second fallback also catches native
-- item-info availability and legacy writers without a revision notification.
function A.HistoryViewStamp()
 local book=A.ActiveBook();local active=A.Active();local observed=book and book.observedHistory;local now=GetTime()
 if viewStamp.book~=book or viewStamp.active~=active or viewStamp.raids~=(book and book.raids)or viewStamp.loot~=(book and book.loot)or viewStamp.observedRoot~=observed or viewStamp.revision~=(book and book.revision)or
  viewStamp.lootSerial~=(book and book.lootSerial)or viewStamp.observed~=(observed and observed.revision)or
  viewStamp.activeRevision~=(active and active.revision)or not viewStamp.at or now-viewStamp.at>=2 then
  viewStamp={serial=viewStamp.serial+1,book=book,active=active,raids=book and book.raids,loot=book and book.loot,observedRoot=observed,revision=book and book.revision,
   lootSerial=book and book.lootSerial,observed=observed and observed.revision,activeRevision=active and active.revision,at=now}
 end
 return viewStamp.serial
end
local function store()
 local b=A.ActiveBook();if not b then return end
 b.observedHistory=b.observedHistory or {schema=1,raids={},loot={},serial=0};return b.observedHistory
end
A.ObservedHistory=store
function A.LootRecordMinimum()
 return A.Number(A.Prefs().lootRecordMinimum,0,7)or 2
end
function A.HistoryItemQuality(item,link)
 if not item then return end
 local _,_,q=GetItemInfo(item);if q then return q end
 local color=type(link)=='string'and link:match('|c[fF][fF](%x%x%x%x%x%x)')
 local colors={['9d9d9d']=0,ffffff=1,['1eff00']=2,['0070dd']=3,a335ee=4,ff8000=5,e6cc80=6,['00ccff']=7}
 return color and colors[color:lower()]
end
function A.HistoryLootMatches(row,quality,mode)
 local q=row.quality or A.HistoryItemQuality(row.item,row.label)
 return (not quality or quality=='ALL'or q~=nil and q>=tonumber(quality))and(not mode or mode=='ALL'or mode=='UNKNOWN'and not row.mode or row.mode==mode)
end
function A.ObserveRaidHistory()
 if A.sim or not A.book or not A.settings then return end
 local db=store();local raid,mode,kind=A.LMInstance();local size=mode and mode:match('^%d+');local now=time()
 if kind~='raid'or not raid or not size or GetNumRaidMembers()==0 then
  local old=db.raids[db.active or ''];if old and not old.endedAt then old.endedAt=old.lastSeen or now end;db.active=nil;return
 end
 local r=db.raids[db.active or '']
 if not r or r.name~=raid or r.size~=size or r.endedAt or now-(r.lastSeen or 0)>900 then
  if r and not r.endedAt then r.endedAt=now end
  db.serial=db.serial+1;local id='OBS:'..A.Name(A.Viewer())..':'..now..':'..db.serial
  r={id=id,name=raid,size=size,difficulty=size,startedAt=now,members={},participation={},source='LOCAL_OBSERVATION'};db.raids[id]=r;db.active=id
 end
 local delta=math.max(0,math.min(5,now-(r.lastSeen or now)));r.lastSeen=now
 local s=A.Active();if s and s.active and not s.rewardsClosed and s.name==raid and s.size==size then r.session=s.id;s.observationID=r.id end
 local roster=A.GetRoster()
 for key,m in pairs(roster)do
  r.members[key]={name=m.name};local p=r.participation[key]or {name=m.name,joined=now,online=0,onlineSeconds=0};r.participation[key]=p
  if not p.bankChecked or now-p.bankChecked>=30 then local resolved=A.ResolveBank(m.name);if resolved then p.bank=resolved.bank end;p.bankChecked=now end
  if not m.unit or not UnitIsConnected or UnitIsConnected(m.unit)then p.online=p.online+1;p.onlineSeconds=p.onlineSeconds+delta;p.lastSeen=now end
 end
 db.revision=(db.revision or 0)+1;statistics=nil;return r
end
function A.HistoryRaids()
 local rows={};local b=A.ActiveBook()
 for id,s in pairs(b and b.raids or {})do rows[id]=s end
 local s=A.Active();if s and s.id then rows[s.id]=s end
 for id,r in pairs(b and b.observedHistory and b.observedHistory.raids or {})do
  local key=r.session and rows[r.session]and r.session or id;local existing=rows[key]
  if existing then
   local merged={id=key,name=existing.name,templateName=existing.templateName,size=existing.size,difficulty=existing.difficulty,startedAt=math.min(existing.startedAt or r.startedAt,r.startedAt),endedAt=existing.endedAt or r.endedAt,members=A.Copy(existing.members or existing.roster or {}),participation=A.Copy(existing.participation or {})}
   for k,m in pairs(r.members)do merged.members[k]=m end;for k,p in pairs(r.participation)do merged.participation[k]=p end;rows[key]=merged
  else rows[key]=r end
  -- Restarting financial control inside one observed visit is still one raid
  -- for attendance, rather than a second denominator entry.
  for other,s in pairs(rows)do if other~=key and s.observationID==id then rows[other]=nil end end
 end
 return rows
end
local function context()
 local r=A.ObserveRaidHistory();if not r then return end
 return store(),r
end
function A.RecordObservedAward(item,character,mode,cost,roll,host,spec)
 local db,r=context();if not db or not A.GetRoster()[A.Name(character)]then return end
 local q=A.HistoryItemQuality(item);if q and q<A.LootRecordMinimum()then return end
 -- Some native receipts arrive before the announcement. Enrich that
 -- receipt rather than displaying two copies of one item.
 for i=#db.loot,1,-1 do local e=db.loot[i]
  if e.received and not e.mode and e.item==item and A.Name(e.character)==A.Name(character)and e.historyRaid==r.id and math.abs(time()-e.stamp)<15 then
   e.mode=mode;e.cost=cost;e.roll=roll;e.host=host;e.spec=spec;return e
  end
 end
 db.serial=db.serial+1
 local entry={id='OBSLOOT:'..A.Name(A.Viewer())..':'..time()..':'..db.serial,item=item,quality=q,minimumQuality=A.LootRecordMinimum(),character=character,mode=mode,cost=cost,roll=roll,spec=spec,host=host,raid=r.name,historyRaid=r.id,stamp=time(),source='LEGACY_ANNOUNCEMENT',received=false}
 db.loot[#db.loot+1]=entry;return entry
end
function A.ObserveLootHistory(message)
 local db,r=context();if not db then return end
 local who,link,count
 for _,f in ipairs({{LOOT_ITEM_MULTIPLE, false},{LOOT_ITEM,false},{LOOT_ITEM_SELF_MULTIPLE,true},{LOOT_ITEM_SELF,true}})do
  if f[1]then
   local x,y,z=A.ParseLocalizedMessage(f[1],message)
   if x then if f[2]then who,link,count=A.Viewer(),x,y else who,link,count=x,y,z end;break end
  end
 end
 if type(who)=='string'then who=who:match('|Hplayer:([^:|]+)')or who:gsub('|c%x%x%x%x%x%x%x%x',''):gsub('|r','')end
 local member=A.GetRoster()[A.Name(who)];local item=A.ItemID(link);if not item or not member then return end;who=member.name
 local quality=A.HistoryItemQuality(item,link);if quality and quality<A.LootRecordMinimum()then return end
 for i=#db.loot,1,-1 do local e=db.loot[i]
  if not e.received and e.item==item and A.Name(e.character)==A.Name(who)and e.historyRaid==r.id and time()-e.stamp>=0 and time()-e.stamp<300 then e.received=true;e.receivedAt=time();e.quantity=tonumber(count)or 1;e.quality=quality;e.label=link;return e end
 end
 db.serial=db.serial+1;local e={id='OBSLOOT:'..A.Name(A.Viewer())..':'..time()..':'..db.serial,item=item,label=link,quality=quality,minimumQuality=A.LootRecordMinimum(),character=who,raid=r.name,historyRaid=r.id,stamp=time(),receivedAt=time(),received=true,quantity=tonumber(count)or 1,source='NATIVE_LOOT_MESSAGE'}
 db.loot[#db.loot+1]=e;return e
end
function A.HistoryLootRows()
 local b=A.ActiveBook();local rows={}
 local receipts={}
 for _,r in ipairs(b and b.loot or {})do
  local copy=A.Copy(r);rows[#rows+1]=copy;local key=tostring(r.item)..'/'..A.Name(r.character)
  receipts[key]=receipts[key]or {};receipts[key][#receipts[key]+1]={row=copy,stamp=r.stamp or 0}
 end
 for _,r in ipairs(b and b.observedHistory and b.observedHistory.loot or {})do
  if not r.quality then r.quality=A.HistoryItemQuality(r.item,r.label)end
  local match=false
  for _,receipt in ipairs(receipts[tostring(r.item)..'/'..A.Name(r.character)]or {})do
   if not receipt.used and math.abs(receipt.stamp-(r.receivedAt or r.stamp))<=15 then
    receipt.used=true;match=true
    for _,key in ipairs({'quality','label','quantity','historyRaid'})do if receipt.row[key]==nil then receipt.row[key]=r[key]end end
    break
   end
  end
  if not match and(not r.quality or r.quality>=(r.minimumQuality or 0))then local copy=A.Copy(r);copy.observed=true;rows[#rows+1]=copy end
 end
 table.sort(rows,function(a,b)return (a.stamp or 0)==(b.stamp or 0)and tostring(a.id)<tostring(b.id)or(a.stamp or 0)>(b.stamp or 0)end)
 return rows
end
function A.ObserveLootWindow()
 local db,r=context();if not db then return end
 r.lootWindows=r.lootWindows or {};local guid=UnitGUID and UnitGUID('target');local stamp=time()
 -- Original 3.3.5 has no reliable per-slot source GUID. A stale target must
 -- never merge identical drops from different corpses. These are window
 -- observations; native recipient messages remain the receipt evidence.
 if not lootWindow or lootWindow.raid~=r.id then db.serial=db.serial+1;lootWindow={raid=r.id,id='WINDOW:'..stamp..':'..db.serial}end
 local source=lootWindow.id
 for slot=1,GetNumLootItems()do
  local link=GetLootSlotLink(slot);local item=A.ItemID(link)
  local q=item and A.HistoryItemQuality(item,link)
  if item and(not q or q>=A.LootRecordMinimum())then
   local key=source..'/'..slot..'/'..item
   if not r.lootWindows[key]then
    local count;if GetLootSlotInfo then local _,_,n=GetLootSlotInfo(slot);count=n end
    local e={item=item,label=link,quality=q,minimumQuality=A.LootRecordMinimum(),quantity=count or 1,stamp=stamp,targetGUIDHint=guid,window=source,slot=slot}
    r.lootWindows[key]=e
   end
  end
 end
end
function A.HistoryDropRows()
 local db=store();local rows={}
 for _,r in pairs(db and db.raids or {})do for id,e in pairs(r.lootWindows or {})do
  if not e.quality then e.quality=A.HistoryItemQuality(e.item,e.label)end
  if not e.quality or e.quality>=(e.minimumQuality or 0)then
   local row=A.Copy(e);row.id=r.id..'/DROP/'..id;row.raid=r.name;row.historyRaid=r.id;row.mode='DROP';row.observed=true;rows[#rows+1]=row
  end
 end end;return rows
end
function A.LootHistoryText(row)
 if row.mode=='DROP'then return T('Lootablak-megfigyelés; újranyitás ismétlődhet. Átvétel külön rekord.','Loot-window observation; reopening can repeat it. Receipt is separate.')end
 local price=row.cost~=nil and tostring(row.cost)..' DKP'or T('DKP ismeretlen','DKP unknown')
 local mode=row.mode or T('Kiosztási mód ismeretlen','Distribution mode unknown')
 local status=row.observed and not row.received and T(' · nyertes, átvétel nincs igazolva',' · winner, receipt unconfirmed')or ''
 return mode..(row.roll and ' '..row.roll or '')..' · '..price..status
end
function A.AttendanceRaidRows(filter)
 local rows={};filter=(filter or ''):lower()
 for id,s in pairs(A.HistoryRaids())do
  local count,names=0,{};for k,m in pairs(s.members or s.roster or {})do count=count+1;names[#names+1]=m.name or k end
  local stamp=s.startedAt and date('%Y-%m-%d %H:%M',s.startedAt)or '?';local text=stamp..' · '..(s.templateName or s.name or '?')..' '..(s.size or s.difficulty or '')..' · '..(count>0 and count..T(' karakter',' characters')or T('névsor ismeretlen','roster unknown'))
  if filter==''or(text..' '..table.concat(names,' ')):lower():find(filter,1,true)then rows[#rows+1]={id=id,raidEntry=true,text=text,tip=text..'\n'..table.concat(names,', '),stamp=s.startedAt or 0}end
 end
 table.sort(rows,function(a,b)return a.stamp==b.stamp and a.id<b.id or a.stamp>b.stamp end);return rows
end
local function statisticsIndex()
 local book=A.ActiveBook()or {};local active=A.Active();local observed=book.observedHistory
 if statistics and statistics.book==book and statistics.raids==book.raids and statistics.revision==book.revision and statistics.lootSerial==book.lootSerial and statistics.observed==(observed and observed.revision)and statistics.active==(active and active.revision)and GetTime()-statistics.at<2 then return statistics end
 local out={book=book,raids=book.raids,revision=book.revision,lootSerial=book.lootSerial,observed=observed and observed.revision,active=active and active.revision,at=GetTime(),total=0,characters={}}
 local function person(name)local key=A.Name(name);local r=out.characters[key];if not r then r={character=name,attended=0,loot={},delivered=0};out.characters[key]=r end;return r end
 for _,s in pairs(A.HistoryRaids())do local members=s.members or s.roster or {};if next(members)then out.total=out.total+1;local seen={};for key,m in pairs(members)do local name=m.name or key;local key=A.Name(name);if not seen[key]then seen[key]=true;local r=person(name);r.attended=r.attended+1 end end end end
 for _,loot in ipairs(A.HistoryLootRows())do if loot.character and loot.character~=''then local r=person(loot.character);r.loot[#r.loot+1]=loot;if not loot.observed or loot.received then r.delivered=r.delivered+1 end end end
 for _,r in pairs(out.characters)do r.total=out.total;r.percent=out.total>0 and math.floor(100*r.attended/out.total+.5)or nil end
 statistics=out;return out
end
function A.CharacterHistory(character)
 local index=statisticsIndex();return index.characters[A.Name(character)]or {character=character,attended=0,total=index.total,percent=index.total>0 and 0 or nil,loot={},delivered=0}
end
function A.CharacterHistoryRows(filter)
 filter=(filter or ''):lower()
 local rows={};for _,h in pairs(statisticsIndex().characters)do local name=h.character;if filter==''or name:lower():find(filter,1,true)then
  rows[#rows+1]={characterHistory=name,text=name..' · '..h.attended..' / '..h.total..T(' raid',' raids')..' · '..(h.percent and h.percent..'%'or '?')..' · '..h.delivered..' loot'}
 end end
 table.sort(rows,function(a,b)return a.characterHistory<b.characterHistory end);return rows
end
local begin=A.BeginRaidTemplate
function A.BeginRaidTemplate(...)
 local s,e=begin(...);if s then A.ObserveRaidHistory()end;return s,e
end
local timer=CreateFrame('Frame');local last=0
for _,event in ipairs({'PLAYER_ENTERING_WORLD','ZONE_CHANGED_NEW_AREA','RAID_ROSTER_UPDATE','PARTY_MEMBERS_CHANGED','CHAT_MSG_LOOT','LOOT_OPENED','LOOT_CLOSED'})do timer:RegisterEvent(event)end
timer:SetScript('OnEvent',function(_,event,...)if event=='CHAT_MSG_LOOT'then A.ObserveLootHistory(...)elseif event=='LOOT_OPENED'then A.ObserveLootWindow()elseif event=='LOOT_CLOSED'then lootWindow=nil else A.ObserveRaidHistory()end end)
timer:SetScript('OnUpdate',function()if GetTime()-last<2 then return end;last=GetTime();A.ObserveRaidHistory()end)
