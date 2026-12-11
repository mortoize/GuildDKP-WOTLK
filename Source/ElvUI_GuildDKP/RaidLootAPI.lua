local _,A=...
local callbacks,sequence={},0
local function guid(roster,name)
 local r=roster[A.Name(name)];return r and(r.guid or r.unit and UnitGUID and UnitGUID(r.unit))
end
function A.GetRaidLootContext()
 if not A.book or not A.settings then return {status='NOT_READY',collectionActive=false}end
 local s=A.Active();local p,source,selection,revision,rl,lm,raid,size
 if s and s.protocol==3 and s.roles and s.active then
  p=s.lm;source=A.sim and 'SIMULATION'or'ACTIVE';selection=s.templateID;revision=p and p.revision
  rl,lm,raid,size=s.roles.rl,s.roles.lm,s.name,s.size
 else
  local t=A.SelectedProfile('raid');local x=A.startComposition
  local id=t and(x and x.raid==t.id and x.overrides and x.overrides.loot or t.defaults and t.defaults.loot)
  p=id and A.Profiles('loot')[id];source='PLANNED';selection=t and t.id;revision=p and p.revision
  if not t or not p then return {source=source,status='MISSING',collectionActive=false}end
  if A.ProfileDirty('raid',t.id)or A.ProfileDirty('loot',p.id)then return {source=source,status='UNSAVED_PROFILE',collectionActive=false}end
  p=A.ValidateComponentProfile('loot',p);if not p then return {source=source,status='INVALID_PROFILE',collectionActive=false}end
  local roles=A.Prefs().roles or {};rl,lm=roles.rl or A.Viewer(),roles.lm or A.Viewer();raid,size=t.raid,t.size
 end
 local method,_,masterIndex=GetLootMethod();local active=source=='ACTIVE'and not s.rewardsClosed and A.LMContextValid(s)and true or false
 local roster=A.GetRoster()
 local out={api=1,source=source,status=A.HasLootPolicy({lm=p})and 'READY'or'SELECT_MODE',guild=tostring(GetRealmName and GetRealmName()or'')..':'..tostring(GetGuildInfo and GetGuildInfo('player')or''),
  raid=raid,size=size,selectionKey=selection,policyRevision=revision or 0,lm=lm,lmGUID=guid(roster,lm),rl=rl,nativeWriterGUID=guid(roster,rl),
  desiredMethod=p and p.nativeMethod,desiredThreshold=p and p.threshold,actualMethod=method,actualThreshold=GetLootThreshold and GetLootThreshold(),
  groupDistribution=p and p.groupDistribution,collectionActive=active,settlementOnly=source=='ACTIVE'and not active or false,
  sessionID=source~='PLANNED'and s.id or nil,rolesEpoch=source~='PLANNED'and s.roles.epoch or nil,
  nativeState=source~='PLANNED'and s.nativeLootSetup and s.nativeLootSetup.state or 'PLANNED'}
 if GetRealmName then out.realm=GetRealmName()end
 return out
end
local api={}
function api.GetCapabilities()return {api=1,context=1,nativeRollOwner=1,manualRollNotice=1}end
function api.GetContext()return A.Copy(A.GetRaidLootContext())end
function api.GetNativeRollHandling(id)
 if not A.book or type(id)~='number'then return {state='MANUAL',reason='NOT_READY'}end
 return A.Copy(A.NativeRollDecision(id))
end
function api.NotifyManualRoll(id,kind)return A.NotifyManualNativeRoll(id,kind)end
function api.RegisterCallback(fn)
 if type(fn)~='function'then return nil end
 sequence=sequence+1;callbacks[sequence]=fn;return sequence
end
function api.UnregisterCallback(token)callbacks[token]=nil end
_G.MortoizeGuildDKPRaidLootAPI=api
local last,stamp=0,nil
local tick=A.ProfileTick
function A.ProfileTick(...)
 tick(...)
 if not next(callbacks)or GetTime()-last<.5 then return end;last=GetTime()
 local c=A.GetRaidLootContext()
 local value=table.concat({c.source or'',c.status or'',c.sessionID or'',tostring(c.rolesEpoch or''),tostring(c.policyRevision or''),c.lm or'',c.actualMethod or'',tostring(c.actualThreshold or''),tostring(c.collectionActive)},'|')
 if value~=stamp then stamp=value;for _,fn in pairs(callbacks)do pcall(fn)end end
end
