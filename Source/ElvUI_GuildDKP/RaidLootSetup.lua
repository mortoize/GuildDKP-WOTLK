local _,A=...
local entered,warned,lastHost,hostSeen,setupAt,attempts,nextPoll
local function leader()
 for _,r in pairs(A.GetRoster()) do if r.rank==2 then return r.name end end
end
function A.CanConfigureRaidLoot()
 local r=A.GetRoster()[A.Name(UnitName('player'))]
 return not A.sim and GetNumRaidMembers()>0 and r and r.rank==2
end
function A.RaidLootMasterValues()
 local values={}
 for key,r in pairs(A.GetRoster()) do values[key]=r.name end
 return values
end
function A.ApplyNativeRaidLoot(method,target,threshold)
 if not A.CanConfigureRaidLoot()or A.sim or InCombatLockdown and InCombatLockdown()then return nil,'NO_AUTHORITY'end
 if method~='group'and method~='master'then return nil,'INVALID_MODE'end
 if not SetLootMethod or not SetLootThreshold then return nil,'NO_API'end
 local member=A.GetRoster()[A.Name(target)]
 if method=='master'and not member then return nil,'NO_RECIPIENT'end
 local ok=method=='master'and pcall(SetLootMethod,'master',member.name)or method=='group'and pcall(SetLootMethod,'group')
 if ok then ok=pcall(SetLootThreshold,threshold or 2)end
 return ok,not ok and 'WRITE_REJECTED'or nil
end
function A.ConfigureRaidLoot(target)
 if not A.CanConfigureRaidLoot() then return false,'A játékbeli lootbeállítást csak a raidvezető módosíthatja.' end
 if InCombatLockdown and InCombatLockdown() then return false,'A lootbeállítás harc után módosítható.' end
 local current=A.NativeLootMaster and A.NativeLootMaster() or A.Authority();local s=A.Active()
 local name=target or s and s.roles and s.roles.lm or current or leader()
 local member=A.GetRoster()[A.Name(name)]
 if not member then return false,'A kijelölt Loot Master nincs a raidben.' end
 if s and s.lm and s.policy then return A.ApplyNativeRaidLoot(s.lm.nativeMethod=='KEEP'and GetLootMethod()or s.lm.nativeMethod,member.name,s.lm.threshold)end
 if not SetLootMethod or not SetLootThreshold then return false,'A kliens lootbeállító API-ja nem érhető el.' end
 if not current or A.Name(current)~=A.Name(name) then
  local ok=pcall(SetLootMethod,'master',member.name)
  if not ok then return false,'A kliens elutasította a Loot Master beállítását.' end
 end
 -- Green and above stay under master loot; no need for group-wide BoE passes.
 if not GetLootThreshold or GetLootThreshold()~=2 then
  if not pcall(SetLootThreshold,2) then return false,'A kliens elutasította a lootküszöb beállítását.' end
 end
 return true
end
function A.ChangeRaidLootMaster(target)
 local s=A.Active()
 if s and s.active then return false,'A futó addon-raid lezárása és elszámolása után add át a Loot Mastert.' end
 return A.ConfigureRaidLoot(target)
end
function A.RaidLootSetupStatus()
 local name=A.Authority()
 return 'Játékbeli Loot Master: '..(name or 'nincs')..' · lootküszöb: '..tostring(GetLootThreshold and GetLootThreshold() or '?')..' (cél: 2 / zöld).'
end
function A.PollRaidLootSetup()
 if A.sim or not A.settings or not A.book then return end
 local modern=A.Active()
 local now=GetTime();if nextPoll and now<nextPoll then return end;nextPoll=now+1
 local zone,kind,_,_,_,_,_,instance=GetInstanceInfo()
 local key=kind=='raid' and GetNumRaidMembers()>0 and tostring(instance or zone)
 if key~=entered then entered=key;warned=nil;setupAt=now;attempts=0;lastHost=nil;hostSeen=nil end
 if not key then return end
 local authority=A.Authority()
 if authority~=lastHost then lastHost=authority;hostSeen=now;attempts=0 end
 if modern and modern.active and modern.protocol~=3 and A.CanConfigureRaidLoot() and now-(setupAt or now)>=2 and (attempts or 0)<3 then
  local needs=not authority or GetLootThreshold and GetLootThreshold()~=2
  if needs then
   attempts=(attempts or 0)+1;setupAt=now
   local ok,err=A.ConfigureRaidLoot();if not ok and attempts==1 then A.Message(err) end
  end
 end
 local s=A.Active();local raid,diff=A.LMInstance()
 local started=s and s.active and (raid and A.LMContextValid(s) or not raid and s.name==zone)
 local legacy=A.legacy
 if legacy and legacy.active and (legacy.name==raid or legacy.name==zone) then started=true end
 if started then warned=nil;return end
 if not warned and now-(setupAt or now)>=3 and now-(hostSeen or now)>=3 then
  warned=true
  local message='GuildDKP · '..(raid or zone or 'Raid')..A.Text(': NINCS ELINDÍTOTT RAID! /ec > GuildDKP > RL > Raid és szerepek',': NO ACTIVE RAID! /ec > GuildDKP > RL > Raid and roles')
  if RaidNotice_AddMessage and RaidWarningFrame then RaidNotice_AddMessage(RaidWarningFrame,message,{r=1,g=0.35,b=0.1}) end
  A.Message(message)
 end
end
local frame=CreateFrame('Frame')
frame:SetScript('OnUpdate',function() A.PollRaidLootSetup() end)
