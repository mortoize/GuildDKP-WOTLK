local function __m(value) local L=_G["ElvUI_GuildDKP_DocumentationLocale"];return L and L:Source(value)or value end
local _,A=...
local E=ElvUI[1]
local raid,size='ICC','25'
local reserveIndex,selectedBoss,pendingReward,grade,stageIndex=nil,nil,nil,'WOTLK',nil
local function notify() if A.NotifyBidderConfiguration then A.NotifyBidderConfiguration(true) end end
local function active() local s=A.Active();return s and s.active end
local empty={raid='ICC',size='25',loot=A.LMDefaults(),common={},modes={NM={bossValues={}},HC={bossValues={}}}}
local function selected()
 local t=A.RaidTemplateEditor() or empty;raid,size=t.raid,t.size;return t
end
local function draft() return selected().loot end
local function general() return A.LMSettings() end
local function common() return selected().common end
local function mode(m) return selected().modes[m] end
local function bonus() local t=A.SelectedRaidTemplate();if t then A.RaidBonusPolicy(t.common) end;return A.RaidBonusPolicy(common()) end
local function exe(name,order,fn,disabled) return {type='execute',name=name,order=order,width='full',func=fn,disabled=disabled} end
local function text(name,order) return {type='description',name=name,order=order,width='full'} end
local function choose(name,order,values,get,set,disabled)
 return {type='select',name=name,order=order,width='full',values=values,get=get,set=function(_,v) set(v);notify() end,disabled=disabled}
end
local function field(name,order,key,get,min,max)
 return {type='input',name=name,order=order,width='full',get=function() return tostring(get()[key] or 0) end,set=function(_,v)
  local n=A.Number(v,min or 0,max or 1000000);if n then get()[key]=n else A.Message('Érvényes egész számot adj meg.') end
 end}
end
local function toggle(name,order,key,get)
 return {type='toggle',name=name,order=order,width='full',get=function() return get()[key]==true end,set=function(_,v) get()[key]=v;notify() end}
end
function A.RegisterLMSections()
 local g=LibStub and LibStub('AceGUI-3.0',true)
 if not g or not g.GetWidgetVersion or g:GetWidgetVersion('MortoizeGuildDKPSection') then return end
 g:RegisterWidgetType('MortoizeGuildDKPSection',function()
  local w=g:Create('Label');w.type='MortoizeGuildDKPSection';local release=w.OnRelease
  w.frame:EnableMouse(false)
  w.frame:HookScript('OnShow',function()
   local parent=w.parent;local border=parent and parent.content and parent.content:GetParent()
   A.AcquireSectionBorder(w,border)
  end)
  w.frame:HookScript('OnHide',function()A.ReleaseSectionBorder(w)end)
  w.OnRelease=function(self)
   A.ReleaseSectionBorder(self)
   if release then release(self) end
  end
  return w
 end,1)
end
local function frame(title,order,args)
 args.sectionBorder={type='description',name=' ',order=0,width='full',dialogControl='MortoizeGuildDKPSection'}
 return {type='group',name='|cffd7b56d'..title..'|r',order=order,inline=true,width='full',args=args}
end
local raidValues={};for _,r in ipairs(A.Raids) do raidValues[r]=r end
local function bosses()
 local t={};for _,r in ipairs(A.RaidCatalog(A.Prefs().catalog,selected().raid,'ALL') or {}) do if r.boss and r.boss~='' then t[r.boss]=r.boss end end
 return t
end
local function rules() local p=A.Prefs();A.MigrateLMReserves(p);return p.lmReserves end
local function reserve() return rules()[reserveIndex or 0] end
local function noReserve() return not reserve() end
local function reserveKind()
 local r=reserve();if not r then return 'ITEM' end
 return r.kind or (r.item and 'ITEM' or r.upgrade and 'UPGRADE' or r.profile and r.profile~='' and 'PROFILE' or 'CATEGORY')
end
local function setKind(v)
 local r=reserve();if not r then return end
 if r.legacyKey then A.Prefs().reserves[r.legacyKey]=nil;r.legacyKey=nil end
 r.categoryRetired=nil;r.kind=v;r.class='ANY';r.boss='';r.difficulty='ANY';r.lootDifficulty='ALL';r.item=nil;r.profile='';r.upgrade=v=='UPGRADE';r.category=(v=='PROFILE' or v=='UPGRADE') and 'GEAR' or 'ANY';r.enabled=false
end
local function input(name,order,key)
 return {type='input',name=name,order=order,width='full',disabled=noReserve,get=function() return reserve() and tostring(reserve()[key] or '') or '' end,set=function(_,v) if reserve() then reserve()[key]=A.Trim(v) end end}
end
local function itemValues()
 local t={};local r=reserve();local rr=r and r.raid or selected().raid
 for _,row in ipairs(A.ReserveLootRows(r or {raid=rr}) or {}) do t[row.item]=A.Label(row.item) end
 if r and A.ItemID(r.item) then t[A.ItemID(r.item)]=A.Label(A.ItemID(r.item)) end
 return t
end
local function stageRows() return bonus().stages[grade] end
local function selectedStage() return stageRows()[stageIndex or 0] end
local function noStage() return not selectedStage() end
function A.LMOptions()
 A.RegisterLMSections();A.RegisterBidItemWidgets()
 local start={}
 start.flow=frame('Lootkiosztás · csak ennek a raidnek a vázlata',2,{
  award=toggle(__m('Azonnali mód: átadás automatikusan a nyertesnek'),3,'autoAward',draft),
  mode=choose(__m('Kör típusa'),4,{DKP='DKP licit',ROLL='Egyszeri roll'},function() return draft().mode end,function(v) draft().mode=v end),
  spec=choose(__m('MS / OS'),5,{MS='MS',OS='OS'},function() return draft().spec end,function(v) draft().spec=v end),
  min=text(__m('Minimum licit: 10 DKP (fix).'),6),maximum=field(__m('Maximális licit · 0 = nincs raidplafon'),7,'maximum',draft),step=field(__m('Licitlépcső (DKP)'),8,'step',draft,1),
  countdown=choose(__m('Visszaszámlálás indítása'),9,{MANUAL='Az LM indítja kézzel',AUTO='A kör kezdetén automatikusan'},function() return draft().countdown end,function(v) draft().countdown=v end),
  seconds=field(__m('Visszaszámlálás hossza (mp)'),10,'seconds',draft,5,300)})
 start.flow.disabled=active
 local channels={};for i,c in ipairs({'RAID_WARNING','GUILD','RAID'}) do local key=c
  channels[key]={type='toggle',name=({RAID_WARNING='Raid Warning (RW)',GUILD='Guild (G)',RAID='Raid chat (RA)'})[key],order=i,width='full',get=function() return general().channels[key]==true end,set=function(_,v)
   local count=0;for _,on in pairs(general().channels) do if on then count=count+1 end end
   if not v and count<=1 and general().channels[key] then return A.Message('Legalább egy bejelentési csatorna szükséges.') end
   general().channels[key]=v
  end}
 end
 start.channels=frame('Bejelentések · minden kijelölt csatornára',3,channels);start.channels.disabled=active
 start.lootSetup=frame('Játékbeli raidloot · automatikus Master Loot',1.5,{
  status=text(A.RaidLootSetupStatus,1),
  target=choose(__m('Loot Master átadása · alapból a raidvezető'),2,A.RaidLootMasterValues,function() return A.Name(A.Authority()) end,function(v) local ok,err=A.ChangeRaidLootMaster(v);if not ok then A.Message(err) end end,function() return not A.CanConfigureRaidLoot() or active() end),
  apply=exe(__m('Master Loot és zöld lootküszöb beállítása'),3,function() local ok,err=A.ConfigureRaidLoot();if not ok then A.Message(err) end;notify() end,function() return not A.CanConfigureRaidLoot() end),
  info=text(__m('Raidinstance-ben a raidvezető automatikusan Master Lootot és zöld lootküszöböt állít. Meglévő Loot Mastert megtartunk. Átadás addon-raid lezárása után; a DKP-könyvelő mindig az aktuális LM.'),4)})
 local qualities={};for i,q in ipairs({2,3,4,5}) do local key=q
  qualities[tostring(q)]={type='toggle',name=({[2]='Nem gyakori (zöld)',[3]='Ritka (kék)',[4]='Epikus (lila)',[5]='Legendás (narancs)'})[key],order=i*2,width='full',get=function() return general().qualities[key]==true end,set=function(_,v) general().qualities[key]=v end}
  qualities['route'..q]=choose(({[2]='Zöld',[3]='Kék',[4]='Epic',[5]='Legendary'})[key]..__m(' tárgyak útvonala'),i*2+0.1,{AUCTION='Azonnali licit / roll',DISENCHANT='Disenchant -> DE-játékos, hiányában LM-táska'},function() return general().qualityRoutes[key] end,function(v) general().qualityRoutes[key]=v end)
 end
 qualities.de=choose(__m('DE-játékos'),10,function() local t=A.RaidLootMasterValues();t.NONE='Nincs -> LM táskája';local n=A.Name(general().disenchanter);if n~='' and not t[n] then t[n]=general().disenchanter..' (nincs a raidben -> LM)' end;return t end,function() local n=A.Name(general().disenchanter);return n~='' and n or 'NONE' end,function(v) general().disenchanter=v=='NONE' and '' or (A.GetRoster()[v] and A.GetRoster()[v].name or '') end)
 qualities.info=text(__m('Zöld/kék alapból DE, epic/legendary alapból licit/roll. Nyertes nélküli lezárt kör is DE-re kerül. Hiányzó/nem jogosult DE vagy nem felszerelés / legendary tárgy -> LM-táska. Szétszedést a DE végzi kézzel. Nincs DKP-költség a DE/gyűjtés miatt.'),11)
 start.qualities=frame('Milyen tárgyakat dolgozzon fel?' ,4,qualities);start.qualities.disabled=active
 start.policy=frame('DKP-sablon áttekintése',5,{summary=text(function()
  local s=A.Active();local p=s and s.active and s.rewardPolicy or common();local n=s and s.active and s.rewardPolicies[(s.size or size)..' NM'] or mode('NM');local h=s and s.active and s.rewardPolicies[(s.size or size)..' HC'] or mode('HC')
  return 'Normál boss: '..(n.boss or 0)..' DKP · '..(n.timing=='END' and 'raid végén' or 'bossonként')..'\nHeroic boss: '..(h.boss or 0)..' DKP · '..(h.timing=='END' and 'raid végén' or 'bossonként')..'\nRaidzárás: '..(p.finish or 0)..' DKP\nTank / heal bónusz: '..(A.RaidBonusPolicy(p).tank or 0)..' / '..(A.RaidBonusPolicy(p).healer or 0)..' DKP. A sablon a Raid sablonok lapon szerkeszthető.'
 end,1)})
 local templateSelector=choose(__m('Raid sablon'),1,A.RaidTemplateValues,function() local t=A.SelectedRaidTemplate();return t and t.id end,function(v) A.SelectRaidTemplate(v);selectedBoss=nil end,active)
 local function noTemplate() return not A.SelectedRaidTemplate() end
 start.selection=frame('Indítás mentett sablonból',1,{template=templateSelector,info=text(function() local t=A.SelectedRaidTemplate();local s=A.Active();return s and s.active and ('Aktív raid: '..(s.templateName or s.name)..' · a mentett pillanatkép érvényes.') or t and ((A.RaidTemplateDirty(t.id) and 'Nem mentett módosítások! ' or '')..'Kiválasztva: '..t.name..' · '..t.raid..' '..t.size..' fő. A részleteket a Raid sablonok oldalon szerkesztheted.') or 'Hozz létre sablont a Raid sablonok oldalon.' end,2)})
 local templateFlow=start.flow;start.flow=nil
 start.channels.name='|cffd7b56dRaid általános · bejelentések|r'
 start.qualities.name='|cffd7b56dRaid általános · feldolgozott tárgyak|r'
 start.actions=frame('Raid indítása / lezárása',6,{
  start=exe(__m('Raid indítása a kiválasztott sablonból'),1,function()
   local t=A.SelectedRaidTemplate();if t and A.StartRaidTemplate(t.id) then A.OpenRL() end;notify()
  end,function() return active() or noTemplate() end),
  close=exe(__m('Raid lezárása és elszámolás'),2,A.EndRaid,function() return not active() end)})
 local rewards={selection=frame('Mentett sablonok',1,{
  template=choose(__m('Sablonlista'),1,A.RaidTemplateValues,function() local t=A.SelectedRaidTemplate();return t and t.id end,function(v) A.SelectRaidTemplate(v);selectedBoss=nil end),
  new=exe(__m('Új sablon'),2,function() A.NewRaidTemplate();notify() end),
  copy=exe(__m('Mentett sablon másolása'),3,function() local t=A.SelectedRaidTemplate();if t then A.NewRaidTemplate(nil,t.id);notify() end end,noTemplate),
  remove=exe(__m('Kiválasztott sablon törlése'),4,function() local t=A.SelectedRaidTemplate();if t then A.DeleteRaidTemplate(t.id);notify() end end,noTemplate)})}
 rewards.selection.args.remove.confirm=function() return 'Törlöd ezt a sablont? A futó raid nem változik.' end
 rewards.persistence=frame('Sablon mentése és visszatöltése',1.05,{
  status=text(function() return A.RaidTemplateDirty() and '|cffff7e79Nem mentett módosítások. A raid csak mentett sablonból indul.|r' or 'A mentett változat van betöltve.' end,1),
  save=exe(__m('Sablon mentése'),2,function() local ok,err=A.SaveRaidTemplate();if not ok then A.Message(err) end;notify() end,noTemplate),
  reload=exe(__m('Mentett változat visszatöltése'),3,function() A.ReloadRaidTemplate();selectedBoss=nil;stageIndex=nil;notify() end,function() return not A.RaidTemplateDirty() end)})
 rewards.persistence.args.reload.confirm=function() return 'Elveted a vázlat módosításait, és visszatöltöd a mentett sablont?' end
 rewards.identity=frame('Sablon neve és raidje',1.1,{
  name={type='input',name=function() return __m('Sablon neve') end,order=1,width='full',get=function() return selected().name or '' end,set=function(_,v) local t=A.RaidTemplateEditor();if t then t.name=A.Trim(v) end;notify() end},
  raid=choose(__m('Raid'),2,raidValues,function() return selected().raid end,function(v) selected().raid=v;selectedBoss=nil end),
  size=choose(__m('Létszám'),3,{['10']='10 fő',['25']='25 fő'},function() return selected().size end,function(v) selected().size=v end)})
 templateFlow.order=1.2;templateFlow.name='|cffd7b56dSablon · loot és licit|r';templateFlow.disabled=noTemplate;rewards.flow=templateFlow
 rewards.boe=frame('Raid BoE tárgyak · sablonbeállítás',1.3,{
  route=choose(__m('Raidből eső Bind on Equip tárgyak'),1,{GUILD_BANK='LM táskája -> guild bank számára foglalva',AUCTION='Licitálható / rollolható'},function() return draft().boeMode end,function(v) draft().boeMode=v end),
  info=text(__m('A BoE-szabály a minőségi útvonalak előtt érvényesül. Guild bank módban minden BoE az LM-hez kerül, nincs személyes reserve, licit, roll vagy DE, és nincs DKP-levonás. A bankba helyezést később az LM végzi. Licit módban a normál reserve és az MS/OS, DKP/roll szabályok élnek; nyertes nélküli kör továbbra is a DE-útvonalra kerül.'),2)})
 rewards.common=frame('Közös raidjutalom' ,2,{enabled=toggle(__m('DKP-jutalmazás ezen a raiden'),1,'enabled',common),finish=field(__m('Raidzáró jutalom (DKP)'),2,'finish',common),online=toggle(__m('Csak online résztvevőknek'),3,'onlineOnly',common)})
 for i,m in ipairs({'NM','HC'}) do local key=m;local function get() return mode(key) end
  rewards[m]=frame(m=='NM' and 'Normal bossok' or 'Heroic bossok',i+2,{
   enabled=toggle(__m('Bossjutalom engedélyezve'),1,'enabled',get),boss=field(__m('Boss alapjutalom (DKP)'),2,'boss',get),
   timing=choose(__m('E bossok jutalmának könyvelése'),3,{BOSS='A boss után',END='A raid végén'},function() return get().timing end,function(v) get().timing=v end)})
 end
 local overrides={boss=choose(__m('Boss'),1,bosses,function() return selectedBoss end,function(v) selectedBoss=v end)}
 for i,m in ipairs({'NM','HC'}) do local key=m;overrides[m]={type='input',name=(m=='NM' and 'Normal' or 'Heroic')..' DKP · üres = alapjutalom',order=i+1,width='full',get=function() return selectedBoss and tostring(mode(key).bossValues[selectedBoss] or '') or '' end,set=function(_,v)
  if not selectedBoss then return end
  if A.Trim(v)=='' then mode(key).bossValues[selectedBoss]=nil else local n=A.Number(v,0);if n then mode(key).bossValues[selectedBoss]=n end end
 end} end
 rewards.exceptions=frame('Egyedi bossjutalmak · közös bosslista',5,overrides)
 rewards.roles=frame('Raid szerepbónusz · egyszer, raid végén',6,{tank=field(__m('Tank bónusz (DKP)'),1,'tank',bonus),healer=field(__m('Heal bónusz (DKP)'),2,'healer',bonus),info=text(__m('0 = nincs bónusz. Automatikus kliens / GLS / Skada szerepészlelés; egy közös bank csak egyszer kap, több szerepnél a magasabb összeg jár.'),3)})
 local potions={mode=choose(__m('Mit számítsunk?'),1,{PRE='Csak a pre-potion használatot',ALL='Összes elfogyasztott potiont a raidben'},function() return bonus().mode end,function(v) bonus().mode=v end),
  rows=choose(__m('Jutalmazási lépcső'),3,function() local t={};for i,r in ipairs(stageRows()) do t[i]=r.count..' db -> '..r.dkp..' DKP' end;return t end,function() return stageIndex end,function(v) stageIndex=v end),
  add=exe(__m('Új darabszám-lépcső'),4,function() local t=stageRows();t[#t+1]={count=1,dkp=0};stageIndex=#t;notify() end),
  count=field(__m('Legalább ennyi potion'),5,'count',function() return selectedStage() or {} end,1),amount=field(__m('A lépcső jutalma (DKP)'),6,'dkp',function() return selectedStage() or {} end),
  remove=exe(__m('Lépcső törlése'),7,function() if selectedStage() then table.remove(stageRows(),stageIndex);stageIndex=nil;notify() end end,noStage),
  info=text(__m('Csak az alább kijelölt WotLK potionok raidösszesítő darabszáma. Egy bank a legmagasabb elért jutalmat kapja, nem a lépcsők összegét. A 0 pontos lépcső inaktív. Forrás: Skada pull-buff és potion események; hiányzó adatból nincs kitalált bónusz.'),8)}
 potions.count.disabled=noStage;potions.amount.disabled=noStage
 rewards.potions=frame('Potion jutalmazása · darabszám szerinti lépcsők',7,potions)
 local items={};for spell,potion in pairs(A.WotLKPotionChoices) do local id,item,name=spell,potion.item,potion.name
  items[tostring(id)]={type='toggle',name=function() return GetItemInfo(item) or name end,order=id,width='full',get=function() return bonus().items[id]==true end,set=function(_,v) bonus().items[id]=v end}
 end
 rewards.potionItems=frame('Díjazott WotLK potionok · minden kijelölt beleszámít',7.1,items)
 local res={selection=frame('Mentett foglalások',1,{
  rows=choose(__m('Foglalás'),1,function() local t={};for i,r in ipairs(rules()) do t[i]=(r.enabled and '' or '[KI] ')..(r.item and A.Label(r.item) or r.kind or r.category or 'CATEGORY')..' -> '..(r.character or '?')..' · '..(r.cost or 0)..' DKP'..(r.note and r.note~='' and ' · '..r.note or '') end;return t end,function() return reserveIndex end,function(v) reserveIndex=v end),
  add=exe(__m('Új foglalás'),2,function() local t=rules();t[#t+1]={kind='ITEM',enabled=false,raid=selected().raid,difficulty='ANY',category='ANY',character='',cost=0,repeatable=true,class='ANY',spec='MS'};reserveIndex=#t;notify() end),
  remove=exe(__m('Foglalás törlése'),3,function() local r=reserve();if r then if r.legacyKey then A.Prefs().reserves[r.legacyKey]=nil end;table.remove(rules(),reserveIndex);reserveIndex=nil;notify() end end,noReserve)})}
 local target={legacy=text(function() local r=reserve();if not r then return '' end;if r.categoryRetired then return 'Korábbi lootkategória-foglalás · inaktív. Válassz konkrét tárgyat, GLS-profilt vagy upgrade-feltételt.' end;return r.legacyKey and 'Korábbi tételes foglalás. A típus újraválasztása törli a régi kiegészítő kaszt/boss/mód feltételeket.' or '' end,0.5),kind=choose(__m('Foglalás típusa'),1,{ITEM='Konkrét tárgy',PROFILE='Felszerelés adott GLS-profilra',UPGRADE='Igazolt upgrade adott játékosnak'},reserveKind,setKind,noReserve),
  raid=choose(__m('Raid'),2,raidValues,function() return reserve() and reserve().raid end,function(v) if reserve() then reserve().raid=v;reserve().item=nil;reserve().enabled=false end end,noReserve),
  item=choose(__m('Reserved tárgy · teljes raidloot-lista'),3,itemValues,function() return reserve() and A.ItemID(reserve().item) end,function(v) if reserve() then reserve().item=v;reserve().category='ANY' end end,noReserve),
  itemID=input(__m('Item ID / link · közvetlen megadás'),4,'item'),
  profile=choose(__m('GLS-profil'),6,function() local t={};for id,p in pairs(E.GearLens and E.GearLens.byID or {}) do t[id]=(p.short or id)..' ('..id..')' end;return t end,function() return reserve() and reserve().profile end,function(v) if reserve() then reserve().profile=v end end,noReserve),
  spec=choose(__m('Upgrade értékelése'),7,{MS='MS',OS='OS'},function() return reserve() and reserve().spec or 'MS' end,function(v) if reserve() then reserve().spec=v end end,noReserve)}
 target.source=choose(__m('Lootforrás'),2.1,{Merfin='Merfin AtlasLoot',Atlas='AtlasLoot'},function() return reserve() and (reserve().source or A.Prefs().catalog) end,function(v) local r=reserve();if r then r.source=v;r.item=nil;r.enabled=false end end,noReserve)
 target.lootDifficulty=choose(__m('Lootmód · 10/25 és Normal/Heroic'),2.2,{ALL='Összes lootmód',['10 NM']='10 Normal',['25 NM']='25 Normal',['10 HC']='10 Heroic',['25 HC']='25 Heroic'},function() local r=reserve();return r and (r.lootDifficulty or (r.difficulty~='ANY' and r.difficulty) or 'ALL') end,function(v) local r=reserve();if r then r.lootDifficulty=v;r.difficulty=v=='ALL' and 'ANY' or v;r.item=nil;r.enabled=false end end,noReserve)
 target.source.hidden=function() return reserveKind()~='ITEM' end;target.lootDifficulty.hidden=target.source.hidden
 target.item.dialogControl='MortoizeGuildDKPItemSelect';target.item.itemControl='MortoizeGuildDKPItem'
 target.item.hidden=function() return reserveKind()~='ITEM' end;target.itemID.hidden=target.item.hidden
 target.profile.hidden=function() return reserveKind()~='PROFILE' end
 target.spec.hidden=function() return reserveKind()~='UPGRADE' end
 res.target=frame('Mit foglalunk?',2,target)
 local delivery={character=choose(__m('Átvevő karakter'),1,function()return A.CharacterChoices(false)end,function()return reserve()and reserve().character end,function(v)if reserve()then reserve().character=v end end,noReserve),cost=field(__m('Levonandó DKP tényleges átadáskor'),2,'cost',function() return reserve() or {} end),
  note=input(__m('Megjegyzés · szabadon szerkeszthető rövid szöveg'),3,'note'),auto=toggle(__m('Automatikus átadás, ha minden feltétel teljesül'),4,'auto',function() return reserve() or {} end),repeatable=toggle(__m('Több példányra is érvényes'),5,'repeatable',function() return reserve() or {} end),
  enabled={type='toggle',name=function() return __m('Foglalás aktív') end,order=6,width='full',disabled=noReserve,get=function() return reserve() and reserve().enabled==true end,set=function(_,v)
   local r=reserve();if not r then return end
   if v and (A.Name(r.character)=='' or reserveKind()=='ITEM' and not A.ItemID(r.item) or reserveKind()=='PROFILE' and (not r.profile or r.profile=='')) then return A.Message('Előbb add meg az átvevőt és a foglalás célját.') end
   if v and r.categoryRetired then return A.Message('Válassz konkrét tárgyat, GLS-profilt vagy upgrade-foglalást a megszűnt kategóriaszabály helyett.') end
   r.enabled=v;notify()
  end},info=text(__m('Hiányzó átvevő foglalása kimarad. A DKP-költség egyszer vonódik le átadás után; a megjegyzés a naplóban is megmarad.'),7)}
 delivery.note.set=function(_,v) if reserve() then local t=A.Trim(v):gsub('[\r\n|]',' ');if #t<=80 then reserve().note=t;notify() else A.Message('Legfeljebb 80 bájtos rövid megjegyzést adj meg.') end end end
 res.delivery=frame('Kinek és milyen feltételekkel?',3,delivery);res.delivery.disabled=noReserve;res.target.disabled=noReserve
 local controls={actions=frame('Loot és licit',1,{open=exe(__m('Loot manager ablak'),1,A.OpenRL),countdown=exe(__m('Visszaszámlálás indítása / újraindítása'),2,A.BeginLMCountdown),cancel=exe(__m('Cancel'),3,A.CancelLMAuction),restart=exe(__m('Restart'),4,A.RestartLMAuction),finish=exe(__m('Kör lezárása'),5,A.Finish),queue=text(A.LMQueueSummary,6),note=text(__m('Táskás loot: húzd a tárgyat az LM ablakra. A kereskedés utáni tényleges átadást a Kiosztás gombnál igazold vissza.'),7)})}
 local account={authority=frame('DKP-könyvelő · automatikus Loot Master',1,{
  current=text(function() return 'Aktuális Loot Master: '..(A.Authority() or 'nincs kijelölve') end,1),
  permission=text(function() return A.CanWrite() and 'Ezen a karakteren az officer-note könyvelés engedélyezett.' or 'Írni az aktuális Loot Master tud, officer-note írási joggal.' end,2),
  info=text(__m('A Loot Mastert a kliens lootbeállítása határozza meg. Külön könyvelőnevet nem kell megadni. Loot Master-váltáskor a korábbi kezelő könyvelése leáll; a futó raid nem kerül át automatikusan.'),3)}),ledger=frame('Elszámolás és bónuszadatok',2,{status=text(A.RewardStatus,1),bonus=text(A.RaidBonusStatus,2)})}
 local recovery={pending=choose(__m('Függő jóváírás'),1,function() local t={};for key,item in pairs(A.PendingRewardRows()) do t[key]=item.row.bank..' · '..item.batch.reason..' · +'..item.batch.amount end;return t end,function() return pendingReward end,function(v) pendingReward=v end),
 details=text(function() local i=pendingReward and A.PendingRewardRows()[pendingReward];if not i then return '' end;local row=A.OfficerRow(i.row.bank);return 'Előtte: '..i.row.note.before..'\nVárt: '..i.row.note.after..'\nAktuális: '..(row and row.raw or '?') end,2)}
 local function noRecovery() return not pendingReward or not A.PendingRewardRows()[pendingReward] end
 recovery.credited=exe(__m('Már jóváírtam · csak naplózom'),3,function() A.ResolveRewardConflict(pendingReward,true);notify() end,noRecovery);recovery.credited.confirm=function() return 'Ellenőriztem: ezt a jutalmat már jóváírták.' end
 recovery.retry=exe(__m('Biztosan elmaradt · újra jóváírom'),4,function() A.ResolveRewardConflict(pendingReward,false);notify() end,noRecovery);recovery.retry.confirm=function() return 'Ellenőriztem: ezt a jutalmat még nem írták jóvá.' end
 account.recovery=frame('Elakadt jóváírás kézi rendezése',3,recovery)
 account.boss=frame('Boss kézi igazolása',4,{boss=choose(__m('Boss'),1,bosses,function() return selectedBoss end,function(v) selectedBoss=v end),confirm=exe(__m('A kijelölt boss legyőzve'),2,function() if selectedBoss then A.OnLMBossDefeated(selectedBoss,'LM_CONFIRM');notify() end end,function() return not active() end)})
 for key,section in pairs(rewards) do if key~='selection' then section.disabled=noTemplate end end
 return {type='group',name=function() return __m('RL / Loot Master') end,order=2,childGroups='tree',args={current={type='group',name=function() return __m('Raid indítása') end,order=1,args=start},controls={type='group',name=function() return __m('Loot és licit') end,order=2,args=controls},reserves={type='group',name=function() return __m('Reserve') end,order=3,args=res},rewards={type='group',name=function() return __m('Raid sablonok') end,order=4,args=rewards},account={type='group',name=function() return __m('DKP elszámolás') end,order=5,args=account},help=A.LMHelpOptions()}}
end

local hu=[=[A Raid sablonok oldalon válassz a mentett listából, vagy készíts Új sablont. A sablon elnevezhető, mentett változata másolható, törölhető; a név legyen egyedi. Az űrlap külön vázlatot szerkeszt. A Sablon mentése rögzíti, a Mentett változat visszatöltése elveti a vázlat módosításait. A módosításjelzés mindig látható; nem mentett vázlattal a raidindítás megáll. Másik sablon kiválasztása megőrzi a vázlatot, /reload után is visszatölthető. A sablon tartalmazza a raidet, 10/25 fős létszámot, azonnali/táskás lootfolyamatot, licit/roll alapokat és a jutalmazást. A Raid indítása oldalon már csak a sablont választod és indítod. RW/G/RA és tárgyminőség közös raidbeállítás, nem sablonadat. Indításkor ezekből és a sablonból külön pillanatkép készül; későbbi szerkesztés vagy sablontörlés nem módosítja a futó raid összegeit. A régebbi beállított jutalmazási stratégiák egyszer névvel átkerülnek a listába. Ha még nincs ilyen, egy nullapontos ICC 25 alapsablon indul; minden sablon törlése után Új sablonnal lehet folytatni. Raidinstance-be lépve megfelelő aktív addon-raid nélkül helyi RW jelenik meg, belépésenként egyszer. Ez külön figyelmeztetés a licitáló konfigurációs jelzésétől. A raidvezető automatikusan Master Lootot és zöld (2) lootküszöböt állít; meglévő Loot Mastert megtart. A Játékbeli raidloot szekcióban az LM átadható a raidtagoknak, az addon-raid lezárása és elszámolása után. A DKP-könyvelő továbbra is az aktuális LM, officer-note írási joggal. A natív lootsetup nem indít magától DKP-jutalmazást. Raid BoE tárgyak a sablon külön szekciójában állíthatók: LM táskája -> guild bank számára foglalva, vagy Licitálható / rollolható. Ezt is a Sablon mentése rögzíti, a Visszatöltés visszaállítja; a futó raid saját pillanatképe nem változik. A szabály minden élő raidlootból igazolt BoE-re érvényes, a minőségi kapcsoló előtt is. Guild bank módban megelőzi a személyes item/profil/upgrade reserve-et és a DE-útvonalat. Az LM kapja a tárgyat, de nem nyereményként, és nem történik DKP-levonás. A célmegjelölés a mentett őrzött lootban megmarad, a Lootnaplóban 0 DKP-s guild bank / LM átvétel látszik; tényleges bankbetétet nem állítunk és nem automatizálunk. Későbbi másik sablon sem teszi a már bank számára őrzött példányt személyes licitté. Licit módban a BoE a minőségi DE-beállítás ellenére is licitre/rollra kerülhet; itt az explicit személyes reserve és a nyertes nélküli lezárás DE-szabálya továbbra is él. A felismerés a kliens lokalizált Bind on Equip tooltipjelzése, nem egy új itemlista; hiányzó adat betöltésére várunk.

Minőségenként két útvonal: Azonnali licit/roll vagy Disenchant -> DE-játékos, hiányában LM-táska. Zöld/kék alapútvonal DE, epic/legendary alapútvonal licit/roll; a minőségek kapcsolói függetlenek. Korábbi kikapcsolt minőség nem kapcsolódik be magától; új beállításban mind a négy minőség engedélyezett. A DE-játékos a raidlistából választható, a policy raidindításkor rögzül. Egyszerre egy kör vagy átadás fut, a foglalás elsőbbséges. Kézi reserve nem lesz automatikus DE. A tényleges aktuális raidloot-ablak igazolja az AtlasLootban nem szereplő véletlen BoE eredetét is, tetszőleges táskaitemét nem. Loot- és DKP-visszaigazolás előtt nincs új automatikus kör.

DE-útvonalon a kijelölt, jelen lévő és a loot slotra jogosult DE-játékos kapja a felszerelést; a szétszedést ő végzi kézzel. Hiányzó/nem jogosult DE, nem felszerelés és legendary esetén az LM táskája a cél. A lezárt, nyertes nélküli DKP-licit és roll is DE-re kerül, epic esetén is; Cancel nem jelenti, hogy a tárgy senkinek sem kell. Nincs DKP-terhelés. Csak egyező cél/item lootnyugta igazolja az átadást; saját táskaváltozás nem igazolhat másik játékosnak adott DE-lootot. A Lootnapló 0 DKP-val mutatja az utolsó legfeljebb 200 DE-átadást. LM-táskás fallback külön őrzött lootként megmarad, később kézzel licitre húzható. Korábbi aktív DEFER raid a régi folyamatban zárható le; új raidben az új minőségi útvonalak érvényesek.

Start, Cancel, Restart és Számláló külön művelet. Restart új kört és üres ajánlatokat jelent. Kézi countdown az LM indításáig nem jár le; automatikus countdown a körrel indul. A licit minimuma fix 10 DKP. MAX és STEP állítható; 0 MAX nincs raidplafon, de a licitáló saját maximuma és nettó DKP-ja továbbra is korlát. A régi tételes licitárak oldala megszűnt: korábbi adatai megmaradnak, új köröket nem írnak felül titokban. Roll egyszeri 1–100, nincs emelgetés, az autoengedély egyszeri automatikus rollra is vonatkozik. RW, G és RA egyszerre is kijelölhető; minden kijelölt csatornára megy a bejelentés. RW-jog hiányában RA-ra vált, ismételt RA-üzenet nélkül. Legalább egy csatorna kell.

Reserve: válassz egyértelmű típust. Konkrét tárgynál Merfin AtlasLoot vagy AtlasLoot forrásból a teljes raidloot-listából választhatsz, tooltip mellett, vagy ID/link is megadható. Külön választható 10/25 Normal/Heroic lootmód vagy az összes mód. Ez a foglalás érvényességét is szűri; módváltás után újra válassz tárgyat és aktiváld a szabályt. Lootkategória szerinti foglalás nincs; primo, blood és token is konkrét tárgyként választható. A régi kategóriaszabályok megőrzött, inaktív adatok, válassz helyettük konkrét tárgyat vagy GLS-feltételt. GLS-profil esetén a profilnak megfelelő felszerelés, Upgrade típusnál az adott játékosnak igazolt pozitív MS/OS csere foglalható; ezek külön változatok. Add meg az átvevőt, fix DKP-költséget és a szabadon szerkeszthető rövid megjegyzést, például boost. Üres új szabály nem aktív. A hiányzó átvevő reserve-je kimarad, kilépéskor a még át nem adott foglalás felszabadul. A költség csak tényleges átadás után egyszer csökkenti a main/bank nettóját; a bruttó nem változik. A megjegyzés naplóadat, nem a DKP officer note formátumába kerül. Áthozott régi szabálynál a típus újraválasztása törli a korábbi rejtett kiegészítő class/boss/mód feltételeket.

DKP-sablon: a raid/létszám közös engedélye és zárójutalma egy helyen állítható. Normal és Heroic bossösszeg, illetve A boss után / A raid végén könyvelés egymástól független, ugyanazon oldalon. Közös bosslistában adhatók külön NM/HC összegkivételek. A boss aktuális módja számít, nem az indulás vagy az utolsó boss módja. Alapból minden összeg 0. Tank és heal raidbónusz külön megadható; egy bank több szerepnél a magasabbat kapja, egyszer a raid végén. A szerepet a kliens kiosztása, a már meglévő GLS-profiladat vagy a Skada automatikusan adja; új inspectkérés nem indul. A korábbi kézi szerepbeírás megmarad a mentésben, de a bónuszt az automatikus szerep határozza meg. Csak megfigyelt, online raidrészvétel számít.
Potionbónusz: kizárólag a Díjazott WotLK potionok listán kijelölt típusok számítanak. Adj hozzá darabszám-lépcsőt és DKP-összeget; az összes kijelölt potion használata együtt teljesíti a küszöböt. PRE csak a Skada pullkori buffal igazolt pre-potit, ALL a raidben megfigyelt fogyasztást számolja. A pull előtti cast és buff nem dupláz. Egy bank a legmagasabb teljesült pozitív jutalmat kapja, nem a lépcsők összegét; 0 pontos sor inaktív. A szerepbónusz külön hozzáadódik. Az aktív raid a startkor kijelölt potionlistát követi. Korábbi Classic/TBC fokozatok adatai megmaradnak, de nem fizetnek; hiányzó eseményből nincs kitalált jutalom. A régi aktív raid összesített, típus nélkül mért fogyasztását nem minősítjük visszamenőleg kijelölt potionnak. A közös régi/új spellazonosítóból nem megkülönböztethető potion nem szerepel az új listában.

Könyvelés: nettó ÉS bruttó DKP nő, egyenkénti officer-note írással és visszaigazolással. Ismételt boss/receipt/bónusz/finalize nem dupláz. Bosskor pillanatképet mentünk a bankokról; közös main/bank egyszer kap. Eredeti GuildDKP ICC/RS combat-log/yell és DBM_Kill használható, más raidnél DBM vagy kézi igazolás. A DKP elszámolás panel mutatja a potionfokozat/darabszám és szerep megfigyeléseit, valamint a függő jóváírásokat. Az utolsó húsz lezárt raid bónuszadata megmarad. Noteütközés nem íródik felül: az előtte/várt/aktuális adat ellenőrzése után külön rendezhető a már jóváírt vagy biztosan elmaradt összeg. Raid végén a sorban álló jóváírások után zár a rendszer. Éles íráshoz a megfelelő raid/officer-note jogosultság és aktuális Loot Master kell. A Napló és próba oldalon Lootnapló, Saját DKP és Guild DKP nyitható. Saját/guild nettó és bruttó DKP az olvasható N:/B: officer note-ból jön, lootnapló nélkül is; a táblázatban kizárólag main karakterek szerepelnek, Név / Bruttó / Nettó oszlopokkal. Az alt–main kapcsolatot elérhető GRM esetén annak API-jából vesszük, egyébként a note hivatkozásából. Saját DKP ugyanezen táblázat egy sora. Üres vagy nem olvasható note ismeretlen adat, nem nulla egyenleg. A note jelenlegi összegéből korábbi lootot nem találunk ki. A Frissítés új guildadatot és naplószinkront kér. A könyvelő automatikusan a kliensben kijelölt Loot Master; officer-note írási jog is szükséges. A korábbi kézi könyvelőnév nem határozza meg az írási jogot. Loot Master-váltás leállítja a korábbi kezelő írásait, aktív raid/pénzügyi sor nem kerül át automatikusan. A GLS-cache és InspectData adatgazdája változatlan.]=]
local en=[=[Raid templates contains the saved template list, New, Copy saved version, Delete and a unique editable name. The editor uses a separate draft. Save template commits it; Reload saved version discards draft changes. Unsaved changes are indicated and block raid start. Selecting another template preserves its draft, including across /reload. Each template defines raid, 10/25 size, immediate/deferred loot, auction/roll defaults and rewards. Raid start only selects and starts a template. Announcement destinations and selected item qualities are general raid settings shared across templates. Start freezes a separate policy snapshot; editing or deleting its template cannot alter a running raid. Configured legacy reward strategies migrate once into named templates. Otherwise an ICC 25 zero-reward default is created; after explicitly deleting all templates use New to create another. Entering a raid instance without a matching active addon raid shows one local Raid Warning, separate from bidder-watch warnings. The raid leader automatically configures Master Loot and green threshold (2), preserving an already assigned Master Looter. Transfer the native role in Raid loot settings after closing addon-raid accounting. The current Master Looter needs officer-note permission for DKP writes; native loot setup does not start DKP rewards. Raid BoE handling is a separate template section: LM bags reserved for the guild bank, or Auction / roll. Save template commits it and Reload saved version restores it; running raids retain their own snapshot. The rule applies to proven live raid BoEs even when their general quality is unchecked. Guild-bank mode precedes personal item/profile/upgrade reserves and DE routing. The LM takes custody without a DKP award or debit. The guild-bank purpose persists with held loot and appears in Loot history at zero DKP; depositing into the bank remains a later manual LM action. Another template cannot silently turn an already bank-held copy into personal bidding. Auction mode can bid/roll a BoE despite the normal quality DE route, retaining explicit personal reservations and the no-winner DE path. Identification reads the client-localized Bind on Equip tooltip, without a static item list; incomplete data pauses routing.

Each enabled quality has two routes: immediate auction/roll, or Disenchant to the DE player with LM-bag fallback. Green/blue default to DE, epic/legendary to bidding. Existing disabled-quality choices remain disabled; new settings enable all four. Select the DE player from the raid roster; routing is frozen at raid start. One live loot item is processed at a time, reserves first. A manual reserve never silently becomes DE loot. An authoritative raid loot slot proves random BoE origin without a static AtlasLoot entry, but does not authorize arbitrary bag items. Delivery and accounting acknowledgements finish before the next item.

The present eligible DE player receives equipment and disenchants manually. Missing/ineligible recipients, non-equipment and legendary items fall back to LM bags. Completed no-winner auctions and rolls also follow DE routing, including unwanted epics; cancelling does not. DE transfers never debit DKP. Matching item/recipient receipts confirm delivery; LM bag changes cannot prove another player received an item. Up to 200 DE deliveries appear in Loot history at zero DKP. LM-held items persist and may be dragged for later manual bidding. Existing active legacy DEFER sessions retain their flow; new quality routing applies to newly started raids.

Start, Cancel, Restart and Countdown are distinct. Restart creates a fresh round. Manual countdown stays untimed until the LM starts it; automatic countdown begins with the round. The opening minimum is fixed at 10 DKP; MAX/STEP are editable. Host MAX 0 is unlimited, with personal MAX/net funds still enforced. The separate per-item auction-price page is removed; historical rules are retained but do not secretly override new rounds. Roll is single 1–100; explicit auto also allows one automatic roll. RW, guild and raid chat may all be selected together. RW falls back to raid chat when unavailable, without duplicate RA output. At least one destination is required.

Reserve has separate variants: Exact item selects from the complete Merfin AtlasLoot/AtlasLoot dropdown with tooltip, or accepts ID/link. Choose all modes or 10/25 Normal/Heroic; this also scopes the reservation. Changing the mode clears the item and disables the rule until reselected; Category reservations are removed; materials, blood and tokens can be selected as exact items. Old category rules remain stored but inactive until replaced with an exact item or GLS condition. Profile reserves gear for a GLS profile; Upgrade requires a positive evaluated MS/OS improvement for the named recipient. Enter recipient, fixed DKP cost and editable short note such as boost. New unfinished rules start disabled. Absent recipients do not reserve loot; leaving releases unfulfilled reservations. Actual delivery deducts net once, preserving gross. Notes are journal metadata, not additions to officer-note DKP syntax. Reselecting a migrated rule type clears old supplemental class/boss/mode constraints.

DKP templates share raid/size enablement and completion bonus. Normal and Heroic boss amounts/posting (after boss or at raid end) are independently configured on the same page. One boss selector edits both mode overrides. Actual boss difficulty chooses the reward. All new amounts start at zero. Tank/heal raid bonuses pay once at completion; a shared bank with several roles gets the higher role amount. Roles are detected automatically from assigned client roles, existing GearLens context or Skada; no new inspection is requested, and observed online participation is required. Obsolete manual role entries remain stored but do not override detection.
Potion rewards count only the selected WotLK types. Add minimum-count/DKP stages; selected types contribute to one raid-wide count per bank. PRE requires a Skada pull-buff confirmation, ALL uses observed raid consumptions. Cast/pull-buff duplicates never count twice. Only the highest eligible positive stage pays, with role reward added separately. Active raids use the potion selection frozen at start. Historical Classic/TBC settings remain stored but inactive. Missing events and old aggregate counts without a potion identity cannot qualify retroactively. Potions whose spell is shared with an older expansion and cannot be distinguished reliably are excluded from this selection.

Accounting increases net and gross through serial acknowledged officer-note writes. Repeated kill/receipt/bonus/finalize events cannot duplicate payments. Recipients are snapshotted and common main/banks receive once. Original GuildDKP ICC/RS events and DBM_Kill work; other raids use DBM or manual boss confirmation. Accounting displays potion grade/count and role observations plus pending credits, retaining the last twenty closed raid bonus summaries. Conflicting notes require explicit before/expected/current review and a distinction between already-applied and definitely-missing credits. Completion waits for queued acknowledgements. Only the current client-designated Master Looter can write, with officer-note permission. Old manually configured writer names no longer grant authority. Changing the Master Looter stops the previous writer; active raid and financial queues are not silently transferred. Tools opens Loot history, Own DKP and Guild DKP. Readable N:/B: officer notes show current net/gross even without recorded loot; both balance tabs use Name / Gross / Net columns and show only main characters. Existing GRM relationships are used when available, with officer-note aliases as fallback. Own DKP shows a single main row. Missing/unreadable notes remain unknown, never fabricated zeroes or historical awards. Refresh requests guild data and history synchronization. The current Loot Master is the single writer, not a requirement for read-only balance views. GearLens cache and InspectData ownership are unchanged.]=]
local chapters={HU={},EN={}}
local titles={HU={'Raid előkészítés','Azonnali loot','LM táskája és későbbi átadás','Licit, roll és számláló','Reserve-szabályok','DKP-stratégia és bossérzékelés','Könyvelés és hibaelhárítás'},EN={'Raid preparation','Immediate loot','LM custody and deferred delivery','Auction, roll and countdown','Reserve rules','DKP policy and boss detection','Accounting and troubleshooting'}}
for language,text in pairs({HU=hu,EN=en}) do
 for body in (text..'\n\n'):gmatch('(.-)\n\n') do
  local i=#chapters[language]+1;chapters[language][i]={title=i..'. '..titles[language][i],body=body}
 end
end
function A.LMHelpOptions()
 local function language() return A.Prefs().lmHelpLanguage or 'HU' end
 local function chapter() return chapters[language()][A.lmHelpChapter or 1] end
 return {type='group',name=function() return __m('LM súgó / Help') end,order=8,args={
 language={type='select',name=function() return __m('Nyelv / Language') end,order=1,values={HU='Magyar',EN='English'},get=language,set=function(_,v) A.Prefs().lmHelpLanguage=v end},
 chapter={type='select',name=function() return __m('Fejezet / Chapter') end,order=2,sorting={1,2,3,4,5,6,7},values=function() local t={};for i,c in ipairs(chapters[language()]) do t[i]=c.title end;return t end,get=function() return A.lmHelpChapter or 1 end,set=function(_,v) A.lmHelpChapter=v end},
 title={type='header',order=3,name=function() return chapter().title end},body={type='description',order=4,fontSize='medium',name=function() return chapter().body end}}}
end
