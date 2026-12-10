local _,A=...
local T=A.Text
local function title(hu,en)return function()return T(hu,en)end end
local function refresh()A.profileOptionsDirty=true;A.NotifyBidderConfiguration(true)end
function A.ProfileError(code,issue)
 if code=='INVALID_STAGES'and issue then
  local group=issue.group=='POTION'and 'Potion'or issue.group=='FLASK_ELIXIR'and 'Flask / Elixir'or 'Consumable'
  local location=group..(issue.index and ' · '..issue.index..T('. lépcső: ','. stage: ')or ': ')
  local text=issue.field=='minimum'and T('A minimum kötelező, nemnegatív egész szám.','The minimum must be a non-negative integer.')
   or issue.field=='duplicate'and T('Ez a minimum egy másik lépcsőnél már szerepel.','This minimum is already used by another stage.')
   or issue.field=='dkp'and T('A DKP nemnegatív egész szám; üresen 0.','DKP must be a non-negative integer; blank means 0.')
   or T('1–30 érvényes jutalomlépcső szükséges.','Provide 1–30 valid reward stages.')
  return location..text
 end
 local labels={UNSAVED_PROFILE={'Mentsd el vagy töltsd vissza a módosult sablont.','Save or reload the modified profile.'},
 MISSING_PROFILE={'Hiányzó sablonhivatkozás. Válassz érvényes összeállítást.','Missing profile reference. Select valid components.'},
 WAIT_PROFILE_PEER={'Az LM verzióellenőrzése folyamatban. Próbáld újra az indítást.','Checking the LM version. Retry Start after the reply.'},
 PROFILE_PEER_REQUIRED={'Az RL és LM számára az új sablonokat támogató addon szükséges.','RL and LM need an addon supporting composed profiles.'},
 PROFILE_REVIEW_REQUIRED={'Az áthozott jutalomszabályok ellenőrzése és mentése szükséges.','Review and save the migrated reward rules.'},
 MANUAL_DECISION={'Ehhez a példányhoz kézi útvonalválasztás vagy itemmód-megadás szükséges.','This copy needs a manual route or item-mode classification.'},
 DUPLICATE_NAME={'Ez a sablonnév már létezik.','This profile name already exists.'},
 INVALID_NAME={'Adj meg rövid, nem üres sablonnevet.','Enter a short, non-empty profile name.'},
 INVALID_STAGES={'Egyedi, nemnegatív egész minimumokat és DKP-értékeket adj meg.','Enter unique non-negative integer minima and DKP amounts.'},
 START_PROPOSED={'Az összeállítás az RL jóváhagyására vár.','The proposed composition is waiting for RL approval.'}}
 local r=labels[code];return r and T(r[1],r[2])or A.FinanceError(code)
end
local function report(ok,err,issue)if not ok then A.Message(A.ProfileError(err,issue))end;return ok end
local function run(hu,en,order,fn,confirm)
 return {type='execute',name=title(hu,en),order=order,confirm=confirm,func=function()A.CommitProfileInputs();fn();refresh()end}
end
local function description(hu,en,order,width)return {type='description',name=title(hu,en),order=order,width=width or 'full'}end
local function field(hu,en,order,get,set,width)
 return {type='input',dialogControl='MortoizeGuildDKPProfileInput',name=title(hu,en),order=order,width=width or 'full',
  get=function()local v=get();return v~=nil and tostring(v)or ''end,set=function(_,v)set(v)end,arg={profileInput=set}}
end
local function toggle(hu,en,order,get,set,width)return {type='toggle',name=title(hu,en),order=order,width=width or 'full',get=get,set=function(_,v)set(v);refresh()end}end
local function select(hu,en,order,values,get,set)return {type='select',name=title(hu,en),order=order,width='full',values=values,get=get,set=function(_,v)A.CommitProfileInputs();set(v);refresh()end}end
local function group(hu,en,order,args,inline)return {type='group',name=title(hu,en),order=order,args=args,inline=inline,childGroups=not inline and 'tree'or nil}end
local labels={raid={'Raid sablonok','Raid profiles'},consumables={'Consumable sablonok','Consumable profiles'},roles={'Szerepbónusz','Role bonus'},dkp={'DKP sablonok','DKP profiles'},loot={'Loot sablonok','Loot profiles'}}
function A.ProfileValues(kind,none)
 local out={};if none then out['']=T('Nincs','None')end
 for id,p in pairs(A.Profiles(kind))do out[id]=p.name end;return out
end
local function editor(kind)return function()return A.ProfileEditor(kind)end end
local function library(kind,order,body)
 local function saved()return A.SelectedProfile(kind)end
 local p=editor(kind);local args={
  selected=select('Mentett sablon','Saved profile',1,function()
   local values=A.ProfileValues(kind);for id,name in pairs(values)do if A.ProfileDirty(kind,id)then values[id]=name..T(' · vázlat',' · draft')end end;return values
  end,function()return saved()and saved().id end,function(v)report(A.SelectProfile(kind,v,true))end),
  new=run('Új','New',2,function()report(A.NewProfile(kind,nil,true))end),
  copy=run('Másolás','Duplicate',3,function()local s=saved();if s then report(A.NewProfile(kind,s.id,true))end end),
  delete=run('Törlés','Delete',4,function()local s=saved();if s then report(A.DeleteProfile(kind,s.id))end end,function()
   local s=saved();local lines={T('Sablon törlése: ','Delete profile: ')..(s and s.name or '')}
   for _,r in ipairs(s and A.ProfileReferences(kind,s.id)or {})do lines[#lines+1]=r.name end
   lines[#lines+1]=T('A fenti hivatkozások kiürülnek. Futó raid nem változik.','References listed above will be cleared. Running raids remain unchanged.');return table.concat(lines,'\n')
  end),
 }
 if kind=='raid'then args.restore=run('Hiányzó gyári raid sablonok hozzáadása','Add missing built-in raid profiles',4.5,function()local prefs=A.Prefs();prefs.wotlkTemplatesVersion=nil;A.RaidTemplates();A.ProfileDatabase()end)end
 if saved()then
  args.name=field('Név / átnevezés','Name / rename',5,function()return p().name end,function(v)p().name=v end)
  args.status={type='description',order=6,width='full',name=function()
   local text=A.ProfileDirty(kind)and T('Módosult vázlat. Sablonváltáskor megmarad; indítás előtt mentendő.','Modified draft. Switching preserves it; save before starting.')or T('Mentett sablon.','Saved profile.')
   if kind=='consumables'then local checked,err,issue=A.ValidateComponentProfile(kind,p());if not checked then text=text..'\n'..A.ProfileError(err,issue)end end
   return text
  end}
  args.save=run('Mentés','Save',7,function()report(A.SaveProfile(kind))end)
  args.reload=run('Mentett változat visszatöltése','Reload saved profile',8,function()report(A.ReloadProfile(kind))end)
  -- The native tree renders only the selected node, not its ancestors.
  -- Put settings directly on the library/child pages; repeat the editor
  -- context so selecting a branch never loses the profile selector or Save.
  local content=body(p)
  local function context(page)
   for _,option in pairs(page.args)do option.order=10+(option.order or 0)end
   page.args.selected=args.selected;page.args.status=args.status
   page.args.save=args.save;page.args.reload=args.reload
  end
  for key,option in pairs(content.args)do
   option.order=10+(option.order or 0)
   args[key]=option
   if option.type=='group'and not option.inline then context(option)end
  end
 else
  args.empty=description('Nincs mentett sablon. Az Új gombbal készíthető.','No saved profiles. Use New to create one.',10)
  args.copy.disabled=true;args.delete.disabled=true
 end
 return group(labels[kind][1],labels[kind][2],order,args)
end
-- An unnamed inline group becomes a native SimpleGroup in this ElvUI fork.
-- Its full-width boundary keeps Flow from mixing the next logical row into it.
local function row(order,args)return {type='group',name='',inline=true,width='full',order=order,args=args}end
local function raidBody(p)
 local saved=A.SelectedProfile('raid');local d=A.Prefs().raidTemplateDrafts and A.Prefs().raidTemplateDrafts[saved.id]or saved;local bosses=A.EncounterDefs[d.raid].bosses
 local function common()return p().common end
 local boss={
  raid=select('Raid','Raid',1,function()local out={};for id,d in pairs(A.EncounterDefs)do out[id]=d.name end;return out end,function()return p().raid end,function(v)
   local d=p();d.bossArchive=d.bossArchive or {};d.bossArchive[d.raid]={NM=A.Copy(d.modes.NM.bossValues),HC=A.Copy(d.modes.HC.bossValues)};d.raid=v
   for _,m in ipairs({'NM','HC'})do d.modes[m].bossValues=A.Copy(d.bossArchive[v]and d.bossArchive[v][m]or {})end
   common().successBoss=A.DefaultTargetBoss(v);common().minHeroicBosses=0;if not A.EncounterDefs[v].heroic then d.modes.HC.enabled=false;common().completionModes.HC=false end
  end),
  size=select('Létszám','Raid size',2,{['10']='10',['25']='25'},function()return p().size end,function(v)p().size=v end),
  note=description('Saját bossösszeg: teljes jutalom, nem hozzáadás. Üres = alap; 0 = nulla.','A boss override is the total reward, not an addition. Blank = default; 0 = zero.',3),
  timing=select('Bossjutalmak könyvelése','Post boss rewards',4,{BOSS=T('Boss után','After each boss'),END=T('Raid végén','When raid ends')},function()return p().modes.NM.timing end,function(v)p().modes.NM.timing=v;p().modes.HC.timing=v end),
  review=toggle('Bossjutalom előnézete kifizetés előtt','Review boss reward before payment',4.5,function()return common().reviewBoss==true end,function(v)common().reviewBoss=v end),
 }
 local switches,defaults={},{}
 for i,kind in ipairs({'NM','HC'})do local mode=kind
  switches[mode]=toggle(mode=='NM'and 'Normal jutalmazás'or 'Heroic jutalmazás',mode=='NM'and 'Normal rewards'or 'Heroic rewards',i,function()return p().modes[mode].enabled==true end,function(v)p().modes[mode].enabled=v;common().enabled=p().modes.NM.enabled or p().modes.HC.enabled end,1.5)
  defaults['base'..mode]=field(mode=='NM'and 'Normal alap bossjutalom'or 'Heroic alap bossjutalom',mode=='NM'and 'Normal default boss reward'or 'Heroic default boss reward',i,function()return p().modes[mode].boss end,function(v)p().modes[mode].boss=v end,1.5)
  if mode=='HC'then switches.HC.disabled=function()return not A.EncounterDefs[p().raid].heroic end;defaults.baseHC.disabled=switches.HC.disabled end
 end
 boss.switches=row(5,switches);boss.defaults=row(6,defaults)
 boss.columns=row(10,{boss=description('Boss','Boss',1,1.5),NM=description('Normal · saját összeg','Normal · total override',2,1),HC=description('Heroic · saját összeg','Heroic · total override',3,1)})
 for index,name in ipairs(bosses)do local b=name
  local cells={boss={type='description',name=b,order=1,width=1.5}}
  for j,kind in ipairs({'NM','HC'})do local m=kind
   local f=field('','',j+1,function()return p().modes[m].bossValues[b]end,function(v)p().modes[m].bossValues[b]=v end,1)
   f.desc=function()local policy=p().modes[m];local v=policy.bossValues[b];return T('Tényleges jutalom: ','Effective reward: ')..tostring(A.Trim(v)==''and policy.boss or v)..' DKP'end
   if m=='HC'then f.disabled=function()return not A.EncounterDefs[p().raid].heroic end end
   cells[m]=f
  end
  boss['boss'..index]=row(10+index,cells)
 end
 local completion={
  enabled=toggle('Raid záró DKP engedélyezése','Enable raid completion DKP',1,function()return common().completionEnabled==true end,function(v)common().completionEnabled=v end),
  auto=toggle('Automatikus siker a felismert célbossnál','Recognize success at the target boss',2,function()return common().autoSuccess~=false end,function(v)common().autoSuccess=v end),
  target=select('Sikercél boss (English)','Success target boss (English)',3,function()return A.EncounterChoices(p().raid)end,function()return common().successBoss end,function(v)common().successBoss=v end),
  minimum=field('Minimum HC boss a záró DKP-hoz (0 = nincs)','Minimum Heroic bosses for completion DKP (0 = none)',4,function()return common().minHeroicBosses end,function(v)common().minHeroicBosses=v end),
  note=description('A célboss módja és a HC-minimum csak a záró DKP feltétele. A raid ettől még sikeres lehet.','Target mode and minimum Heroic kills gate only completion DKP. The raid can still be successful.',5),
 }
 for i,kind in ipairs({'NM','HC'})do local m=kind
  local allow=toggle(m=='NM'and 'Normal célboss elfogadott'or 'Heroic célboss elfogadott',m=='NM'and 'Allow Normal target boss'or 'Allow Heroic target boss',1,function()return common().completionModes[m]end,function(v)common().completionModes[m]=v end,1.8)
  local amount=field(m=='NM'and 'Normal záró DKP'or 'Heroic záró DKP',m=='NM'and 'Normal completion DKP'or 'Heroic completion DKP',2,function()return p().modes[m].finish end,function(v)p().modes[m].finish=v end,1.3)
  if m=='HC'then allow.disabled=function()return not A.EncounterDefs[p().raid].heroic end;amount.disabled=allow.disabled end
  completion[m]=row(5+i,{allowed=allow,amount=amount})
 end
 local links={}
 completion.minimum.disabled=function()return not A.EncounterDefs[p().raid].heroic end
 for i,kind in ipairs({'loot','consumables','roles','dkp'})do local k=kind
  links[k]=select(labels[k][1],labels[k][2],i,function()return A.ProfileValues(k,true)end,function()return p().defaults[k]or ''end,function(v)p().defaults[k]=v end)
 end
 local raid,size=boss.raid,boss.size;boss.raid=nil;boss.size=nil
 raid.order=1;size.order=2
 return group('Raid beállításai','Raid settings',10,{
  raid=raid,size=size,
  guide=description('Válaszd ki a raidet és a létszámot. A bossjutalmak, a záró DKP és a kapcsolt sablonok külön faágon szerkeszthetők; minden oldalon ugyanazt a vázlatot mented.','Choose raid and size. Boss rewards, completion DKP and linked profiles have separate tree pages; Save on any page saves the same complete draft.',3),
  boss=group('Bossjutalmak','Boss rewards',4,boss),completion=group('Raid záró DKP','Raid completion DKP',5,completion),links=group('Kapcsolt sablonok','Linked profiles',6,links)})
end
local function stageOptions(p,key)
 local function stages()return p().groups[key].stages end
 local args={};local saved=A.SelectedProfile('consumables');local db=A.ProfileDatabase();local d=db.drafts.consumables and db.drafts.consumables[saved.id]or saved;local rows=d.groups[key].stages
 args.header=description('Minimum / maximum / DKP','Minimum / maximum / DKP',1)
 args.blank=description('Üres DKP = 0 jutalom. A minimum kötelező, nemnegatív egész; minden lépcsőnél eltérő.','Blank DKP = 0 reward. Each minimum is required, non-negative, integral and unique.',1.1)
 for i=1,#rows do local index=i;local order=2+i
  local function maximum()
   local current,next=tonumber(stages()[index].count),stages()[index+1];local upper=next and tonumber(next.count)
   if not current or current<0 or current%1~=0 or next and(not upper or upper<=current)then return T('Ellenőrizd a minimumokat.','Check the minimum values.')end
   return T('Maximum: ','Maximum: ')..(upper and tostring(upper-1)or T('Nincs felső határ','No upper bound'))
  end
  local cells={minimum=field('Minimum','Minimum',1,function()return stages()[index].count end,function(v)stages()[index].count=v;if A.RefreshStageMaximums then A.RefreshStageMaximums()end end,.8),
   maximum={type='description',order=2,width=1,dialogControl='MortoizeGuildDKPStageMaximum',name=maximum,arg={stageText=maximum}},
   dkp=field('DKP','DKP',3,function()return stages()[index].dkp end,function(v)stages()[index].dkp=v end,.8),
   remove=run('Törlés','Remove',4,function()if #stages()>1 then table.remove(stages(),index)end end)}
  cells.remove.width=.6;cells.remove.disabled=function()return #stages()<=1 end
  args['stage'..i]=row(order,cells)
 end
 args.add=run('Új lépcső','Add stage',40,function()local r=stages();if #r<30 then r[#r+1]={count=(tonumber(r[#r].count)or 0)+10,dkp=r[#r].dkp}end end)
 return group('Közös jutalomlépcső','Shared reward stages',20,args,true)
end
local function consumableBody(p)
 local args={enabled=toggle('Jutalmazás sikeres raid esetén','Reward on successful raids',1,function()return p().enabled end,function(v)p().enabled=v end),
  migration={type='description',order=2,width='full',name=function()return p().needsReview and T('Áthozott itemenkénti szabályok archiválva. Állítsd be a két új közös lépcsőt, majd ments.','Previous item rewards were archived. Configure the two shared stage lists and save.')or ''end}}
 local modes={};for i,key in ipairs({'NM','HC'})do local m=key;modes[m]=toggle(m=='NM'and 'Normal siker'or 'Heroic siker',m=='NM'and 'Normal success'or 'Heroic success',i,function()return p().modes[m]end,function(v)p().modes[m]=v end,1.6)end;args.modes=row(3,modes)
 for i,key in ipairs({'POTION','FLASK_ELIXIR'})do local k=key;local g={}
  local order=0
  local buckets={POTION={},FLASK={},BATTLE={},GUARDIAN={}}
  for _,category in ipairs(A.RaidConsumables)do for _,id in ipairs(category.items)do local unit=A.ConsumableUnitType(id);if unit then buckets[unit][#buckets[unit]+1]=id end end end
  for _,unit in ipairs({'POTION','FLASK','BATTLE','GUARDIAN'})do
   if #buckets[unit]>0 and(k=='POTION')==(unit=='POTION')then
    order=order+1;g['header'..unit]={type='header',order=order,name=({POTION='Potion',FLASK='Flask',BATTLE='Battle Elixir',GUARDIAN='Guardian Elixir'})[unit]}
   end
   for _,id in ipairs(buckets[unit])do
   local item=id;local row=A.ConsumableCatalog[item]
   if(k=='POTION')==(row.category=='POTION')then
    order=order+1;g['item'..item]=toggle(row.name,row.name,order,function()return p().groups[k].items[item]==true end,function(v)p().groups[k].items[item]=v or nil end,2)
    g['item'..item].dialogControl='MortoizeGuildDKPConsumableCheck';g['item'..item].arg={item=item}
   end
   end
  end
  g.stages=stageOptions(p,k);g.stages.order=100
  args[k]=group(k=='POTION'and 'Potion'or 'Flask / Elixir',k=='POTION'and 'Potion'or 'Flask / Elixir',5+i,g)
 end
 args.units=description('A sikerfeltételek itt közösek. A Potion és Flask / Elixir faágon válaszd ki a figyelt itemeket és a közös lépcsőiket. 1 flask vagy 1 Battle + Guardian elixirpár = 1 egység; párosítás karakterenként, utána közös bank. A két csoport jutalma összeadódik.','Success conditions are shared here. Select tracked items and their shared stages on the Potion and Flask / Elixir tree pages. 1 flask or 1 Battle + Guardian elixir pair = 1 unit; pair per character, then aggregate the shared bank. The two group rewards add.',5)
 return group('Jutalmazás','Rewards',10,args)
end
local function roleBody(p)return group('Sikerbónusz','Success bonus',10,{
 tank=row(1,{enabled=toggle('Tank bónusz','Tank bonus',1,function()return p().tankEnabled end,function(v)p().tankEnabled=v end,1.8),amount=field('Tank DKP','Tank DKP',2,function()return p().tank end,function(v)p().tank=v end,1.3)}),
 healer=row(2,{enabled=toggle('Healer bónusz','Healer bonus',1,function()return p().healerEnabled end,function(v)p().healerEnabled=v end,1.8),amount=field('Healer DKP','Healer DKP',2,function()return p().healer end,function(v)p().healer=v end,1.3)}),
 note=description('Csak sikeres raidnél, közös bankonként egyszer a magasabb jogosult bónusz.','Successful raids only; each shared bank receives the higher eligible bonus once.',5)})end
local function dkpBody(p)
 local args={};local defs={{'netCap','Nettó DKP-plafon (0 = korlátlan)','Net DKP cap (0 = unlimited)'},{'opening','Minimum nyitólicit','Minimum opening bid'},{'step','Minimális emelés / STEP','Minimum raise / STEP'},{'maximum','Aukcióplafon (0 = nincs)','Auction cap (0 = none)'},{'decayPercent','Kézi decay százalék','Manual decay percentage'},{'decayThreshold','Decay pozitív nettó küszöb','Decay positive net threshold'}}
 for i,d in ipairs(defs)do local key=d[1];args[key]=field(d[2],d[3],i,function()return p()[key]end,function(v)p()[key]=v end)end
 args.decay=toggle('Kézi decay használata','Enable manual decay',7,function()return p().decayEnabled end,function(v)p().decayEnabled=v end)
 args.note=description('A mentés konfiguráció, nem pénzügyi művelet: nem ír note-ot és nem kér indokot. ROLL aukcióra nem vonatkozik DKP minimum vagy STEP.','Saving changes configuration, not money: no note write or reason required. ROLL auctions have no DKP minimum or STEP.',8)
 args.default=run('Ez legyen a raiden kívüli alap DKP-sablon','Use as the default DKP profile outside raids',9,function()A.ProfileDatabase().defaultDKP=A.SelectedProfile('dkp').id;A.ProfileDatabase().useDefaultDKP=true end)
 local bidding={};for _,key in ipairs({'opening','step','maximum'})do bidding[key]=args[key];args[key]=nil end
 bidding.note=description('Kizárólag DKP-licitre érvényes. ROLL esetén nincs minimumlicit, STEP vagy DKP-plafon.','Applies to DKP bidding only. ROLL has no minimum bid, STEP or DKP auction cap.',10)
 local decay={};for _,key in ipairs({'decay','decayPercent','decayThreshold'})do decay[key]=args[key];args[key]=nil end
 decay.note=description('Itt a decay szabályait állítod be. A tényleges kézi végrehajtás és előnézet a külön DKP-panelen történik.','Configure decay rules here. Actual manual execution and preview belong to the separate DKP panel.',10)
 args.bidding=group('DKP-licit','DKP bidding',11,bidding)
 args.decay=group('Decay','Decay',12,decay)
 return group('DKP működési szabályok','DKP behavior policies',10,args)
end
local function lootBody(p)
 local args={method=select('Játék lootmódja','Native loot method',1,{KEEP=T('Meglévő megtartása','Keep existing'),group='Group Loot',master='Master Loot'},function()return p().nativeMethod end,function(v)p().nativeMethod=v;if v=='master'then p().lootPolicyABI=1 end end),
 distribution=select('Loot elosztása','Loot distribution',1.5,{NATIVE_NEED=T('Group Loot - szabad BOP Need','Group Loot - free BOP Need'),COLLECT_LM=T('Group Loot - LM begyűjtés','Group Loot - collect at LM'),MASTER=T('Master Loot - LM begyűjtés','Master Loot - collect at LM')},function()return p().nativeMethod=='master'and p().lootPolicyABI==1 and 'MASTER'or p().groupDistribution end,function(v)
  p().lootPolicyABI=1;p().nativeMethod=v=='MASTER'and 'master'or'group';p().groupDistribution=v~='MASTER'and v or nil;p().threshold=2;p().autoCollect=true
  p().matrix[2]={NM='DE',HC='DE'};p().matrix[3]={NM='DE',HC='DE'};p().boeMode=v=='COLLECT_LM'and'AUCTION'or'GUILD_BANK'
 end),
 threshold=select('Lootküszöb','Loot threshold',2,{[2]='Uncommon',[3]='Rare',[4]='Epic'},function()return p().lootPolicyABI==1 and 2 or p().threshold end,function(v)p().threshold=v end),
 collect=toggle('Loot automatikus begyűjtése az LM-hez','Automatically collect loot for the LM',3,function()return p().autoCollect end,function(v)p().autoCollect=v end),
 award=toggle('Natív kiosztás automatikusan, ha jogosult és lehetséges','Automatically distribute native loot when eligible and possible',4,function()return p().autoAward end,function(v)p().autoAward=v end),
 pass=toggle('Saját Group Loot automatikus Pass (opt-in)','Automatically Pass own Group Loot (opt in)',5,function()return A.Prefs().autoPassToLM==true end,function(v)A.Prefs().autoPassToLM=v end),
 start=select('Licitindítás','Auction start',6,{MANUAL=T('Kézi indítás','Manual'),AFTER_BOSS=T('Boss után automatikus sor','Automatic queue after a boss'),QUEUE=T('Kézzel indított folyamatos sor','Manually started continuous queue')},function()return p().auctionStart end,function(v)p().auctionStart=v end),
 delay=field('Kezdőkésleltetés (mp)','Preparation delay (seconds)',7,function()return p().initialDelay end,function(v)p().initialDelay=v end),
 seconds=field('Licitidő (mp)','Auction duration (seconds)',8,function()return p().seconds end,function(v)p().seconds=v end),
 noWinner=select('Nyertes nélkül','Without a winner',9,{MANUAL=T('Kézi döntés','Manual decision'),DE='Disenchant'},function()return p().noWinner or 'MANUAL'end,function(v)p().noWinner=v end),
 de=select('Disenchanter','Disenchanter',10,function()local values=A.RaidLootMasterValues();values['']=T('Nincs','None');local name=p().disenchanter;if name and name~=''then values[A.Name(name)]=name end;return values end,function()return A.Name(p().disenchanter or '')end,function(v)p().disenchanter=v end),
 deNote=description('Disenchanter nélkül az item az LM-nél marad későbbi kézi döntésre.','Without an available disenchanter the item stays with the LM for a later manual decision.',10.5),
 early=toggle('Korai zárás, ha minden jogosult reagált','Close early when all eligible participants responded',11,function()return p().earlyClose==true end,function(v)p().earlyClose=v end),
 warnings=toggle('Birtokolt item / T10 figyelmeztetés','Owned item / T10 warning',12,function()return p().gearWarnings~=false end,function(v)p().gearWarnings=v end),
 boe=select('BoE kivétel','BoE exception',13,{AUCTION=T('Normál útvonal','Normal routing'),GUILD_BANK=T('Guild bank','Guild bank')},function()return p().boeMode end,function(v)p().boeMode=v end),
 }
 for i,mode in ipairs({'DKP','MIXED','ROLL'})do local m=mode
  args['preset'..m]=run(m=='MIXED'and 'Normal ROLL / Heroic DKP'or 'Minden '..m,m=='MIXED'and 'Normal ROLL / Heroic DKP'or 'All '..m,14+i,function()
   for q,row in pairs(p().matrix)do if p().lootPolicyABI==1 and(q==2 or q==3)then p().matrix[q]={NM='DE',HC='DE'}elseif q==4 or row.NM=='ROLL'or row.NM=='DKP'or row.HC=='ROLL'or row.HC=='DKP'then p().matrix[q]={NM=m=='DKP'and 'DKP'or 'ROLL',HC=m=='ROLL'and 'ROLL'or 'DKP'}end end;p().mode=m
  end)
 end
 local qualities={[0]='Poor',[1]='Common',[2]='Uncommon',[3]='Rare',[4]='Epic',[5]='Legendary'}
 local actions={IGNORE=T('Figyelmen kívül','Ignore'),HOLD=T('LM-nél tárolás','Hold at LM'),ROLL='ROLL',DKP='DKP',DE='Disenchant',MANUAL=T('Kézi döntés','Manual decision')}
 for q=0,5 do local quality=q;local row={}
  local choices=A.Copy(actions)
  if q<2 or q==5 then
   if p().matrix[q].NM=='DE'or p().matrix[q].HC=='DE'then choices.DE=T('Korábbi Disenchant (LM-nél tárolva)','Previous Disenchant (held by LM)')
   else choices.DE=nil end
  end
  local split=q==4 or p().matrix[q].NM~=p().matrix[q].HC
  if split then
   for j,mode in ipairs({'NM','HC'})do local m=mode;row[m]=select(m=='NM'and 'Normal item'or 'Heroic item',m=='NM'and 'Normal item'or 'Heroic item',j,choices,function()return p().matrix[quality][m]end,function(v)p().matrix[quality][m]=v end);row[m].width=1.6 end
   if q~=4 then row.note=description('Korábbi eltérő útvonalak megőrizve. A közösre állítás mindkét módot módosítja.','Previous distinct routes are preserved. Use the common route to change both modes.',3)end
  end
  if q~=4 then row.common=select('Minden itemváltozat','All item variants',4,choices,function()local r=p().matrix[quality];return r.NM==r.HC and r.NM or nil end,function(v)p().matrix[quality]={NM=v,HC=v};refresh()end)end
  args['quality'..q]=group(qualities[q],qualities[q],20+q,row,true)
  if q==2 or q==3 then args['quality'..q].disabled=function()return p().lootPolicyABI==1 end end
  if q==4 then args['quality'..q].disabled=function()return p().nativeMethod=='group'and p().groupDistribution=='NATIVE_NEED'and p().lootPolicyABI==1 end end
 end
 args.info=description('Az új módokban a disenchantolható Uncommon/Rare felszerelés mindig DE. Group LM begyűjtésnél az Epic BOE későbbi ROLL; a BOP az Epic mátrixot követi. Master Lootnál az Epic BOE guild bank. Szabad BOP Need esetén BOP-ra nincs addon aukció. A személyes Loot napló minőségi küszöbe külön állítható. Táskából a trade kézi játékosművelet.','New modes always route disenchantable Uncommon/Rare equipment to DE. Group collection uses later ROLL for Epic BOE and the Epic matrix for BOP. Master Loot sends Epic BOE to the guild bank. Free BOP Need has no addon auction for BOP. The personal Loot log has its own quality minimum. Bag trades require a native player action.',30)
 local pages={}
 local function page(key,hu,en,order,keys)
  local fields={};for _,name in ipairs(keys)do fields[name]=args[name];args[name]=nil end
  pages[key]=group(hu,en,order,fields);return fields
 end
 args.threshold.disabled=function()return p().lootPolicyABI==1 end
 args.method.hidden=function()return p().lootPolicyABI==1 end
 args.boe.disabled=function()return p().lootPolicyABI==1 end
 page('collection','Lootmód és begyűjtés','Loot method and collection',1,{'distribution','method','threshold','collect','award','pass'})
 local routing=page('routing','Itemek útvonalai','Item routing',2,{'boe','presetDKP','presetMIXED','presetROLL','info'})
 for q=0,5 do local key='quality'..q;routing[key]=args[key];args[key]=nil end
 page('bidding','Licit és időzítés','Auctions and timing',3,{'start','delay','seconds','early','warnings'})
 page('disenchant','Disenchant','Disenchant',4,{'noWinner','de','deNote'})
 pages.guide=description('A lootmód, az itemek útvonalai, a licitindítás és a Disenchant külön faágon állítható. A DKP minimumát és emelését az RL alatti DKP-sablon adja. A kapcsolt raid induláskor rögzíti az összeállítást.','Configure loot collection, item routing, auction timing and Disenchant on separate tree pages. DKP minima and raises come from the DKP profile under RL. Starting the linked raid freezes the composition.',1)
 return group('Loot szabályok','Loot policies',10,pages)
end
function A.RLRoleOptions()
 A.RegisterProfileWidgets();A.ProfileDatabase()
 return group('Raid Leader (RL)','Raid Leader (RL)',2,{
  overview=description('A Raid sablon fogja össze a bossjutalmakat, a záró DKP-t és a hozzákapcsolt Consumable-, Szerepbónusz-, DKP- és Loot-sablont. Ezek külön menüpontokon szerkeszthetők. Mentés bármely szerkesztőoldalon a teljes kiválasztott sablont menti; futó raid beállítása nem változik.','The Raid profile combines boss rewards, completion DKP and linked Consumable, Role bonus, DKP and Loot profiles. Edit each in its own menu branch. Save on any editor page saves the entire selected profile; running raid settings stay unchanged.',0),
  workflow=description('A raid indítása, lezárása, kézi jutalmak és kérelmek a külön játékbeli vezérlőpanelen maradnak. Itt tartós sablonokat és automatikus működést állítasz.','Raid start/end, manual rewards and requests remain on the separate in-game control panel. Configure persistent profiles and automation here.',.1),
  templates=library('raid',1,raidBody),consumables=library('consumables',2,consumableBody),roles=library('roles',3,roleBody),policy=library('dkp',4,dkpBody),
  start=group('Raidindítás','Raid start',5,{
   note=description('Személyes, minden raidre közös beállítások; nem részei az exportált sablonoknak. Indításkor a kiválasztott mentett raid és a kapcsolt sablonjai érvényesek.','Personal settings shared across raids; excluded from profile exports. Start uses the selected saved raid and its linked profiles.',1),
   offer=toggle('Sablon felajánlása raidbelépéskor','Offer matching profiles on raid entry',2,function()return A.Prefs().offerRaidStart~=false end,function(v)A.Prefs().offerRaidStart=v end),
   auto=toggle('Automatikus raidindítás a kiválasztott sablonnal','Automatically start the selected raid profile',3,function()return A.Prefs().autoRaidStart==true end,function(v)A.Prefs().autoRaidStart=v end)})})
end
function A.LootMasterRoleOptions()
 A.RegisterProfileWidgets();local reserves=A.AllLMRoleOptions().args.reserves
 reserves.name=title('Foglalások','Reservations');reserves.order=2;reserves.childGroups='tree'
 return group('Loot Manager (LM)','Loot Manager (LM)',3,{
  overview=description('A Loot-sablon kezeli a játék lootmódját, a begyűjtést, a minőségi itemútvonalakat és a licit időzítését. A Foglalások külön faágon maradnak. A Raid sablon Kapcsolt sablonok oldalán rendeld az összeállításhoz.','The Loot profile controls native loot method, collection, item quality routes and auction timing. Reservations have a separate branch. Assign it to the composition on Raid profiles / Linked profiles.',0),
  workflow=description('Az aktív lootlista, a licit vezérlése és a tényleges kiosztás a külön LM-panelen történik. A Licitáló saját figyelései és automatizmusai a Licitáló menüben vannak.','The live loot queue, auction controls and actual distribution belong to the separate LM panel. Personal bidder watches and automation belong to the Bidder menu.',.1),
  auction=library('loot',1,lootBody),reserves=reserves})
end
