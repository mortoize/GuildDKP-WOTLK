local _,A=...
local kinds={raid=true,loot=true,consumables=true,roles=true,dkp=true}
local components={'loot','consumables','roles','dkp'}
local function fields(value,list,strict)
 if type(value)~='table'then return end
 local allowed,out={},{};for key in list:gmatch('%S+')do allowed[key]=true;if value[key]~=nil then out[key]=A.Copy(value[key])end end
 if strict then for key in pairs(value)do if not allowed[key]then return end end end
 return out
end
local function name(value)return type(value)=='string'and #value>0 and #value<=80 and value==A.Trim(value)and not value:find('[%z\1-\31\127|]')end
local function bools(value,list)
 for key in list:gmatch('%S+')do if value[key]~=nil and type(value[key])~='boolean'then return false end end;return true
end
local function map(value,fn)
 if type(value)~='table'then return false end
 for key,v in pairs(value)do if not fn(key,v)then return false end end;return true
end
local commonKeys='enabled onlineOnly splitPosting autoStart autoClose autoSuccess reviewBoss successBoss minHeroicBosses completionEnabled completionModes'
local lootKeys='lootPolicyABI groupDistribution nativeMethod threshold autoCollect autoAward auctionStart seconds initialDelay noWinner earlyClose gearWarnings boeMode matrix mode spec countdown channels'
function A.ConfigProfile(kind,value,strict)
 if not kinds[kind]or type(value)~='table'or not A.ConfigSafeTree(value)then return nil,'INVALID_CONFIG'end
 if value.needsReview then return nil,'PROFILE_REVIEW_REQUIRED'end
 local keys=kind=='raid'and 'name raid size common modes'or kind=='consumables'and 'name enabled modes groups'or kind=='roles'and 'name tankEnabled healerEnabled tank healer'or kind=='dkp'and 'name netCap opening step maximum decayEnabled decayPercent decayThreshold'or 'name '..lootKeys
 local p=fields(value,keys,strict);if not p or not name(p.name)then return nil,'INVALID_CONFIG'end
 if kind=='raid'then
  local def=A.EncounterDefs[p.raid];if not def or p.size~='10'and p.size~='25'then return nil,'INVALID_CONFIG'end
  p.common=fields(p.common,commonKeys,strict)
  if not p.common or not bools(p.common,'enabled onlineOnly splitPosting autoStart autoClose autoSuccess reviewBoss completionEnabled')then return nil,'INVALID_CONFIG'end
  local c=p.common;c.enabled=c.enabled==true;c.completionEnabled=c.completionEnabled==true
  c.completionModes=fields(c.completionModes,'NM HC',true)
  if not c.completionModes or not bools(c.completionModes,'NM HC')or not A.CanonicalBoss(p.raid,c.successBoss)or not A.Number(c.minHeroicBosses,0,def.heroic and #def.bosses or 0)then return nil,'INVALID_CONFIG'end
  if c.completionEnabled and not(c.completionModes.NM or def.heroic and c.completionModes.HC)then return nil,'INVALID_DIFFICULTY'end
  p.modes=fields(p.modes,'NM HC',strict);if not p.modes then return nil,'INVALID_CONFIG'end
  for _,mode in ipairs({'NM','HC'})do
   local r=fields(p.modes[mode],'enabled boss finish timing bossValues',strict)
   if not r or not bools(r,'enabled')or not A.Number(r.boss,0,1000000000)or not A.Number(r.finish,0,1000000000)or r.timing~='BOSS'and r.timing~='END'then return nil,'INVALID_CONFIG'end
   if not map(r.bossValues,function(b,n)return type(b)=='string'and A.CanonicalBoss(p.raid,b)and A.Number(n,0,1000000000)end)then return nil,'INVALID_BOSS'end
   r.enabled=r.enabled==true;p.modes[mode]=r
  end
 elseif kind=='consumables'then
  if not bools(p,'enabled')then return nil,'INVALID_CONFIG'end
  p.modes=fields(p.modes,'NM HC',true);p.groups=fields(p.groups,'POTION FLASK_ELIXIR',true)
  if not p.modes or not bools(p.modes,'NM HC')or not p.groups then return nil,'INVALID_CONFIG'end
  for _,key in ipairs({'POTION','FLASK_ELIXIR'})do
   local g=fields(p.groups[key],'items stages',true);if not g then return nil,'INVALID_CONFIG'end
   if not map(g.items,function(id,on)return type(id)=='number'and on==true end)then return nil,'INVALID_CONSUMABLE'end
   if type(g.stages)~='table'or #g.stages<1 or #g.stages>30 then return nil,'INVALID_STAGES'end
   local stageCount=0
   for i,r in pairs(g.stages)do
    stageCount=stageCount+1
    if not A.Number(i,1,#g.stages)then return nil,'INVALID_STAGES'end
    local stage=fields(r,'count dkp',true);if not stage then return nil,'INVALID_STAGES'end;g.stages[i]=stage
   end;if stageCount~=#g.stages then return nil,'INVALID_STAGES'end;p.groups[key]=g
  end
 elseif kind=='roles'then if not bools(p,'tankEnabled healerEnabled')then return nil,'INVALID_CONFIG'end
 elseif kind=='dkp'then if not bools(p,'decayEnabled')then return nil,'INVALID_CONFIG'end
 elseif kind=='loot'then
  if not strict then
   if p.noWinner==nil then p.noWinner='MANUAL'end;if p.earlyClose==nil then p.earlyClose=false end;if p.gearWarnings==nil then p.gearWarnings=true end
  end
  if not bools(p,'autoCollect autoAward earlyClose gearWarnings')or p.noWinner~='MANUAL'and p.noWinner~='DE'or p.boeMode~='AUCTION'and p.boeMode~='GUILD_BANK'or p.mode~='DKP'and p.mode~='MIXED'and p.mode~='ROLL'or p.spec~='MS'and p.spec~='OS'or p.countdown~='MANUAL'and p.countdown~='AUTO'then return nil,'INVALID_CONFIG'end
  if not map(p.matrix,function(q,r)return A.Number(q,0,5)and fields(r,'NM HC',true)and A.ProfileActions[r.NM]and A.ProfileActions[r.HC]end)then return nil,'INVALID_CONFIG'end
  if p.channels and not map(p.channels,function(ch,v)return({RAID=true,RAID_WARNING=true,GUILD=true})[ch]and type(v)=='boolean'end)then return nil,'INVALID_CONFIG'end
 end
 if kind~='raid'then local checked,e=A.ValidateComponentProfile(kind,p);if not checked then return nil,e end;p=checked end
 return p
end
local function equal(a,b)
 if type(a)~=type(b)then return false end;if type(a)~='table'then return a==b end
 for k,v in pairs(a)do if not equal(v,b[k])then return false end end;for k in pairs(b)do if a[k]==nil then return false end end;return true
end
A.ConfigEqual=equal
function A.ExportConfig(selection,linked)
 if type(selection)~='table'or #selection<1 then return nil,'CONFIG_SELECTION'end
 local bundle={schema=1,profiles={}};local seen={}
 local function add(kind,id)
  if not kinds[kind]then return nil,'INVALID_CONFIG'end
  local unique=kind..'/'..tostring(id);if seen[unique]then return seen[unique]end
  local source=A.Profiles(kind)[id];if not source then return nil,'MISSING_PROFILE'end
  if A.ProfileDirty(kind,id)then return nil,'UNSAVED_PROFILE'end
  if #bundle.profiles>=A.ConfigLimits.profiles then return nil,'CONFIG_SIZE'end
  local p,e=A.ConfigProfile(kind,source);if not p then return nil,e end
  local key='c'..(#bundle.profiles+1);seen[unique]=key
  local record={key=key,kind=kind,profile=p};bundle.profiles[#bundle.profiles+1]=record
  if kind=='raid'then
   record.refs={}
   for _,k in ipairs(components)do
    local ref=source.defaults and source.defaults[k]
    if not ref or ref==''then record.refs[k]=''
    else
     local target=A.Profiles(k)[ref];if not target then return nil,'MISSING_PROFILE'end
     if linked~=false then local targetKey,err=add(k,ref);if not targetKey then return nil,err end;record.refs[k]=targetKey
     else record.refs[k]={name=target.name}end
    end
   end
  end;return key
 end
 for _,r in ipairs(selection)do if type(r)~='table'then return nil,'INVALID_CONFIG'end;local key,e=add(r.kind,r.id);if not key then return nil,e end end
 local code,e=A.ConfigPack(bundle);return code,e,bundle
end
function A.ValidateConfigBundle(value)
 if not A.ConfigSafeTree(value)then return nil,'INVALID_CONFIG'end
 local b=fields(value,'schema profiles',true)
 if not b or b.schema~=1 or type(b.profiles)~='table'or #b.profiles<1 or #b.profiles>A.ConfigLimits.profiles then return nil,'CONFIG_SCHEMA'end
 local byKey={};local count=0
 for i,record in pairs(b.profiles)do
  count=count+1;if not A.Number(i,1,#b.profiles)then return nil,'INVALID_CONFIG'end
  local r=fields(record,'key kind profile refs',true)
  if not r or type(r.key)~='string'or #r.key>60 or not r.key:match('^[%w:_%.%-]+$')or byKey[r.key]or not kinds[r.kind]then return nil,'INVALID_CONFIG'end
  local p,e=A.ConfigProfile(r.kind,r.profile,true);if not p then return nil,e end;r.profile=p
  if r.kind=='raid'then r.refs=fields(r.refs,'loot consumables roles dkp',true);if not r.refs then return nil,'MISSING_PROFILE'end
  elseif r.refs~=nil then return nil,'INVALID_CONFIG'end
  b.profiles[i]=r;byKey[r.key]=r
 end
 if count~=#b.profiles then return nil,'INVALID_CONFIG'end
 for _,r in ipairs(b.profiles)do if r.refs then for _,kind in ipairs(components)do local ref=r.refs[kind]
  if type(ref)=='table'then if not fields(ref,'name',true)or not name(ref.name)then return nil,'INVALID_CONFIG'end
  elseif type(ref)~='string'or ref~=''and(not byKey[ref]or byKey[ref].kind~=kind)then return nil,'MISSING_PROFILE'end
 end end end
 return b
end
local function savedState()
 local prefs,db=A.Prefs(),A.ProfileDatabase();local state={raids=A.Copy(A.RaidTemplates()),components={},serial=db.serial,raidSerial=prefs.raidTemplateSerial}
 for _,kind in ipairs(components)do state.components[kind]=A.Copy(db[kind])end;return state
end
local function install(state,changes)
 local prefs,db=A.Prefs(),A.ProfileDatabase();prefs.namedRaidTemplates=state.raids;prefs.raidTemplateSerial=state.raidSerial;db.serial=state.serial
 for _,kind in ipairs(components)do db[kind]=state.components[kind];if db.selected[kind]and not db[kind][db.selected[kind]]then db.selected[kind]=nil end end
 if prefs.selectedRaidTemplate and not state.raids[prefs.selectedRaidTemplate]then prefs.selectedRaidTemplate=nil end
 for _,r in ipairs(changes)do
  local drafts=r.kind=='raid'and prefs.raidTemplateDrafts or db.drafts[r.kind]
  if drafts then drafts[r.id]=nil end
 end
end
function A.StageConfigImport(code)
 local value,e=A.ConfigUnpack(code);if not value then return nil,e end
 local bundle,err=A.ValidateConfigBundle(value);if not bundle then return nil,err end
 local plan={bundle=bundle,choices={},bindings={},baseline=savedState(),code=code}
 for _,r in ipairs(bundle.profiles)do plan.choices[r.key]={mode='COPY'}end
 A.configImport=plan;return plan
end
function A.SetConfigImportChoice(key,mode,id)
 local plan=A.configImport;if not plan then return nil,'INVALID_CONFIG'end
 local record;for _,r in ipairs(plan.bundle.profiles)do if r.key==key then record=r end end
 if not record or not({COPY=true,REPLACE=true,USE=true})[mode]then return nil,'INVALID_CONFIG'end
 if mode~='COPY'and not A.Profiles(record.kind)[id or '']then return nil,'MISSING_PROFILE'end
 plan.choices[key]={mode=mode,id=id};return true
end
local function clipped(text,n)
 while n>0 and text:byte(n+1)and text:byte(n+1)>=128 and text:byte(n+1)<192 do n=n-1 end
 return text:sub(1,n)
end
local function uniqueName(all,value)
 local used={};for _,p in pairs(all)do used[p.name:lower()]=true end
 local candidate=value;local i=1
 while used[candidate:lower()]do i=i+1;local suffix=' ('..i..')';candidate=clipped(value,80-#suffix)..suffix end;return candidate
end
function A.ConfigImportPreview()
 local plan=A.configImport;if not plan then return nil,'INVALID_CONFIG'end
 if not equal(plan.baseline,savedState())then return nil,'CONFIG_CONFLICT'end
 local checked,e=A.ValidateConfigBundle(plan.bundle);if not checked then return nil,e end
 local state=A.Copy(plan.baseline);local mapping,changes,targets={},{},{}
 for _,r in ipairs(checked.profiles)do
  local choice=plan.choices[r.key];if not choice or not({COPY=true,USE=true,REPLACE=true})[choice.mode]then return nil,'INVALID_CONFIG'end
  local all=r.kind=='raid'and state.raids or state.components[r.kind];local id=choice.id
  if choice.mode~='COPY'then
   if not all[id or '']then return nil,'MISSING_PROFILE'end
   if A.ProfileDirty(r.kind,id)then return nil,'UNSAVED_PROFILE'end
   local target=r.kind..'/'..id;if choice.mode=='REPLACE'and targets[target]then return nil,'CONFIG_CONFLICT'end
   if choice.mode=='REPLACE'then targets[target]=true end
  else
   if r.kind=='raid'then repeat state.raidSerial=(state.raidSerial or 0)+1;id='T'..state.raidSerial until not all[id]
   else repeat state.serial=(state.serial or 0)+1;id=r.kind..':'..state.serial until not all[id]end
  end
  mapping[r.key]=id
  if choice.mode~='USE'then
   local p=A.Copy(r.profile);p.id=id;p.revision=choice.mode=='REPLACE'and(all[id].revision or 0)+1 or 1
   if choice.mode=='COPY'then p.name=uniqueName(all,p.name)
   else for key,other in pairs(all)do if key~=id and other.name:lower()==p.name:lower()then return nil,'DUPLICATE_NAME'end end end
   if r.kind=='raid'then
    p.loot=A.LMDefaults();p.loot.initialDelay=10;p.loot.noWinner='MANUAL';p.loot.earlyClose=false;p.loot.gearWarnings=true
    p.rewardSchema=3;p.profileLinksVersion=1;p.defaults={};p.common.consumables={};A.RaidBonusPolicy(p.common)
   elseif r.kind=='loot'then p.disenchanter=choice.mode=='REPLACE'and all[id].disenchanter or ''end
   changes[#changes+1]={key=r.key,kind=r.kind,id=id,mode=choice.mode,before=all[id]and A.Copy(all[id]),after=p};all[id]=p
  end
 end
 -- Resolve internal references only after every component has its new ID.
 for _,r in ipairs(checked.profiles)do if r.refs and plan.choices[r.key].mode~='USE'then
  local target=state.raids[mapping[r.key]]
  for _,kind in ipairs(components)do local ref=r.refs[kind];local id
   if type(ref)=='table'then id=plan.bindings[r.key]and plan.bindings[r.key][kind];if not state.components[kind][id or '']then return nil,'MISSING_PROFILE'end
   else id=ref~=''and mapping[ref]or ''end
   target.defaults[kind]=id
  end
  local bundle={schema=4,raid=target}
  for _,kind in ipairs(components)do bundle[kind]=state.components[kind][target.defaults[kind]]end
  local valid,e=A.ValidateRaidBundle(bundle);if not valid then return nil,e end
 end end
 return {state=state,changes=changes,mapping=mapping,bundle=checked}
end
function A.ApplyConfigImport()
 local result,e=A.ConfigImportPreview();if not result then return nil,e end
 if #result.changes==0 then A.configImport=nil;return result end
 local before=savedState();local undo={before=before,after=A.Copy(result.state),changes=A.Copy(result.changes)}
 install(result.state,result.changes);A.Prefs().configUndo=undo;A.configImport=nil;A.profileOptionsDirty=true
 if A.NotifyBidderConfiguration then A.NotifyBidderConfiguration(true)end
 return result
end
function A.UndoConfigImport()
 local undo=A.Prefs().configUndo;if not undo then return nil,'INVALID_CONFIG'end
 if not equal(undo.after,savedState())then return nil,'CONFIG_CONFLICT'end
 for _,r in ipairs(undo.changes)do if A.ProfileDirty(r.kind,r.id)then return nil,'UNSAVED_PROFILE'end end
 install(A.Copy(undo.before),undo.changes);A.Prefs().configUndo=nil;A.configImport=nil;A.profileOptionsDirty=true
 if A.NotifyBidderConfiguration then A.NotifyBidderConfiguration(true)end;return true
end
function A.ConfigChanges(before,after)
 local lines={}
 local names={name={'Név','Name'},common={'Raidfeltételek','Raid conditions'},enabled={'Engedélyezve','Enabled'},modes={'Módok','Modes'},NM={'Normal','Normal'},HC={'Heroic','Heroic'},boss={'Alap bossjutalom','Default boss reward'},finish={'Záró DKP','Completion DKP'},bossValues={'Bossösszegek','Boss amounts'},tank={'Tank DKP','Tank DKP'},healer={'Healer DKP','Healer DKP'},tankEnabled={'Tank bónusz','Tank bonus'},healerEnabled={'Healer bónusz','Healer bonus'},matrix={'Loot útvonalak','Loot routing'},groups={'Jutalomcsoportok','Reward groups'},POTION={'Potion','Potion'},FLASK_ELIXIR={'Flask / Elixir','Flask / Elixir'},stages={'Lépcsők','Stages'},count={'Minimum','Minimum'},items={'Figyelt itemek','Selected items'},nativeMethod={'Játék lootmódja','Native loot method'},successBoss={'Sikercél boss','Success target boss'},minHeroicBosses={'Minimum HC boss','Minimum Heroic bosses'},completionEnabled={'Raid záró DKP','Raid completion DKP'},completionModes={'Elfogadott célbossmódok','Allowed target modes'},netCap={'Nettó DKP-plafon','Net DKP cap'},opening={'Minimum nyitólicit','Minimum opening bid'},step={'Minimális emelés','Minimum raise'},maximum={'Aukcióplafon','Auction cap'},autoCollect={'Automatikus begyűjtés','Automatic collection'},autoAward={'Automatikus kiosztás','Automatic distribution'},auctionStart={'Licitindítás','Auction start'},seconds={'Licitidő','Auction duration'},initialDelay={'Kezdőkésleltetés','Preparation delay'}}
 local extra={dkp={'DKP','DKP'},timing={'Bossjutalom könyvelése','Boss reward posting'},onlineOnly={'Csak online résztvevők','Online participants only'},splitPosting={'Módonkénti könyvelés','Posting by mode'},autoStart={'Automatikus indítás','Automatic start'},autoClose={'Automatikus lezárás','Automatic finish'},autoSuccess={'Automatikus sikerfelismerés','Automatic success recognition'},reviewBoss={'Bossjutalom előnézete','Boss reward review'},decayEnabled={'Kézi decay használata','Enable manual decay'},decayPercent={'Decay százalék','Decay percentage'},decayThreshold={'Decay nettó küszöb','Decay net threshold'},threshold={'Lootküszöb','Loot threshold'},noWinner={'Nyertes nélkül','Without a winner'},earlyClose={'Korai licitzárás','Early auction close'},gearWarnings={'Birtokolt item figyelmeztetés','Owned item warning'},boeMode={'BoE kivétel','BoE exception'},mode={'Lootmód','Loot mode'},spec={'MS / OS','MS / OS'},countdown={'LM visszaszámlálás','LM countdown'},channels={'Bejelentési csatornák','Announcement channels'}}
 for key,value in pairs(extra)do names[key]=value end
 local function pathName(path)
  local out={};for part in path:gmatch('[^%.]+')do local n=names[part];local item=A.ConsumableCatalog[tonumber(part)];out[#out+1]=n and A.Text(n[1],n[2])or item and item.name or part end;return table.concat(out,' / ')
 end
 local function text(v)if v==nil then return A.Text('Nincs / örökölt','None / inherited')elseif type(v)=='boolean'then return v and A.Text('Be','On')or A.Text('Ki','Off')end;return tostring(v)end
 local function walk(a,b,path,depth)
  if equal(a,b)or #lines>=200 then return end
  if (type(a)=='table'or type(b)=='table')and depth<8 then
   a=type(a)=='table'and a or {};b=type(b)=='table'and b or {}
   local keys,seen={},{};for k in pairs(a)do keys[#keys+1]=k;seen[k]=true end;for k in pairs(b)do if not seen[k]then keys[#keys+1]=k end end
   table.sort(keys,function(x,y)return tostring(x)<tostring(y)end)
   for _,k in ipairs(keys)do if k~='id'and k~='revision'and k~='origin'then walk(a[k],b[k],path==''and tostring(k)or path..'.'..tostring(k),depth+1)end end
  else lines[#lines+1]=pathName(path)..': '..text(a)..' -> '..text(b)end
 end
 walk(before or {},after or {},'',0);if #lines>=200 then lines[#lines+1]=A.Text('További eltérések is vannak.','There are additional changes.')end;return table.concat(lines,'\n')
end
