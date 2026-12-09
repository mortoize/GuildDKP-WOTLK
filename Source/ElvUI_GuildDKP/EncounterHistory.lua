local _,A=...
local T=A.Text
-- Original 3.3.5 combat-log arguments and the installed DBM's
-- DBM_Pull / DBM_Kill / DBM_Wipe callbacks. No retail encounter events.
local parts={
 ['Prince Valanar']='Blood Prince Council',['Prince Keleseth']='Blood Prince Council',['Prince Taldaram']='Blood Prince Council',
 Steelbreaker='Assembly of Iron',['Runemaster Molgeim']='Assembly of Iron',['Stormcaller Brundir']='Assembly of Iron',
 ['Baron Rivendare']='The Four Horsemen',['Lady Blaumeux']='The Four Horsemen',['Sir Zeliek']='The Four Horsemen',['Thane Korth\'azz']='The Four Horsemen',
 ['Gormok the Impaler']='Northrend Beasts',Acidmaw='Northrend Beasts',Dreadscale='Northrend Beasts',Icehowl='Northrend Beasts',
 ['Fjola Lightbane']="Twin Val'kyr",['Eydis Darkbane']="Twin Val'kyr",
 ['Leviathan Mk II']='Mimiron',['VX-001']='Mimiron',['Aerial Command Unit']='Mimiron',
 ['Muradin Bronzebeard']='Gunship Battle',['High Overlord Saurfang']='Gunship Battle',
}
function A.HistoryBoss(raid,name)return A.CanonicalBoss(raid,parts[name]or name)end
local active,recent,installed,combatAt={}, {},nil,{}
local function connected(unit)return not UnitIsConnected or UnitIsConnected(unit)end
local function capture(e)
 e.roster=e.roster or {};e.present=e.present or {};e.participants=e.participants or {};e.guidOwners={}
 for key,m in pairs(A.GetRoster())do
  local unit=m.unit;e.roster[key]=e.roster[key]or {name=m.name,firstSeen=time()}
  if unit and connected(unit)and(not UnitIsVisible or UnitIsVisible(unit))then
   e.present[key]=e.present[key]or {name=m.name,firstSeen=time()}
   if UnitAffectingCombat and UnitAffectingCombat(unit)then
    local p=e.participants[key]or {name=m.name,joinedAt=time()};e.participants[key]=p;p.inCombat=true;p.evidence=p.combatLog and 'COMBAT_LOG'or 'COMBAT'
   end
  end
  if UnitGUID and unit then local guid=UnitGUID(unit);if guid then e.guidOwners[guid]=key end
   local pet=unit:gsub('raid(%d+)','raidpet%1');if pet~=unit then local pg=UnitGUID(pet);if pg then e.guidOwners[pg]=key end end
  end
 end
end
local function context()
 local r=A.ObserveRaidHistory();return r and A.ObservedHistory(),r
end
local function lastResult(raid,boss)
 for index=#(raid.attempts or {}),1,-1 do
  local entry=raid.attempts[index]
  if entry.boss==boss then return entry.result,entry.endedAt end
 end
end
function A.StartObservedBoss(boss,source,delay)
 if A.sim then return end
 local db,r=context();if not r then return end
 boss=A.HistoryBoss(r.name,boss);if not boss then return end
 -- Residual boss auras/damage after a confirmed kill cannot open another pull.
 -- An explicit DBM pull may still identify a real new encounter/instance reset.
 if source=='COMBAT_LOG' and lastResult(r,boss)=='KILL' then return end
 if active.entry and active.raid==r and active.entry.boss==boss and not active.entry.result then
  if source=='DBM_Pull'then active.entry.dbm=true end;capture(active.entry);return active.entry
 end
 if active.entry and not active.entry.result then A.EndObservedBoss(active.entry.boss,'INTERRUPTED','NEW_ENCOUNTER')end
 r.attempts=r.attempts or {};db.serial=db.serial+1
 local e={id=r.id..':BOSS:'..db.serial,boss=boss,raid=r.name,historyRaid=r.id,session=r.session,mode=select(2,A.LMInstance()),startedAt=time()-math.max(0,tonumber(delay)or 0),source=source,dbm=source=='DBM_Pull'}
 r.attempts[#r.attempts+1]=e;r.currentAttempt=e.id;active={db=db,raid=r,entry=e};capture(e)
 db.revision=(db.revision or 0)+1;return e
end
function A.EndObservedBoss(boss,result,source)
 if A.sim or(result~='KILL'and result~='WIPE'and result~='INTERRUPTED')then return end
 local e=active.entry;local db,r=active.db,active.raid
 local raid=select(1,A.LMInstance());boss=A.HistoryBoss(r and r.name or raid,boss)
 if not boss then return end
 if e and(e.boss~=boss or e.result)then return end
 if not e then
  db,r=context();if not r or result~='KILL'then return end
  local key=r.id..'/'..boss;local last=recent[key]
  if lastResult(r,boss)=='KILL' then return end
  if last and time()-last.at<30 then return end
  e=A.StartObservedBoss(boss,source);if not e then return end
  e.pullUnknown=true;db,r=active.db,active.raid
 end
 capture(e);e.result=result;e.endedAt=time();e.duration=e.pullUnknown and nil or math.max(0,e.endedAt-e.startedAt);e.endSource=source;e.guidOwners=nil
 r.currentAttempt=nil;recent[r.id..'/'..boss]={at=time(),result=result};active={};combatAt={};db.revision=(db.revision or 0)+1
 return e
end
function A.CurrentObservedBoss()return active.entry end
function A.BossRecordingStatus()
 return DBM and DBM.RegisterCallback and T('Bossnapló: DBM és natív combat log.','Boss history: DBM and native combat log.')or T('Bossnapló: natív combat log. Az összetett vagy baráti bossok teljes kill/wipe felismeréséhez DBM szükséges.','Boss history: native combat log. DBM is required for complete kill/wipe detection of complex or friendly encounters.')
end
local defeated=A.OnLMBossDefeated
function A.OnLMBossDefeated(boss,source)
 -- Recording does not require the writer role or enabled DKP rewards.
 if source~='RL_CONFIRM'then A.EndObservedBoss(boss,'KILL',source)end
 return defeated(boss,source)
end
local function modName(mod)
 return mod and mod.localization and mod.localization.general and mod.localization.general.name
end
function A.InstallHistoryDBM()
 if not DBM or not DBM.RegisterCallback or installed==DBM then return end;installed=DBM
 DBM:RegisterCallback('DBM_Pull',function(_,mod,delay)A.StartObservedBoss(modName(mod),'DBM_Pull',delay)end)
 DBM:RegisterCallback('DBM_Kill',function(_,mod)A.EndObservedBoss(modName(mod),'KILL','DBM_Kill')end)
 DBM:RegisterCallback('DBM_Wipe',function(_,mod)A.EndObservedBoss(modName(mod),'WIPE','DBM_Wipe')end)
end
local function combatLog(_,kind,sg,sn,sf,dg,dn,df)
 if not A.book or A.sim then return end
 local raid,_,zone=A.LMInstance();if zone~='raid'or not raid or GetNumRaidMembers()==0 then return end
 local e=active.entry
 if kind=='UNIT_DIED'then
  local boss=A.BossFromDeath(raid,dn)
  -- Multi-unit and friendly objectives need their actual victory signal.
  if boss then A.EndObservedBoss(boss,'KILL','UNIT_DIED')end;return
 end
 local boss=A.HistoryBoss(raid,sn)or A.HistoryBoss(raid,dn)
 local action=kind and(kind:find('DAMAGE',1,true)or kind:find('MISSED',1,true)or kind=='SPELL_AURA_APPLIED')
 if not e and boss and action then
  local roster=A.GetRoster();if roster[A.Name(sn)]or roster[A.Name(dn)]then e=A.StartObservedBoss(boss,'COMBAT_LOG')end
 end
 if not e then return end
 for _,guid in pairs({sg,dg})do local key=e.guidOwners and e.guidOwners[guid]
  if key then
   local member=e.roster[key];local p=e.participants[key]or {name=member.name,joinedAt=time()};e.participants[key]=p;p.combatLog=true;p.inCombat=true;p.evidence='COMBAT_LOG'
  end
 end
end
function A.ObservedBossTick()
 local e=active.entry;if not e then return end
 local raid,_,kind=A.LMInstance()
 if GetNumRaidMembers()==0 or kind~='raid'or raid~=e.raid or active.db.active~=e.historyRaid then A.EndObservedBoss(e.boss,'INTERRUPTED','LEFT_RAID');return end
 capture(e)
 -- Do not call a local player's death/combat exit a wipe while other raid
 -- members are still fighting. DBM owns complex encounter endings.
 if e.dbm or not UnitAffectingCombat then return end
 local fighting=false
 for _,m in pairs(A.GetRoster())do if m.unit and connected(m.unit)and UnitAffectingCombat(m.unit)then fighting=true;break end end
 if fighting then combatAt.quiet=nil
 else combatAt.quiet=combatAt.quiet or GetTime();if GetTime()-combatAt.quiet>=10 then A.EndObservedBoss(e.boss,'INTERRUPTED','RAID_COMBAT_ENDED')end end
end
function A.BossHistoryRows(filter,raidID,result)
 local db=A.ObservedHistory();local rows={};filter=(filter or ''):lower()
 for id,r in pairs(db and db.raids or {})do if not raidID or raidID==id or raidID==r.session then
  for _,e in ipairs(r.attempts or {})do
   local names={};for _,p in pairs(e.participants or {})do names[#names+1]=p.name end;table.sort(names)
   local outcome=e.result or T('Folyamatban','In progress')
   local text=date('%Y-%m-%d %H:%M',e.startedAt)..' · '..r.name..' '..(e.mode or r.size)..' · '..e.boss..' · '..outcome..' · '..#names..T(' résztvevő',' participants')
   if (not result or result=='ALL'or e.result==result)and(text..' '..table.concat(names,' ')):lower():find(filter,1,true)then
    local present=0;for _ in pairs(e.present or {})do present=present+1 end
    local detail={text,T('Időtartam: ','Duration: ')..(e.duration and e.duration..'s'or '?'),T('Forrás: ','Source: ')..(e.endSource or e.source or 'UNKNOWN'),T('Jelenléti pillanatkép: ','Presence snapshot: ')..present..T(' karakter; a harci részvétel külön adat.',' characters; combat participation is separate.')}
    for _,name in ipairs(names)do local p=e.participants[A.Name(name)];detail[#detail+1]=name..' · '..(p.evidence or 'PRESENT')end
    if e.pullUnknown then detail[#detail+1]=T('A kezdést ez a kliens nem figyelte meg.','This client did not observe the pull.')end
    rows[#rows+1]={id=e.id,bossAttempt=e,text=text,tip=table.concat(detail,'\n'),stamp=e.startedAt}
   end
  end
 end end
 table.sort(rows,function(a,b)return a.stamp==b.stamp and a.id<b.id or a.stamp>b.stamp end);return rows
end
function A.OpenBossParticipants(owner,e)
 local f=A.OpenSelectionSidekick(owner,{readonly=true,values=function()
  local rows={};for key,p in pairs(e.participants or {})do rows[key]={text=p.name,detail=p.evidence or 'PRESENT'}end;return rows
 end,get=function()end,set=function()end})
 if f then f.title:SetText(A.title..' · '..e.boss);f.listTitle:SetText(T('Megfigyelt harci résztvevők','Observed combat participants'));f.summary:SetText(e.result or T('Folyamatban','In progress'))end;return f
end
local watcher=CreateFrame('Frame');local last=0
for _,event in ipairs({'ADDON_LOADED','PLAYER_ENTERING_WORLD','COMBAT_LOG_EVENT_UNFILTERED','CHAT_MSG_MONSTER_YELL'})do watcher:RegisterEvent(event)end
watcher:SetScript('OnEvent',function(_,event,...)
 if event=='ADDON_LOADED'or event=='PLAYER_ENTERING_WORLD'then A.InstallHistoryDBM()
  if event=='PLAYER_ENTERING_WORLD'and not active.entry and A.book then
   local db=A.ObservedHistory()
   for _,r in pairs(db and db.raids or {})do if r.currentAttempt then
    for _,e in ipairs(r.attempts or {})do if e.id==r.currentAttempt and not e.result then e.result='INTERRUPTED';e.endedAt=time();e.endSource='CLIENT_RELOAD';e.guidOwners=nil end end
    r.currentAttempt=nil
   end end
  end
 elseif event=='COMBAT_LOG_EVENT_UNFILTERED'then combatLog(...)
 elseif event=='CHAT_MSG_MONSTER_YELL'then
  local text=tostring((...)):lower()
  if text:find('the alliance falter',1,true)or text:find("don't say i didn't warn ya",1,true)then A.EndObservedBoss('Gunship Battle','KILL','YELL')
  elseif text:find('i am renewed',1,true)then A.EndObservedBoss('Valithria Dreamwalker','KILL','YELL')end
 end
end)
watcher:SetScript('OnUpdate',function()if GetTime()-last>=1 then last=GetTime();A.ObservedBossTick()end end)
A.InstallHistoryDBM()
