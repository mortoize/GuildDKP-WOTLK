local _,A=...
local T=A.Text
local original=A.OperationalOptions
local route='ROLL'
local function policyWord(code)
 local words={AFTER_BOSS={'Boss után','After a boss'},QUEUE={'Folyamatos sor','Continuous queue'},MANUAL={'Kézi döntés','Manual decision'},
  PAUSED={'Szünetel','Paused'},RUNNING={'Fut','Running'},STOPPED={'Leállítva','Stopped'},COMBAT={'Harc után folytatható','Waiting for combat to end'},RECOVERY_REVIEW={'Visszatöltött sor: ellenőrzés után folytatható','Restored queue: review before resuming'},
  WAIT_RECEIPT={'Átvételi igazolásra vár','Waiting for receipt'},WAIT_SETTLEMENT={'Elszámolásra vár','Waiting for settlement'},NO_WINNER={'Nincs nyertes','No winner'},
  RESERVATION={'Foglalás rendezésére vár','Waiting for reservation'},WAIT_ITEM_INFO={'Itemadatokra vár','Waiting for item data'},MANUAL_DECISION={'Kézi döntésre vár','Waiting for manual decision'},
  WAIT_LOOT_BATCH={'Lootellenőrzésre vár','Waiting for loot inspection'},WAIT_CUSTODY={'Loot begyűjtésére vár','Waiting for collection'},WAIT_LOOT={'Lootra vár','Waiting for loot'},CANCELLED={'Licit megszakítva','Auction cancelled'},
  OPEN={'Licit folyamatban','Auction open'},AWARD={'Átadásra vár','Waiting for delivery'},TIE={'Döntő roll','Tie-break roll'},AUCTION_PAUSED={'A licit szünetel','Auction paused'},
  WAIT={'Várakozik','Waiting'},WON={'Van nyertes','Winner selected'},AWARDED={'Átadva','Delivered'},CLOSED={'Lezárva','Closed'},RESERVED={'Foglalt','Reserved'},
  IGNORE={'Figyelmen kívül','Ignore'},HOLD={'LM-nél tárolás','Hold at LM'},DE={'Disenchant','Disenchant'},RESERVE={'Foglalás','Reservation'},GUILD_BANK={'Guild bank','Guild bank'},
  KEEP={'Meglévő megtartása','Keep existing'},master={'Master Loot','Master Loot'},group={'Group Loot','Group Loot'},APPLIED={'Beállítva','Applied'},CHANGED={'Kézzel megváltoztatva','Changed manually'},UNCHANGED={'Meglévő megtartva','Kept existing'},PENDING={'Függőben','Pending'},REQUESTED={'Beállítás visszaigazolására vár','Waiting for native confirmation'},REJECTED={'Elutasítva','Rejected'},NO_AUTHORITY={'Raidvezetői jog szükséges','Raid leader permission required'}}
 local r=words[code];return r and T(r[1],r[2])or code or ''
end
local function caption(hu,en)return function()return T(hu,en)end end
local function run(hu,en,order,fn)
 return {type='execute',name=caption(hu,en),order=order,width='full',func=function()
  local ok,e=fn();if not ok then A.Message(A.ProfileError(e))end
 end}
end
function A.OperationalOptions()
 local all=original();local raid=all.raid.args
 raid.access={type='description',order=.45,width='full',name=function()
  local s=A.Active();local roles=A.Prefs().roles or {};local rl=s and s.roles and s.roles.rl or roles.rl or A.Viewer()
  local lm=s and s.roles and s.roles.lm or roles.lm or A.NativeLootMaster()or A.Viewer()
  return 'RL: '..rl..' / LM: '..lm..'\n'..T('Officer Note írás: ','Officer Note write: ')..(A.OfficerEditable()and T('engedélyezett','allowed')or T('nincs jog','unavailable'))..'\n'..
   (s and T('Addon-raid: elindítva. A DKP-t a kijelölt RL könyveli.','Addon raid: started. The designated RL posts DKP.')or T('Addon-raid: nincs elindítva. Válassz sablont és indíts. Instance-belépéskor a raid/létszám alapértelmezettje automatikusan indul.','Addon raid: not started. Choose a profile and Start. Instance entry automatically starts the raid/size default.'))
 end}
 raid.template.set=function(_,id)local ok,e=A.SelectProfile('raid',id);if not ok then A.Message(A.ProfileError(e))end end
 raid.profileEditor=run('Sablon szerkesztése / mentése','Edit / save profile',18,function()A.OpenRoleSettings('raid','templates');return true end)
 raid.start=run('Raid indítása az összeállítással','Start raid with this composition',20,function()local s,e=A.StartConfiguredRaid();if s then A.OpenCommandCenter('RL')end;return s,e end)
 for i,kind in ipairs({'loot','consumables','roles','dkp'})do local k=kind
  local hu=({loot='Loot',consumables='Consumable',roles='Szerepbónusz',dkp='DKP'})[k];local en=k=='roles'and 'Role bonus'or hu
  raid['profile'..k]={type='select',name=caption(hu..' sablon',en..' profile'),order=8+i,width='full',values=function()
   local out=A.ProfileValues(k,true);out.INHERIT=T('Raid sablonból','From raid profile');return out
  end,get=function()return A.StartProfileSelection().overrides[k]or 'INHERIT'end,set=function(_,v)A.StartProfileSelection().overrides[k]=v~='INHERIT'and v or nil end}
 end
 raid.composition={type='description',order=15,width='full',name=function()
  local x=A.StartProfileSelection();local b,e=A.ResolveRaidProfiles(x.raid,x.overrides)
  return b and A.RaidCompositionSummary(b)or A.ProfileError(e)
 end}
 raid.proposal={type='description',order=16,width='full',name=function()local p=A.profileStartProposal;return p and T('LM indítási javaslat:\n','LM start proposal:\n')..A.RaidCompositionSummary(p.bundle)or ''end}
 raid.accept=run('LM indítási javaslat elfogadása','Accept LM start proposal',17,A.AcceptProfileStartProposal)
 raid.accept.disabled=function()return not A.profileStartProposal end
 raid.setup={type='description',order=21,width='full',name=function()
  local s=A.Active();local p=s and s.nativeLootSetup
  local actual=GetLootMethod and GetLootMethod();local rows={T('Játék lootmódja: ','Current native loot: ')..policyWord(actual)}
  if s and s.lm then rows[#rows+1]=T('Sablon szerint: ','Requested by profile: ')..policyWord(s.lm.nativeMethod)end
  if p then rows[#rows+1]=T('Állapot: ','Status: ')..policyWord(p.state)..(p.error and ' · '..policyWord(p.error)or '')end
  return table.concat(rows,'\n')
 end}
 all.queue={type='group',name=caption('Loot feldolgozási sor','Loot processing queue'),args={
  status={type='description',order=1,width='full',name=function()
   local s=A.Active();local q=s and s.auctionQueue;if not q then return T('Nincs összeállított raid.','No composed raid.')end
   local rows={policyWord(q.mode)..' · '..policyWord(q.paused and 'PAUSED'or q.running and 'RUNNING'or 'STOPPED')..' · '..policyWord(q.reason)}
   for _,d in ipairs(s.drops)do rows[#rows+1]=(d.label or A.Label(d.item))..' · '..policyWord(d.status)..' · '..policyWord(A.ProfileLootAction(s,d))..' · #'..(d.id:match('([^:]+)$')or d.id)end
   return table.concat(rows,'\n')
  end},
  start=run('Sor indítása','Start queue',2,function()return A.ControlLootQueue('START')end),
  pause=run('Sor szüneteltetése','Pause queue',3,function()return A.ControlLootQueue('PAUSE')end),
  resume=run('Sor folytatása','Resume queue',4,function()return A.ControlLootQueue('RESUME')end),
  stop=run('Sor leállítása','Stop queue',5,function()return A.ControlLootQueue('STOP')end),
  selected={type='select',name=caption('Pontos itempéldány','Exact item copy'),order=6,width='full',values=function()
   local s=A.Active();local rows={};for _,d in ipairs(s and s.drops or {})do if d.status~='AWARDED'and d.status~='CLOSED'then rows[d.id]=(d.label or A.Label(d.item))..' · #'..(d.id:match('([^:]+)$')or d.id)end end;return rows
  end,get=function()return A.AdminForm.queueDrop end,set=function(_,v)A.AdminForm.queueDrop=v end},
  route={type='select',name=caption('Kézi útvonal','Manual route'),order=7,width='full',values={ROLL='ROLL',DKP='DKP',HOLD=T('LM-nél tárolás','Hold at LM'),DE='Disenchant',IGNORE=T('Figyelmen kívül','Ignore')},get=function()return route end,set=function(_,v)route=v end},
  reason={type='input',name=caption('Kézi felülbírálás indoka','Reason for manual override'),order=8,width='full',get=function()return A.AdminForm.reason end,set=function(_,v)A.AdminForm.reason=v end},
  apply=run('Kézi útvonal rögzítése','Apply manual route',9,function()local s=A.Active();return A.SetManualLootRoute(s and A.FindDrop(s,A.AdminForm.queueDrop),route,A.AdminForm.reason)end),
  panel=run('Loot Master panel','Loot Master panel',10,function()A.OpenCommandCenter('LM');return true end),
 }}
 local function decayPolicy()
  local s=A.Active();local db=A.ProfileDatabase();return s and s.policy and s.policy.dkp or db.dkp[db.defaultDKP or ''],s and s.id or 'GUILD'
 end
 local function decayDefaults()
  local p,key=decayPolicy();if p and A.AdminForm.decayScope~=key then A.AdminForm.percent=tostring(p.decayPercent);A.AdminForm.threshold=tostring(p.decayThreshold);A.AdminForm.decayScope=key end;return p
 end
 all.finance.args.percent.get=function()decayDefaults();return A.AdminForm.percent or '10'end
 all.finance.args.threshold.get=function()decayDefaults();return A.AdminForm.threshold or '0'end
 all.finance.args.decay.disabled=function()local p=decayDefaults();return p and not p.decayEnabled or false end
 return all
end
local allowed=A.OperationAllowed
function A.OperationAllowed(page,key)
 if page=='queue'then return A.IsHost()end
 if page=='raid'and key=='start'then return A.SelectedProfile('raid')~=nil and A.GetRoster()[A.Name(A.Viewer())]~=nil end
 if page=='raid'and key=='accept'then return A.profileStartProposal and A.Name(A.profileStartProposal.rl)==A.Name(A.Viewer())end
 return allowed(page,key)
end
