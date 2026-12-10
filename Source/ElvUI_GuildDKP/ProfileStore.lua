local _,A=...
-- Saved definitions and editor drafts are separate from immutable raid policies.
A.ProfileKinds={'raid','consumables','roles','dkp','loot'}
A.ProfileActions={IGNORE=true,HOLD=true,ROLL=true,DKP=true,DE=true,MANUAL=true}
local components={'consumables','roles','dkp','loot'}
local function clean(v)return A.Trim(v or ''):gsub('[\r\n|]',' ')end
local function pristine(t)
 if not t.builtin or t.name~=A.EncounterDefs[t.raid].name..' '..t.size or t.common.enabled or next(t.common.consumables or {})then return false end
 for _,p in pairs(t.modes)do local b=p.bonuses or {};if p.enabled or(p.boss or 0)~=0 or(p.finish or 0)~=0 or next(p.bossValues or {})or next(p.consumables or {})or(b.tank or 0)~=0 or(b.healer or 0)~=0 then return false end end
 local defaults=A.LMDefaults();defaults.initialDelay=10;defaults.noWinner='MANUAL';defaults.earlyClose=false;defaults.gearWarnings=true;defaults.disenchanter=''
 for key,value in pairs(t.loot or {})do if type(value)=='table'or value~=defaults[key]then return false end end
 return true
end
local function empty(kind)
 if kind=='consumables'then return {enabled=false,modes={NM=true,HC=true},groups={
  POTION={items={},stages={{count=0,dkp=0}}},FLASK_ELIXIR={items={},stages={{count=0,dkp=0}}}}}end
 if kind=='roles'then return {tankEnabled=false,healerEnabled=false,tank=0,healer=0}end
 if kind=='dkp'then return {netCap=0,opening=10,step=10,maximum=0,decayEnabled=false,decayPercent=10,decayThreshold=0}end
 if kind=='loot'then
  local p=A.Copy(A.LMDefaults());p.nativeMethod='KEEP';p.threshold=2;p.auctionStart='MANUAL';p.autoAward=false;p.initialDelay=10
  p.matrix={};for q=0,5 do local action=q<2 and 'IGNORE'or q<4 and 'DE'or q==4 and 'DKP'or 'MANUAL';p.matrix[q]={NM=action,HC=action}end
  return p
 end
end
function A.EmptyComponentProfile(kind)return A.Copy(empty(kind))end
local function insert(db,kind,value,name,origin)
 db.serial=(db.serial or 0)+1;local id=kind..':'..db.serial
 value=A.Copy(value);value.id=id;value.name=name;value.revision=1;value.origin=origin;db[kind][id]=value
 db.selected[kind]=db.selected[kind]or id;return id
end
local function migrateRaid(db,t)
 if t.profileLinksVersion==1 then return end
 local shared=pristine(t);local origin={raidTemplate=t.id,name=t.name};t.defaults=t.defaults or {}
 local normalAllowed=t.common.enabled==true and t.modes.NM.enabled~=false
 local heroicAllowed=A.EncounterDefs[t.raid].heroic and t.common.enabled==true and t.modes.HC.enabled~=false or false
 t.legacyRewardGates={enabled=t.common.enabled,NM=t.modes.NM.enabled,HC=t.modes.HC.enabled}
 local loot=empty('loot');for k,v in pairs(t.loot or {})do loot[k]=A.Copy(v)end
 -- Older modern raids never auto-awarded. Introducing queue support must not turn it on.
 loot.autoAward=false;loot.auctionStart='MANUAL';loot.flow='DEFER';loot.nativeMethod='KEEP'
 for q=2,5 do
  local action=t.loot and t.loot.qualityRoutes and t.loot.qualityRoutes[q]
  if action=='DISENCHANT'then loot.matrix[q]={NM='DE',HC='DE'}
  elseif q==4 then local mode=loot.mode or 'DKP';loot.matrix[q]={NM=mode=='DKP'and 'DKP'or 'ROLL',HC=mode=='ROLL'and 'ROLL'or 'DKP'}end
 end
 if shared and db.factoryLoot and db.loot[db.factoryLoot]then t.defaults.loot=db.factoryLoot
 else t.defaults.loot=insert(db,'loot',loot,shared and 'Guild · Loot'or t.name..' · Loot',origin);if shared then db.factoryLoot=t.defaults.loot end end
 local dkp=empty('dkp');dkp.netCap=tonumber(A.ActiveBook()and A.ActiveBook().netCap or A.Prefs().netCap)or 0
 for _,key in ipairs({'opening','step','maximum'})do dkp[key]=t.loot and t.loot[key]or dkp[key]end
 if shared and db.factoryDKP and db.dkp[db.factoryDKP]then t.defaults.dkp=db.factoryDKP
 else t.defaults.dkp=insert(db,'dkp',dkp,shared and 'Guild · DKP'or t.name..' · DKP',origin);if shared then db.factoryDKP=t.defaults.dkp end end
 local old={COMMON={consumables=A.Copy(t.common.consumables)}};local hasItems=next(t.common.consumables or {})~=nil;local hasRoles=false
 for _,mode in ipairs({'NM','HC'})do
  local policy=t.modes[mode];policy.bossValues=policy.bossValues or {};policy.boss=policy.boss or 0;policy.finish=policy.finish or 0
  for boss,value in pairs(policy.bossValues)do if not A.CanonicalBoss(t.raid,boss)then
   t.legacyBossOverrides=t.legacyBossOverrides or {};t.legacyBossOverrides[mode]=t.legacyBossOverrides[mode]or {};t.legacyBossOverrides[mode][boss]=value;policy.bossValues[boss]=nil
  end end
  old[mode]={consumables=A.Copy(policy.consumables),bonuses=A.Copy(policy.bonuses)}
  if next(policy.consumables or {})then hasItems=true end
  local b=policy.bonuses or {};if (b.tank or 0)>0 or (b.healer or 0)>0 then hasRoles=true end
 end
 if hasItems then
  local c=empty('consumables');c.legacyRules=old;c.needsReview=true
  for _,row in pairs(old)do for item,rule in pairs(row.consumables or {})do if rule.enabled~=false then
   local cat=A.ConsumableCatalog and A.ConsumableCatalog[item];local group=cat and A.ConsumableUnitType(item)and(cat.category=='POTION'and 'POTION'or 'FLASK_ELIXIR')
   if group then c.groups[group].items[item]=true end
  end end end
  t.defaults.consumables=insert(db,'consumables',c,t.name..' · Consumable',origin)
 else t.defaults.consumables=''end
 if hasRoles then
  local r=empty('roles');r.legacyRules=old;r.needsReview=true
  -- Different mode amounts cannot be silently collapsed into one shared reward.
  local nm,hc=old.NM.bonuses or {},old.HC.bonuses or {}
  if (nm.tank or 0)==(hc.tank or 0)and(nm.healer or 0)==(hc.healer or 0)then
   r.tank=nm.tank or 0;r.healer=nm.healer or 0
   local eligible=normalAllowed and(not A.EncounterDefs[t.raid].heroic or heroicAllowed)
   r.tankEnabled=eligible and r.tank>0 or false;r.healerEnabled=eligible and r.healer>0 or false
   if eligible or not normalAllowed and not heroicAllowed then r.needsReview=nil end
  end
  t.defaults.roles=insert(db,'roles',r,t.name..' · Roles',origin)
 else t.defaults.roles=''end
 t.common.completionEnabled=normalAllowed and(t.modes.NM.finish or 0)>0 or heroicAllowed and(t.modes.HC.finish or 0)>0 or false
 t.common.completionModes={NM=normalAllowed,HC=heroicAllowed}
 if not normalAllowed and not heroicAllowed then t.common.completionModes={NM=true,HC=A.EncounterDefs[t.raid].heroic==true}end
 if not t.common.enabled then t.modes.NM.enabled=false;t.modes.HC.enabled=false end
 t.profileLinksVersion=1;t.revision=t.revision or 1
 local d=A.Prefs().raidTemplateDrafts and A.Prefs().raidTemplateDrafts[t.id]
 if d and d.profileLinksVersion~=1 then
  d.defaults=A.Copy(t.defaults);d.profileLinksVersion=1;d.revision=d.revision or t.revision
  local nm=d.common.enabled==true and d.modes.NM.enabled~=false
  local hc=A.EncounterDefs[d.raid].heroic and d.common.enabled==true and d.modes.HC.enabled~=false or false
  d.legacyRewardGates={enabled=d.common.enabled,NM=d.modes.NM.enabled,HC=d.modes.HC.enabled}
  d.common.completionModes={NM=nm,HC=hc};if not nm and not hc then d.common.completionModes={NM=true,HC=A.EncounterDefs[d.raid].heroic==true}end
  d.common.completionEnabled=nm and(d.modes.NM.finish or 0)>0 or hc and(d.modes.HC.finish or 0)>0 or false
  if not d.common.enabled then d.modes.NM.enabled=false;d.modes.HC.enabled=false end
  for _,m in ipairs({'NM','HC'})do d.modes[m].bossValues=d.modes[m].bossValues or {};d.modes[m].boss=d.modes[m].boss or 0;d.modes[m].finish=d.modes[m].finish or 0
   for boss,value in pairs(d.modes[m].bossValues)do if not A.CanonicalBoss(d.raid,boss)then d.legacyBossOverrides=d.legacyBossOverrides or {};d.legacyBossOverrides[m]=d.legacyBossOverrides[m]or {};d.legacyBossOverrides[m][boss]=value;d.modes[m].bossValues[boss]=nil end end
  end
 end
end
function A.ProfileDatabase()
 local p=A.Prefs();local db=p.policyProfiles
 if not db then db={version=1,serial=0,selected={},drafts={}};for _,kind in ipairs(components)do db[kind]={}end;p.policyProfiles=db end
 for _,t in pairs(A.RaidTemplates())do migrateRaid(db,t)end
 if not db.initialized then
  for _,kind in ipairs(components)do if not next(db[kind])then insert(db,kind,empty(kind),'Guild · '..kind)end end
  db.defaultDKP=db.selected.dkp;db.initialized=true
 end
 return db
end
function A.Profiles(kind)
 local db=A.ProfileDatabase();return kind=='raid'and A.RaidTemplates()or db[kind]
end
function A.SelectedProfile(kind)
 if kind=='raid'then A.ProfileDatabase();return A.SelectedRaidTemplate()end
 local db=A.ProfileDatabase();local all=db[kind];local id=db.selected[kind]
 if not all[id or '']then local ids={};for key in pairs(all)do ids[#ids+1]=key end;table.sort(ids);id=ids[1];db.selected[kind]=id end
 return id and all[id]
end
function A.ProfileEditor(kind,id)
 if kind=='raid'then A.ProfileDatabase();return A.RaidTemplateEditor(id)end
 local db=A.ProfileDatabase();local saved=id and db[kind][id]or A.SelectedProfile(kind)
 if not saved then return end
 db.drafts[kind]=db.drafts[kind]or {};local drafts=db.drafts[kind]
 drafts[saved.id]=drafts[saved.id]or A.Copy(saved);return drafts[saved.id]
end
local function equal(a,b)
 if type(a)~=type(b)then return false end;if type(a)~='table'then return a==b end
 for k,v in pairs(a)do if not equal(v,b[k])then return false end end;for k in pairs(b)do if a[k]==nil then return false end end;return true
end
function A.ProfileDirty(kind,id)
 if kind=='raid'then return A.RaidTemplateDirty(id)end
 local db=A.ProfileDatabase();local saved=id and db[kind][id]or A.SelectedProfile(kind);local d=saved and db.drafts[kind]and db.drafts[kind][saved.id]
 return d and not equal(d,saved)or false
end
function A.SelectProfile(kind,id,preserveDraft)
 local previous=A.SelectedProfile(kind)
 if previous and A.ProfileDirty(kind,previous.id)and not preserveDraft then return nil,'UNSAVED_PROFILE'end
 if not A.Profiles(kind)[id]then return nil,'MISSING_PROFILE'end
 if kind=='raid'then return A.SelectRaidTemplate(id)end
 A.ProfileDatabase().selected[kind]=id;return true
end
function A.ReloadProfile(kind,id)
 if kind=='raid'then return A.ReloadRaidTemplate(id)end
 local db=A.ProfileDatabase();local saved=id and db[kind][id]or A.SelectedProfile(kind);if not saved then return false end
 db.drafts[kind]=db.drafts[kind]or {};db.drafts[kind][saved.id]=A.Copy(saved);return true
end
function A.NewProfile(kind,copyID,preserveDraft)
 local selected=A.SelectedProfile(kind);if selected and A.ProfileDirty(kind,selected.id)and not preserveDraft then return nil,'UNSAVED_PROFILE'end
 if kind=='raid'then
  local db=A.ProfileDatabase();local t=A.NewRaidTemplate(nil,copyID);t.builtin=nil
  if not copyID then
   t.defaults={loot=db.selected.loot,dkp=db.defaultDKP,consumables='',roles=''};t.common.successBoss=A.DefaultTargetBoss(t.raid);t.common.minHeroicBosses=0
   t.common.completionEnabled=false;t.common.completionModes={NM=true,HC=true};t.profileLinksVersion=1;t.revision=1
  else migrateRaid(db,t)end
  return t
 end
 local db=A.ProfileDatabase();local source=copyID and db[kind][copyID];local value=source and A.Copy(source)or empty(kind)
 local name=source and source.name..A.Text(' · másolat',' · copy')or A.Text('Új ','New ')..kind
 local base,n=name,1;local used=true
 while used do used=false;for _,p in pairs(db[kind])do if p.name:lower()==name:lower()then n=n+1;name=base..' ('..n..')';used=true;break end end end
 local id=insert(db,kind,value,name);db.selected[kind]=id;return db[kind][id]
end
local function stages(rows)
 if type(rows)~='table'or #rows<1 or #rows>30 then return nil,'INVALID_STAGES',{field='stages'}end
 local out,seen={},{}
 for i,r in ipairs(rows)do
  if type(r)~='table'then return nil,'INVALID_STAGES',{field='stages',index=i}end
  local n=A.Number(r.count,0,1000000000)
  -- A blank reward means no bonus. The minimum remains mandatory and unique.
  local reward=type(r.dkp)=='string'and A.Trim(r.dkp)==''and 0 or r.dkp
  local d=A.Number(reward,0,1000000000)
  if not n then return nil,'INVALID_STAGES',{field='minimum',index=i}end
  if seen[n]then return nil,'INVALID_STAGES',{field='duplicate',index=i}end
  if not d then return nil,'INVALID_STAGES',{field='dkp',index=i}end
  seen[n]=true;out[#out+1]={count=n,dkp=d}
 end
 table.sort(out,function(a,b)return a.count<b.count end);return out
end
function A.ValidateComponentProfile(kind,value)
 if type(value)~='table'then return nil,'INVALID_OPERATION'end
 local p=A.Copy(value)
 local function number(key,min,max)local n=A.Number(p[key],min or 0,max or 1000000000);if n then p[key]=n;return true end end
 if kind=='consumables'then
  if type(p.groups)~='table'or type(p.modes)~='table'then return nil,'INVALID_CONSUMABLE'end
  p.enabled=p.enabled==true;p.modes.NM=p.modes.NM==true;p.modes.HC=p.modes.HC==true
  for _,key in ipairs({'POTION','FLASK_ELIXIR'})do local g=p.groups[key];if type(g)~='table'or type(g.items)~='table'then return nil,'INVALID_CONSUMABLE'end
   local s,e,issue=stages(g.stages);if not s then issue.group=key;return nil,e,issue end;g.stages=s
   local items={};for item,on in pairs(g.items)do local id=A.Number(item,1,10000000);local row=id and A.ConsumableCatalog[id];if on then
    if not row or not A.ConsumableUnitType(id)or(key=='POTION')~=(row.category=='POTION')then return nil,'INVALID_CONSUMABLE'end;items[id]=true
   end end;g.items=items
  end
  if p.enabled and not(p.modes and(p.modes.NM or p.modes.HC))then return nil,'INVALID_DIFFICULTY'end
 elseif kind=='roles'then if not number('tank')or not number('healer')then return nil,'INVALID_AMOUNT'end;p.tankEnabled=p.tankEnabled==true;p.healerEnabled=p.healerEnabled==true
 elseif kind=='dkp'then
  for _,key in ipairs({'netCap','maximum','decayThreshold'})do if not number(key)then return nil,'INVALID_AMOUNT'end end
  if not number('opening',1)or not number('step',1)or not number('decayPercent',0,100)or p.maximum>0 and p.maximum<p.opening then return nil,'INVALID_AMOUNT'end
 elseif kind=='loot'then
  if not({KEEP=true,group=true,master=true})[p.nativeMethod]or not({MANUAL=true,AFTER_BOSS=true,QUEUE=true})[p.auctionStart]then return nil,'INVALID_MODE'end
  if p.groupDistribution~=nil and p.groupDistribution~='NATIVE_NEED'and p.groupDistribution~='COLLECT_LM'then return nil,'INVALID_MODE'end
  if p.lootPolicyABI==1 then
   if p.nativeMethod~='group'and p.nativeMethod~='master'then return nil,'SELECT_MODE'end
   if p.nativeMethod=='group'and not p.groupDistribution then return nil,'SELECT_MODE'end
   if p.threshold~=2 then return nil,'INVALID_AMOUNT'end
  end
  if p.groupDistribution~=nil and p.lootPolicyABI~=1 then return nil,'SELECT_MODE'end
  if p.lootPolicyABI~=nil and p.lootPolicyABI~=1 then return nil,'INVALID_MODE'end
  if not number('threshold',2,4)or not number('seconds',5,300)or not number('initialDelay',0,120)then return nil,'INVALID_AMOUNT'end
  if type(p.matrix)~='table'then return nil,'INVALID_MODE'end
  for q=0,5 do if type(p.matrix[q])~='table'then return nil,'INVALID_MODE'end;for _,mode in ipairs({'NM','HC'})do if not A.ProfileActions[p.matrix[q][mode]]then return nil,'INVALID_MODE'end end end
  if p.lootPolicyABI==1 then p.matrix[2]={NM='DE',HC='DE'};p.matrix[3]={NM='DE',HC='DE'}end
  p.autoCollect=p.autoCollect==true;p.autoAward=p.autoAward==true
 end
 return p
end
function A.SaveProfile(kind,id)
 local d=A.ProfileEditor(kind,id);if not d then return nil,'MISSING_PROFILE'end
 local name=clean(d.name);if name==''or #name>80 then return nil,'INVALID_NAME'end
 for key,p in pairs(A.Profiles(kind))do if key~=d.id and p.name:lower()==name:lower()then return nil,'DUPLICATE_NAME'end end
 if kind=='raid'then
  local c=d.common;local def=A.EncounterDefs[d.raid]
  if c.completionEnabled and not(c.completionModes and(c.completionModes.NM or def.heroic and c.completionModes.HC))then return nil,'INVALID_DIFFICULTY'end
  local candidate=A.Copy(d)
  for _,mode in ipairs({'NM','HC'})do local p=candidate.modes[mode]
   for _,key in ipairs({'boss','finish'})do local n=A.Number(p[key]or 0,0,1000000000);if not n then return nil,'INVALID_AMOUNT'end;p[key]=n end
   for boss,v in pairs(p.bossValues or {})do if not A.CanonicalBoss(d.raid,boss)then return nil,'INVALID_BOSS'end;if A.Trim(tostring(v))==''then p.bossValues[boss]=nil else local n=A.Number(v,0,1000000000);if not n then return nil,'INVALID_AMOUNT'end;p.bossValues[boss]=n end end
  end
  local n=A.Number(c.minHeroicBosses or 0,0,def.heroic and #def.bosses or 0);if not n or not A.CanonicalBoss(d.raid,c.successBoss)then return nil,'INVALID_BOSS'end
  candidate.common.minHeroicBosses=n;candidate.name=name;candidate.revision=(A.RaidTemplates()[d.id].revision or 0)+1
  candidate.common.enabled=candidate.modes.NM.enabled or candidate.modes.HC.enabled
  A.RaidTemplates()[d.id]=candidate;A.ReloadRaidTemplate(d.id);return candidate
 end
 local p,err,issue=A.ValidateComponentProfile(kind,d);if not p then return nil,err,issue end
 p.name=name;p.revision=(A.Profiles(kind)[d.id].revision or 0)+1;p.needsReview=nil
 A.Profiles(kind)[d.id]=p;A.ReloadProfile(kind,d.id);return p
end
function A.ProfileReferences(kind,id)
 local rows={};if kind=='raid'then return rows end
 for key,t in pairs(A.RaidTemplates())do if t.defaults and t.defaults[kind]==id then rows[#rows+1]={id=key,name=t.name}end end
 table.sort(rows,function(a,b)return a.name<b.name end);return rows
end
function A.DeleteProfile(kind,id)
 local db=A.ProfileDatabase();if not A.Profiles(kind)[id]then return nil,'MISSING_PROFILE'end
 for _,t in pairs(A.RaidTemplates())do
  if kind~='raid'and t.defaults and t.defaults[kind]==id then
   t.defaults[kind]='';t.revision=(t.revision or 0)+1
   local draft=A.Prefs().raidTemplateDrafts and A.Prefs().raidTemplateDrafts[t.id];if draft then draft.revision=t.revision end
  end
 end
 -- A saved editor draft must never restore a dangling deleted reference.
 for _,t in pairs(A.Prefs().raidTemplateDrafts or {})do if t.defaults and t.defaults[kind]==id then t.defaults[kind]=''end end
 if kind=='raid'then return A.DeleteRaidTemplate(id)end
 db[kind][id]=nil;if db.drafts[kind]then db.drafts[kind][id]=nil end
 if db.selected[kind]==id then db.selected[kind]=nil end;if kind=='dkp'and db.defaultDKP==id then db.defaultDKP=nil end
 return true
end
function A.ResolveRaidProfiles(id,overrides)
 local t=A.Profiles('raid')[id];if not t then return nil,'MISSING_PROFILE'end
 if A.ProfileDirty('raid',id)then return nil,'UNSAVED_PROFILE'end
 local bundle={schema=4,raid=A.Copy(t),sources={raid={id=t.id,name=t.name,revision=t.revision}}}
 for _,kind in ipairs(components)do
  local key=overrides and overrides[kind];if key==nil then key=t.defaults and t.defaults[kind]end
  local p=key and key~=''and A.Profiles(kind)[key]
  if not p then if kind=='loot'or key and key~=''then return nil,'MISSING_PROFILE'end
  else
   if A.ProfileDirty(kind,key)then return nil,'UNSAVED_PROFILE'end
   local checked,err=A.ValidateComponentProfile(kind,p);if not checked then return nil,err end
   if checked.enabled and checked.needsReview then return nil,'PROFILE_REVIEW_REQUIRED'end
   checked.legacyRules=nil;checked.origin=nil
   bundle[kind]=checked;bundle.sources[kind]={id=p.id,name=p.name,revision=p.revision,override=overrides and overrides[kind]~=nil or false}
  end
 end
 if not bundle.dkp and A.ProfileNeedsFinance(bundle)then return nil,'MISSING_PROFILE'end
 bundle.raid.legacyRewards=nil;bundle.raid.legacyBossOverrides=nil;bundle.raid.bossArchive=nil;bundle.raid.loot=nil
 bundle.raid.legacyRewardGates=nil
 bundle.raid.common.consumables=nil;bundle.raid.common.bonuses=nil
 for _,p in pairs(bundle.raid.modes)do p.consumables=nil;p.bonuses=nil end
 return bundle
end
