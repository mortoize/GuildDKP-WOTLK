local _,A=...
local T=A.Text
local requests={}
function A.ValidateRaidBundle(value)
 if type(value)~='table'or value.schema~=4 or type(value.raid)~='table'then return nil,'INVALID_OPERATION'end
 local b=A.Copy(value);local t=b.raid;local def=A.EncounterDefs[t.raid]
 if not def or t.size~='10'and t.size~='25'or type(t.id)~='string'or #t.id>100 or type(t.name)~='string'or #t.name>80 or type(t.common)~='table'or type(t.modes)~='table'then return nil,'INVALID_OPERATION'end
 if not A.CanonicalBoss(t.raid,t.common.successBoss)or not A.Number(t.common.minHeroicBosses,0,def.heroic and #def.bosses or 0)then return nil,'INVALID_BOSS'end
 local allowed=t.common.completionModes
 if type(allowed)~='table'or t.common.completionEnabled and not(allowed.NM or def.heroic and allowed.HC)then return nil,'INVALID_DIFFICULTY'end
 for _,m in ipairs({'NM','HC'})do local p=t.modes[m]
  if type(p)~='table'or not A.Number(p.boss,0,1000000000)or not A.Number(p.finish,0,1000000000)or type(p.bossValues)~='table'then return nil,'INVALID_AMOUNT'end
  p.boss=tonumber(p.boss);p.finish=tonumber(p.finish);p.enabled=p.enabled==true
  for boss,n in pairs(p.bossValues)do if not A.CanonicalBoss(t.raid,boss)or not A.Number(n,0,1000000000)then return nil,'INVALID_BOSS'end;p.bossValues[boss]=tonumber(n)end
 end
 for _,kind in ipairs({'loot','dkp','consumables','roles'})do
  if b[kind]then local p,e=A.ValidateComponentProfile(kind,b[kind]);if not p then return nil,e end;b[kind]=p end
 end
 if not b.loot or not b.dkp and A.ProfileNeedsFinance(b)then return nil,'MISSING_PROFILE'end
 t.common.minHeroicBosses=tonumber(t.common.minHeroicBosses)
 return b
end
function A.ProfilePeerReady(name,requireLoot)
 if A.sim or A.Name(name)==A.Name(A.Viewer())then return true end
 local key=A.Name(name);local peers=A.ActiveBook().profilePeers or {};local p=peers[key]
 if p and p.schema==4 and(not requireLoot or p.raidLootPolicy==1)and GetTime()-p.at>=0 and GetTime()-p.at<120 and A.GetRoster()[key]then return true end
 local r=requests[key]
 if not r or GetTime()-r.sent>10 then r={sent=GetTime(),nonce=A.Name(A.Viewer())..':'..GetTime()};requests[key]=r
  local member=A.GetRoster()[key]
  A.Transmit('PROFILE_CAPS_QUERY',{schema=4,nonce=r.nonce},'WHISPER',member and member.name or name)
 end
 return nil,GetTime()-r.sent>=5 and 'PROFILE_PEER_REQUIRED'or 'WAIT_PROFILE_PEER'
end
function A.StartProfileSelection()
 local t=A.SelectedProfile('raid');local x=A.startComposition
 if not x or x.raid~=(t and t.id)then x={raid=t and t.id,overrides={}};A.startComposition=x end
 return x
end
function A.RaidCompositionSummary(bundle)
 if not bundle then return ''end
 local t=bundle.raid;local rows={t.name..' · '..t.size,T('Bossjutalmazás: ','Boss rewards: ')..'Normal '..(t.modes.NM.enabled and 'ON'or 'OFF')..' / Heroic '..(t.modes.HC.enabled and 'ON'or 'OFF'),T('Alap bossjutalom: ','Default boss reward: ')..'Normal '..(t.modes.NM.enabled and t.modes.NM.boss or 0)..' / Heroic '..(t.modes.HC.enabled and t.modes.HC.boss or 0),
  T('Záró DKP: ','Completion DKP: ')..(t.common.completionEnabled and 'ON'or 'OFF')..' · Normal '..t.modes.NM.finish..' / Heroic '..t.modes.HC.finish..' · HC min '..t.common.minHeroicBosses,
  T('Célboss: ','Target boss: ')..t.common.successBoss..' · '..(t.common.completionModes.NM and 'Normal 'or '')..(t.common.completionModes.HC and 'Heroic'or '')}
 for _,boss in ipairs(A.EncounterDefs[t.raid].bosses)do
  local n,h=t.modes.NM.bossValues[boss],t.modes.HC.bossValues[boss]
  if n~=nil or h~=nil then rows[#rows+1]=boss..' · Normal '..tostring(n~=nil and n or t.modes.NM.boss)..' / Heroic '..tostring(h~=nil and h or t.modes.HC.boss)end
 end
 local labels={loot='Loot',consumables='Consumable',roles=A.Text('Szerepbónusz','Role bonus'),dkp='DKP'}
 for _,kind in ipairs({'loot','consumables','roles','dkp'})do local p=bundle[kind];rows[#rows+1]=labels[kind]..': '..(p and p.name or A.Text('Nincs','None'))end
 if bundle.dkp then rows[#rows+1]='DKP MIN '..bundle.dkp.opening..' / STEP '..bundle.dkp.step..' / MAX '..bundle.dkp.maximum..' / Net cap '..bundle.dkp.netCap end
 if bundle.roles then local r=bundle.roles;rows[#rows+1]='Tank '..(r.tankEnabled and r.tank or 0)..' / Healer '..(r.healerEnabled and r.healer or 0)end
 if bundle.consumables then
  local c=bundle.consumables;rows[#rows+1]='Consumable: '..(c.enabled and 'ON'or 'OFF')
  for _,key in ipairs({'POTION','FLASK_ELIXIR'})do
   local g=c.groups[key];local parts={};for _,s in ipairs(g.stages)do parts[#parts+1]=s.count..'='..s.dkp end
   rows[#rows+1]=(key=='POTION'and 'Potion'or 'Flask / Elixir')..': '..table.concat(parts,', ')
   local items={};for item in pairs(g.items)do items[#items+1]=A.ConsumableCatalog[item].name end;table.sort(items);rows[#rows+1]=table.concat(items,', ')
  end
 end
 local loot=bundle.loot;local methods={KEEP=A.Text('Meglévő megtartása','Keep existing'),master='Master Loot',group='Group Loot'}
 rows[#rows+1]=T('Játék lootmódja: ','Native loot method: ')..(methods[loot.nativeMethod]or '')
 local qualities={[0]='Poor',[1]='Common',[2]='Uncommon',[3]='Rare',[4]='Epic',[5]='Legendary'}
 for q=0,5 do local r=loot.matrix[q];rows[#rows+1]=qualities[q]..' · Normal '..r.NM..' / Heroic '..r.HC end
 return table.concat(rows,'\n')
end
function A.StartConfiguredRaid()
 local x=A.StartProfileSelection();local bundle,err=A.ResolveRaidProfiles(x.raid,x.overrides);if not bundle then return nil,err end
 local roles=A.Prefs().roles or {};local rl=roles.rl or A.Viewer();local lm=roles.lm or A.NativeLootMaster()or A.Viewer()
 local roster=A.GetRoster();rl=roster[A.Name(rl)]and roster[A.Name(rl)].name or rl;lm=roster[A.Name(lm)]and roster[A.Name(lm)].name or lm
 if A.Name(rl)~=A.Name(A.Viewer())then
  if A.Name(lm)~=A.Name(A.Viewer())or not A.GetRoster()[A.Name(rl)]then return nil,'INVALID_ROLES'end
  local ready,e=A.ProfilePeerReady(rl,A.HasLootPolicy({lm=bundle.loot}));if not ready then return nil,e end
  A.Transmit('PROFILE_START_PROPOSAL',{schema=4,bundle=bundle,rl=rl,lm=lm,at=time()},'WHISPER',rl)
  return nil,'START_PROPOSED'
 end
 return A.BeginRaidTemplate(x.raid,{rl=rl,lm=lm},x.overrides)
end
function A.AcceptProfileStartProposal()
 local p=A.profileStartProposal
 if not p or GetTime()-p.received>120 or A.Name(p.rl)~=A.Name(A.Viewer())then return nil,'INVALID_OPERATION'end
 local s,e=A.BeginRaidTemplate(p.bundle.raid.id,{rl=p.rl,lm=p.lm},nil,p.bundle)
 if s then A.profileStartProposal=nil end;return s,e
end
local handler=A.HandleRoleProtocol
function A.HandleRoleProtocol(kind,d,channel,sender)
 if kind=='LOOT_POLICY_SESSION'and(type(d)~='table'or d.configVersion~=4 or d.lootPolicyABI~=1)then return true end
 if kind=='PROFILE_CAPS_QUERY'or kind=='PROFILE_CAPS'then
  if channel~='WHISPER'or type(d)~='table'or not A.GetRoster()[A.Name(sender)]then return true end
  if kind=='PROFILE_CAPS_QUERY'then
   if type(d.nonce)=='string'and #d.nonce<100 then A.Transmit('PROFILE_CAPS',{schema=4,nonce=d.nonce,version=A.version,raidLootPolicy=1},'WHISPER',sender)end
  else
   local key=A.Name(sender);local r=requests[key]
   if r and d.nonce==r.nonce and d.schema==4 then A.ActiveBook().profilePeers=A.ActiveBook().profilePeers or {};A.ActiveBook().profilePeers[key]={schema=4,version=d.version,raidLootPolicy=d.raidLootPolicy,at=GetTime()}end
  end
  return true
 elseif kind=='PROFILE_START_PROPOSAL'then
  if channel~='WHISPER'or type(d)~='table'or A.Name(d.lm)~=A.Name(sender)or A.Name(d.rl)~=A.Name(A.Viewer())or not A.GetRoster()[A.Name(sender)]or type(d.at)~='number'or math.abs(time()-d.at)>30 then return true end
  local b=A.ValidateRaidBundle(d.bundle);if not b then return true end
  A.profileStartProposal={bundle=b,rl=d.rl,lm=d.lm,received=GetTime()};A.OpenOperations('raid');return true
 elseif(kind=='RAID_SESSION'or kind=='LOOT_POLICY_SESSION')and type(d)=='table'and type(d.configVersion)=='number'and d.configVersion>=4 then
  local checked=A.ValidateRaidBundle(d.policy);if not checked then return true end
  if kind=='LOOT_POLICY_SESSION'and not A.HasLootPolicy({lm=checked.loot})then return true end
 end
 return handler(kind,d,channel,sender)
end
function A.ProfileLootSetupTick(s)
 local state=s.nativeLootSetup;local p=s.lm
 if not state or p.nativeMethod=='KEEP'or not A.LMContextValid(s)then return end
 local method=GetLootMethod();local target=A.NativeLootMaster()
 local matches=method==p.nativeMethod and(method~='master'or A.Name(target)==A.Name(s.roles.lm))and GetLootThreshold and GetLootThreshold()==p.threshold
 if matches then state.state='APPLIED';state.error=nil;return end
 if state.state=='APPLIED'or state.state=='CHANGED'then state.state='CHANGED';return end
 state.state='PENDING'
 if not A.CanConfigureRaidLoot()then state.error='NO_AUTHORITY';return end
 if InCombatLockdown and InCombatLockdown()then state.error='COMBAT';return end
 if (state.attempts or 0)>=3 or state.last and GetTime()-state.last<2 then return end
 state.last=GetTime();state.attempts=(state.attempts or 0)+1
 if not SetLootMethod or not SetLootThreshold then state.error='NO_API';return end
 local ok=A.ApplyNativeRaidLoot(p.nativeMethod,s.roles.lm,p.threshold)
 state.state=ok and 'REQUESTED'or 'REJECTED';state.error=not ok and 'WRITE_REJECTED'or nil
end
local last=0
local restore=A.RestoreModernSession
function A.RestoreModernSession()
 local before=A.Active();restore();local s=A.Active()
 if not before and s and s.policy and s.policy.schema==4 and s.auctionQueue then
  s.auctionQueue.paused=true;s.auctionQueue.reason='RECOVERY_REVIEW'
  for _,d in ipairs(s.drops)do d.queueReadyAt=GetTime()end
 end
end
function A.ProfileTick()
 if not A.book or GetTime()-last<.3 then return end;last=GetTime()
 local s=A.Active();if not s or not s.active or not s.policy or s.policy.schema~=4 then return end
 A.ProfileLootSetupTick(s)
 if A.ProfileLootQueueTick then A.ProfileLootQueueTick(s)end
end
