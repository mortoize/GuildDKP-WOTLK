local _,A=...
local T=A.Text
-- Personal defaults are keyed by encounter catalog + raid size, never by
-- translated names, editor selection or current head count.
function A.RaidStartDefaults()
 local p=A.Prefs();p.raidStartDefaults=p.raidStartDefaults or {};return p.raidStartDefaults
end
function A.DefaultRaidProfile(raid,size)
 local id=A.RaidStartDefaults()[tostring(raid)..'/'..tostring(size)]
 local p=id and A.RaidTemplates()[id]
 if p and p.raid==raid and p.size==tostring(size)then return p end
end
function A.SetDefaultRaidProfile(raid,size,id)
 local p=id and A.RaidTemplates()[id]
 if id~=''and(not p or p.raid~=raid or p.size~=tostring(size))then return nil,'WRONG_INSTANCE'end
 A.RaidStartDefaults()[raid..'/'..size]=id~=''and id or nil;return true
end
local function owner()
 local roster=A.GetRoster();local g=A.book.roleGrant
 if g and roster[A.Name(g.by)]and A.VerifiedController(g.by)and roster[A.Name(g.rl)]then return A.Name(g.rl)end
 for key,r in pairs(roster)do if r.rank==2 then return key end end
end
function A.StartAutomaticRaid(id)
 if owner()~=A.Name(A.Viewer())then return nil,'NO_AUTHORITY'end
 local roles=A.Prefs().roles or {};local roster=A.GetRoster()
 local lm=roster[A.Name(roles.lm)]and roles.lm or A.NativeLootMaster()or A.Viewer()
 -- Use the saved default composition. A previous manual override or an
-- unrelated editor draft must never change automatic reward amounts.
 return A.BeginRaidTemplate(id,{rl=A.Viewer(),lm=lm})
end
local function peerAvailable()
 local roles=A.Prefs().roles or {};local roster=A.GetRoster()
 local lm=roster[A.Name(roles.lm)]and roles.lm or A.NativeLootMaster()or A.Viewer()
 return A.ProfilePeerReady(lm)==true
end
local state={}
function A.RaidStartStatus()
 if state.error then return A.ProfileError(state.error)end
 local raid,mode,kind=A.LMInstance();local size=mode and mode:match('^%d+')
 if kind=='raid'and raid and size and not A.DefaultRaidProfile(raid,size)then
  return T('Nincs alapértelmezett sablon ehhez: ','No default profile for: ')..raid..' '..size..T('. Válassz és indíts kézzel, vagy állíts alapértelmezettet.','. Start manually or configure a default.')
 end
 return T('Raid alakulásakor indítópanel; instance-belépéskor a raid/létszám alapértelmezettje indul.','Raid formation opens Start; instance entry starts the default for that raid and size.')
end
function A.OfferInstanceRaid(immediate)
 if A.sim or not A.settings or not A.book then return end
 local now=GetTime();if not immediate and state.tick and now-state.tick<1 then return end;state.tick=now
 if GetNumRaidMembers()==0 then state={tick=now};return end
 local who=owner();if who~=A.Name(A.Viewer())then state.owner=nil;return end
 if state.owner~=who then state={owner=who,tick=now}end
 local raid,mode,kind=A.LMInstance();local size=mode and mode:match('^%d+')
 local entry=kind=='raid'and raid and size and raid..'/'..size or nil
 if not entry then state.entry=nil;state.attempt=nil;state.error=nil;state.retry=nil end
 local s=A.Active()
 if s and s.active and not s.rewardsClosed then state.formed=true;state.entry=entry;state.controlledEntry=tostring(s.name)..'/'..tostring(s.size or tostring(s.difficulty):match('^%d+'));return end
 local history=A.ObservedHistory();local visit=history and history.raids[history.active or '']
 if s and s.rewardsClosed and visit and visit.session==s.id then state.controlledEntry=visit.name..'/'..visit.size end
 if entry and state.controlledEntry==entry then state.entry=entry;return end
 if InCombatLockdown and InCombatLockdown()then return end
 local profile=entry and A.DefaultRaidProfile(raid,size)
 local token=entry and(entry..'/'..(profile and profile.id or 'NONE')..'/'..tostring(profile and profile.revision or 0))
 if state.token~=token then state.token=token;state.attempt=nil;state.error=nil;state.retry=nil end
 local opened=false
 local function offer()
  if opened then return end;opened=true
  local f=A.OpenOperations('raid');if f and f.notice then f.notice:SetText(A.RaidStartStatus())end
 end
 -- Formation is a group transition, not every roster update. Closing the
-- panel is respected until a genuine entry or a new raid group.
 if not state.formed then state.formed=true;offer()end
 if not entry then return end
 if state.entry~=entry then
  state.entry=entry;state.attempt=nil;state.error=nil;state.retry=nil
  local selected=A.SelectedProfile('raid');local candidate=profile
  if not candidate then
   local n=0;for id in pairs(A.MatchingRaidTemplates())do n=n+1;candidate=A.RaidTemplates()[id]end
   if n~=1 then candidate=nil end
  end
  if candidate and(not selected or selected.id~=candidate.id)then A.SelectProfile('raid',candidate.id,true)end
  offer()
 end
 if not profile then return end
 if state.error=='UNSAVED_PROFILE'or state.error=='MISSING_PROFILE'or state.error=='PROFILE_REVIEW_REQUIRED'then
  if A.ResolveRaidProfiles(profile.id)then state.attempt=nil end
 end
 if state.error=='NO_WRITE'and A.OfficerEditable()or state.error=='PROFILE_PEER_REQUIRED'and peerAvailable()then state.attempt=nil end
 if state.attempt==token and state.error~='WAIT_PROFILE_PEER'then return end
 if state.retry and now-state.retry<2 then return end
 state.retry=now;state.attempt=token
 local started,err=A.StartAutomaticRaid(profile.id);state.error=err
 if started then
  started.startSource='INSTANCE_DEFAULT';state.error=nil
  state.controlledEntry=entry
  if A.OpenCommandCenter then A.OpenCommandCenter('RL')end
 elseif err~='WAIT_PROFILE_PEER'then offer();A.Message(A.ProfileError(err))end
end
local events=CreateFrame('Frame')
for _,e in ipairs({'PLAYER_ENTERING_WORLD','RAID_ROSTER_UPDATE','PARTY_MEMBERS_CHANGED','ZONE_CHANGED_NEW_AREA','PLAYER_REGEN_ENABLED'})do events:RegisterEvent(e)end
events:SetScript('OnEvent',function()A.OfferInstanceRaid(true)end)
events:SetScript('OnUpdate',function()A.OfferInstanceRaid()end)
local options=A.RLRoleOptions
function A.RLRoleOptions()
 local root=options();local args=root.args.start.args
 args.offer=nil;args.auto=nil
 args.note={type='description',order=1,width='full',name=function()return A.RaidStartStatus()..'\n'..T('Az automatikus indítás mentett sablont használ. Hiányzó, hibás vagy módosult sablonnál kézi indítás szükséges; a naplózás ettől független.','Automatic start uses a saved profile. Missing, invalid or modified profiles require manual review; recording works independently.')end}
 for i,raid in ipairs(A.Raids)do
  local key=raid;local controls={}
  for j,size in ipairs({'10','25'})do local n=size
   controls[n]={type='select',name=n,order=j,width='full',values=function()
    local v={['']=T('Nincs – kézi indítás','None – start manually')}
    for id,p in pairs(A.RaidTemplates())do if p.raid==key and p.size==n then v[id]=p.name end end;return v
   end,get=function()local p=A.DefaultRaidProfile(key,n);return p and p.id or ''end,set=function(_,id)A.SetDefaultRaidProfile(key,n,id)end}
  end
  args[key]={type='group',inline=true,name=A.EncounterDefs[key].name,order=10+i,args=controls}
 end
 return root
end
local operational=A.OperationalOptions
function A.OperationalOptions()
 local root=operational();root.raid.args.automation={type='description',order=.46,width='full',name=A.RaidStartStatus}
 root.raid.args.default={type='execute',name=function()return T('Kiválasztott sablon legyen a raid/létszám alapértelmezettje','Use selected profile as this raid/size default')end,order=18.5,func=function()
  local p=A.SelectedProfile('raid');if p then A.SetDefaultRaidProfile(p.raid,p.size,p.id)end
 end}
 return root
end
local allowed=A.OperationAllowed
function A.OperationAllowed(page,key)
 if page=='raid'and key=='default'then return true end
 return allowed(page,key)
end
local lmOptions=A.LootMasterRoleOptions
function A.LootMasterRoleOptions()
 local root=lmOptions();root.args.history={type='group',name=function()return T('Raidnapló','Raid history')end,order=3,args={
  note={type='description',width='full',order=1,name=function()return T('A helyi napló az addon-raidtől és DKP-jogoktól független. A küszöb az új megfigyeléseket szűri; a naplóablak szűrői a régi adatot nem törlik. A kliens által nem látott események nem állíthatók elő utólag.','Local recording is independent of addon raid start and DKP rights. The threshold filters new observations; viewer filters never delete old data. Events this client never saw cannot be reconstructed.')end},
  minimum={type='select',width='full',order=2,name=function()return T('Loot rögzítése ettől a minőségtől','Record loot at or above quality')end,values={[0]='Poor',[1]='Common',[2]='Uncommon',[3]='Rare',[4]='Epic',[5]='Legendary',[6]='Artifact',[7]='Heirloom'},get=A.LootRecordMinimum,set=function(_,v)A.Prefs().lootRecordMinimum=v end},
  bossStatus={type='description',width='full',order=2.5,name=A.BossRecordingStatus},
  loot={type='execute',order=3,name=function()return T('Lootnapló megnyitása','Open loot history')end,func=function()A.OpenHistory('LOOT')end},
  bosses={type='execute',order=4,name=function()return T('Bosspróbálkozások megnyitása','Open boss attempts')end,func=function()A.OpenHistory('BOSSES')end},
 }};return root
end
