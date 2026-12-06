local _,A=...
local E=ElvUI[1]
local raid,size='ICC','25'
local reserveIndex,selectedBoss,pendingReward,grade,stageIndex,roleName=nil,nil,nil,'WOTLK',nil,''
local function notify() if A.NotifyBidderConfiguration then A.NotifyBidderConfiguration(true) end end
local function active() local s=A.Active();return s and s.active end
local function draft() A.lmDraft=A.lmDraft or A.Copy(A.LMSettings());return A.NormalizeLMPolicy(A.lmDraft) end
local function common() return A.RewardRaidTemplate(raid,size) end
local function mode(m) return A.RewardTemplate(raid,size..' '..m) end
local function bonus() return A.RaidBonusPolicy(common()) end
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
  w.frame:HookScript('OnShow',function()
   local parent=w.parent;local border=parent and parent.content and parent.content:GetParent()
   if border and border.GetBackdropBorderColor and not w.lmBorder then
    w.lmBorder=border;w.lmBorderColor={border:GetBackdropBorderColor()};border:SetBackdropBorderColor(0.84,0.71,0.43,1)
   end
  end)
  w.OnRelease=function(self)
   if self.lmBorder then self.lmBorder:SetBackdropBorderColor(unpack(self.lmBorderColor));self.lmBorder=nil;self.lmBorderColor=nil end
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
local function selectors(disabled)
 return {raid=choose('Raid',1,raidValues,function() return raid end,function(v) raid=v;A.lmDraft=nil;selectedBoss=nil end,disabled),
 size=choose('Létszám',2,{['10']='10 fő',['25']='25 fő'},function() return size end,function(v) size=v;A.lmDraft=nil;selectedBoss=nil end,disabled)}
end
local function bosses()
 local t={};for _,r in ipairs(A.RaidCatalog(raid,'ALL',A.Prefs().catalog) or {}) do if r.boss and r.boss~='' then t[r.boss]=r.boss end end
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
 r.kind=v;r.item=nil;r.profile='';r.upgrade=v=='UPGRADE';r.category=(v=='PROFILE' or v=='UPGRADE') and 'GEAR' or 'ANY';r.enabled=false
end
local function input(name,order,key)
 return {type='input',name=name,order=order,width='full',disabled=noReserve,get=function() return reserve() and tostring(reserve()[key] or '') or '' end,set=function(_,v) if reserve() then reserve()[key]=A.Trim(v) end end}
end
local function itemValues()
 local t={};local r=reserve();local rr=r and r.raid or raid
 for _,row in ipairs(A.RaidCatalog(rr,'ALL',A.Prefs().catalog) or {}) do t[row.item]=A.Label(row.item) end
 if r and A.ItemID(r.item) then t[A.ItemID(r.item)]=A.Label(A.ItemID(r.item)) end
 return t
end
local function stageRows() return bonus().stages[grade] end
local function selectedStage() return stageRows()[stageIndex or 0] end
local function noStage() return not selectedStage() end
function A.LMOptions()
 A.RegisterLMSections();A.RegisterBidItemWidgets()
 local start={selection=frame('Raid kiválasztása',1,selectors(active))}
 start.flow=frame('Lootkiosztás · csak ennek a raidnek a vázlata',2,{
  flow=choose('Loot útja',1,{DEFER='LM táskájába, később kiosztva',IMMEDIATE='Azonnali licit / roll, egyenként'},function() return draft().flow end,function(v) draft().flow=v end),
  collect=toggle('Begyűjtés automatikusan az LM táskájába',2,'autoCollect',draft),award=toggle('Azonnali mód: átadás automatikusan a nyertesnek',3,'autoAward',draft),
  mode=choose('Kör típusa',4,{DKP='DKP licit',ROLL='Egyszeri roll'},function() return draft().mode end,function(v) draft().mode=v end),
  spec=choose('MS / OS',5,{MS='MS',OS='OS'},function() return draft().spec end,function(v) draft().spec=v end),
  min=text('Minimum licit: 10 DKP (fix).',6),maximum=field('Maximális licit · 0 = nincs raidplafon',7,'maximum',draft),step=field('Licitlépcső (DKP)',8,'step',draft,1),
  countdown=choose('Visszaszámlálás indítása',9,{MANUAL='Az LM indítja kézzel',AUTO='A kör kezdetén automatikusan'},function() return draft().countdown end,function(v) draft().countdown=v end),
  seconds=field('Visszaszámlálás hossza (mp)',10,'seconds',draft,5,300)})
 start.flow.disabled=active
 local channels={};for i,c in ipairs({'RAID_WARNING','GUILD','RAID'}) do local key=c
  channels[key]={type='toggle',name=({RAID_WARNING='Raid Warning (RW)',GUILD='Guild (G)',RAID='Raid chat (RA)'})[key],order=i,width='full',get=function() return draft().channels[key]==true end,set=function(_,v)
   local count=0;for _,on in pairs(draft().channels) do if on then count=count+1 end end
   if not v and count<=1 and draft().channels[key] then return A.Message('Legalább egy bejelentési csatorna szükséges.') end
   draft().channels[key]=v
  end}
 end
 start.channels=frame('Bejelentések · minden kijelölt csatornára',3,channels);start.channels.disabled=active
 local qualities={};for i,q in ipairs({2,3,4,5}) do local key=q
  qualities[tostring(q)]={type='toggle',name=({[2]='Nem gyakori (zöld)',[3]='Ritka (kék)',[4]='Epikus (lila)',[5]='Legendás (narancs)'})[key],order=i,width='full',get=function() return draft().qualities[key]==true end,set=function(_,v) draft().qualities[key]=v end}
 end
 start.qualities=frame('Milyen tárgyakat dolgozzon fel?',4,qualities);start.qualities.disabled=active
 start.policy=frame('DKP-sablon áttekintése',5,{summary=text(function()
  local p=common();local n,h=mode('NM'),mode('HC')
  return 'Normál boss: '..(n.boss or 0)..' DKP · '..(n.timing=='END' and 'raid végén' or 'bossonként')..'\nHeroic boss: '..(h.boss or 0)..' DKP · '..(h.timing=='END' and 'raid végén' or 'bossonként')..'\nRaidzárás: '..(p.finish or 0)..' DKP\nTank / heal bónusz: '..(bonus().tank or 0)..' / '..(bonus().healer or 0)..' DKP. A sablon a Raid DKP-sablonok lapon szerkeszthető.'
 end,1)})
 start.actions=frame('Indítás és alapbeállítások',6,{
  save=exe('Lootbeállítások mentése alapértelmezettként',1,function() A.Prefs().lm=A.Copy(draft());notify() end,active),
  reload=exe('Alapértelmezett lootbeállítások betöltése',2,function() A.lmDraft=A.Copy(A.LMSettings());notify() end,active),
  start=exe('Raid indítása',3,function()
   if draft().maximum>0 and draft().maximum<10 then return A.Message('A raidplafon legalább 10 DKP legyen, vagy 0.') end
   A.rewardDraft=nil;A.rewardDrafts=nil;A.StartRaid(raid,size);A.OpenRL();notify()
  end,active),close=exe('Raid lezárása és elszámolás',4,A.EndRaid,function() return not active() end)})
 local rewards={selection=frame('Raid és létszám',1,selectors())}
 rewards.common=frame('Közös raidjutalom',2,{enabled=toggle('DKP-jutalmazás ezen a raiden',1,'enabled',common),finish=field('Raidzáró jutalom (DKP)',2,'finish',common),online=toggle('Csak online résztvevőknek',3,'onlineOnly',common)})
 for i,m in ipairs({'NM','HC'}) do local key=m;local function get() return mode(key) end
  rewards[m]=frame(m=='NM' and 'Normal bossok' or 'Heroic bossok',i+2,{
   enabled=toggle('Bossjutalom engedélyezve',1,'enabled',get),boss=field('Boss alapjutalom (DKP)',2,'boss',get),
   timing=choose('E bossok jutalmának könyvelése',3,{BOSS='A boss után',END='A raid végén'},function() return get().timing end,function(v) get().timing=v end)})
 end
 local overrides={boss=choose('Boss',1,bosses,function() return selectedBoss end,function(v) selectedBoss=v end)}
 for i,m in ipairs({'NM','HC'}) do local key=m;overrides[m]={type='input',name=(m=='NM' and 'Normal' or 'Heroic')..' DKP · üres = alapjutalom',order=i+1,width='full',get=function() return selectedBoss and tostring(mode(key).bossValues[selectedBoss] or '') or '' end,set=function(_,v)
  if not selectedBoss then return end
  if A.Trim(v)=='' then mode(key).bossValues[selectedBoss]=nil else local n=A.Number(v,0);if n then mode(key).bossValues[selectedBoss]=n end end
 end} end
 rewards.exceptions=frame('Egyedi bossjutalmak · közös bosslista',5,overrides)
 rewards.roles=frame('Raid szerepbónusz · egyszer, raid végén',6,{tank=field('Tank bónusz (DKP)',1,'tank',bonus),healer=field('Heal bónusz (DKP)',2,'healer',bonus),info=text('0 = nincs bónusz. Skada szerepbesorolás vagy kézi felülbírálat; egy közös bank csak egyszer kap, több szerepnél a magasabb összeg jár.',3)})
 local potions={mode=choose('Mit számítsunk?',1,{PRE='Csak a pre-potion használatot',ALL='Minden harci potionhasználatot (pre-poti is)'},function() return bonus().mode end,function(v) bonus().mode=v end),
  grade=choose('Potion fokozata',2,{CLASSIC='Régebbi potion (1–59)',TBC='TBC potion (60–69)',WOTLK='WotLK potion (70+)'},function() return grade end,function(v) grade=v;stageIndex=nil end),
  rows=choose('Jutalmazási lépcső',3,function() local t={};for i,r in ipairs(stageRows()) do t[i]=r.count..' db → '..r.dkp..' DKP' end;return t end,function() return stageIndex end,function(v) stageIndex=v end),
  add=exe('Új darabszám-lépcső',4,function() local t=stageRows();t[#t+1]={count=1,dkp=0};stageIndex=#t;notify() end),
  count=field('Legalább ennyi potion',5,'count',function() return selectedStage() or {} end,1),amount=field('A lépcső jutalma (DKP)',6,'dkp',function() return selectedStage() or {} end),
  remove=exe('Lépcső törlése',7,function() if selectedStage() then table.remove(stageRows(),stageIndex);stageIndex=nil;notify() end end,noStage),
  info=text('Raidösszesítő darabszám, fokozatonként. Egy bank a legmagasabb elért jutalmat kapja, nem a lépcsők összegét. A 0 pontos lépcső inaktív. Forrás: Skada pull-buff és potion események; hiányzó adatból nincs kitalált bónusz.',8)}
 potions.count.disabled=noStage;potions.amount.disabled=noStage
 rewards.potions=frame('Potion jutalmazása · darabszám szerinti lépcsők',7,potions)
 local res={selection=frame('Mentett foglalások',1,{
  rows=choose('Foglalás',1,function() local t={};for i,r in ipairs(rules()) do t[i]=(r.enabled and '' or '[KI] ')..(r.item and A.Label(r.item) or r.kind or r.category or 'CATEGORY')..' → '..(r.character or '?')..' · '..(r.cost or 0)..' DKP'..(r.note and r.note~='' and ' · '..r.note or '') end;return t end,function() return reserveIndex end,function(v) reserveIndex=v end),
  add=exe('Új foglalás',2,function() local t=rules();t[#t+1]={kind='ITEM',enabled=false,raid=raid,difficulty='ANY',category='ANY',character='',cost=0,repeatable=true,class='ANY',spec='MS'};reserveIndex=#t;notify() end),
  remove=exe('Foglalás törlése',3,function() local r=reserve();if r then if r.legacyKey then A.Prefs().reserves[r.legacyKey]=nil end;table.remove(rules(),reserveIndex);reserveIndex=nil;notify() end end,noReserve)})}
 local target={kind=choose('Foglalás típusa',1,{ITEM='Konkrét tárgy',CATEGORY='Lootkategória',PROFILE='Felszerelés adott GLS-profilra',UPGRADE='Igazolt upgrade adott játékosnak'},reserveKind,setKind,noReserve),
  raid=choose('Raid',2,raidValues,function() return reserve() and reserve().raid end,function(v) if reserve() then reserve().raid=v;reserve().item=nil;reserve().enabled=false end end,noReserve),
  item=choose('Reserved tárgy · teljes raidloot-lista',3,itemValues,function() return reserve() and A.ItemID(reserve().item) end,function(v) if reserve() then reserve().item=v end end,noReserve),
  itemID=input('Item ID / link · közvetlen megadás',4,'item'),
  category=choose('Kategória',5,{PRIMORDIAL='Primordial Saronite',BLOOD='Acidic Blood',TOKEN='Token',GEAR='Felszerelés',OTHER='Egyéb raidloot',ANY='Bármely raidloot'},function() return reserve() and reserve().category end,function(v) if reserve() then reserve().category=v end end,noReserve),
  profile=choose('GLS-profil',6,function() local t={};for id,p in pairs(E.GearLens and E.GearLens.byID or {}) do t[id]=(p.short or id)..' ('..id..')' end;return t end,function() return reserve() and reserve().profile end,function(v) if reserve() then reserve().profile=v end end,noReserve),
  spec=choose('Upgrade értékelése',7,{MS='MS',OS='OS'},function() return reserve() and reserve().spec or 'MS' end,function(v) if reserve() then reserve().spec=v end end,noReserve)}
 target.item.dialogControl='MortoizeGuildDKPItemSelect';target.item.itemControl='MortoizeGuildDKPItem'
 target.item.hidden=function() return reserveKind()~='ITEM' end;target.itemID.hidden=target.item.hidden
 target.category.hidden=function() return reserveKind()~='CATEGORY' end
 target.profile.hidden=function() return reserveKind()~='PROFILE' end
 target.spec.hidden=function() return reserveKind()~='UPGRADE' end
 res.target=frame('Mit foglalunk?',2,target)
 local delivery={character=input('Átvevő karakter',1,'character'),cost=field('Levonandó DKP tényleges átadáskor',2,'cost',function() return reserve() or {} end),
  note=input('Megjegyzés · szabadon szerkeszthető rövid szöveg',3,'note'),auto=toggle('Automatikus átadás, ha minden feltétel teljesül',4,'auto',function() return reserve() or {} end),repeatable=toggle('Több példányra is érvényes',5,'repeatable',function() return reserve() or {} end),
  enabled={type='toggle',name='Foglalás aktív',order=6,width='full',disabled=noReserve,get=function() return reserve() and reserve().enabled==true end,set=function(_,v)
   local r=reserve();if not r then return end
   if v and (A.Name(r.character)=='' or reserveKind()=='ITEM' and not A.ItemID(r.item) or reserveKind()=='PROFILE' and (not r.profile or r.profile=='')) then return A.Message('Előbb add meg az átvevőt és a foglalás célját.') end
   r.enabled=v;notify()
  end},info=text('Hiányzó átvevő foglalása kimarad. A DKP-költség egyszer vonódik le átadás után; a megjegyzés a naplóban is megmarad.',7)}
 delivery.note.set=function(_,v) if reserve() then local t=A.Trim(v):gsub('[\r\n|]',' ');if #t<=80 then reserve().note=t;notify() else A.Message('Legfeljebb 80 bájtos rövid megjegyzést adj meg.') end end end
 res.delivery=frame('Kinek és milyen feltételekkel?',3,delivery);res.delivery.disabled=noReserve;res.target.disabled=noReserve
 local controls={actions=frame('Loot és licit',1,{open=exe('Loot manager ablak',1,A.OpenRL),countdown=exe('Visszaszámlálás indítása / újraindítása',2,A.BeginLMCountdown),cancel=exe('Cancel',3,A.CancelLMAuction),restart=exe('Restart',4,A.RestartLMAuction),finish=exe('Kör lezárása',5,A.Finish),queue=text(A.LMQueueSummary,6),note=text('Táskás loot: húzd a tárgyat az LM ablakra. A kereskedés utáni tényleges átadást a Kiosztás gombnál igazold vissza.',7)})}
 local account={authority=frame('Naplóíró',1,{writer={type='input',name='DKP-naplóíró karakter',order=1,width='full',get=function() return A.book and A.book.writer or '' end,set=function(_,v)
  if not A.book or active() or A.book.revision>0 or #A.book.loot>0 then return A.Message('A naplóíró csak az első elszámolás előtt állítható.') end
  A.book.writer=A.Trim(v)~='' and A.Trim(v) or nil;A.RequestHistory()
 end}}),ledger=frame('Elszámolás és bónuszadatok',2,{status=text(A.RewardStatus,1),bonus=text(A.RaidBonusStatus,2)})}
 local recovery={pending=choose('Függő jóváírás',1,function() local t={};for key,item in pairs(A.PendingRewardRows()) do t[key]=item.row.bank..' · '..item.batch.reason..' · +'..item.batch.amount end;return t end,function() return pendingReward end,function(v) pendingReward=v end),
 details=text(function() local i=pendingReward and A.PendingRewardRows()[pendingReward];if not i then return '' end;local row=A.OfficerRow(i.row.bank);return 'Előtte: '..i.row.note.before..'\nVárt: '..i.row.note.after..'\nAktuális: '..(row and row.raw or '?') end,2)}
 local function noRecovery() return not pendingReward or not A.PendingRewardRows()[pendingReward] end
 recovery.credited=exe('Már jóváírtam · csak naplózom',3,function() A.ResolveRewardConflict(pendingReward,true);notify() end,noRecovery);recovery.credited.confirm='Ellenőriztem: ezt a jutalmat már jóváírták.'
 recovery.retry=exe('Biztosan elmaradt · újra jóváírom',4,function() A.ResolveRewardConflict(pendingReward,false);notify() end,noRecovery);recovery.retry.confirm='Ellenőriztem: ezt a jutalmat még nem írták jóvá.'
 account.recovery=frame('Elakadt jóváírás kézi rendezése',3,recovery)
 account.boss=frame('Boss kézi igazolása',4,{boss=choose('Boss',1,bosses,function() return selectedBoss end,function(v) selectedBoss=v end),confirm=exe('A kijelölt boss legyőzve',2,function() if selectedBoss then A.OnLMBossDefeated(selectedBoss,'LM_CONFIRM');notify() end end,function() return not active() end)})
 local assignments={name={type='input',name='Karakter',order=1,width='full',get=function() return roleName end,set=function(_,v) roleName=A.Name(v) end},
 role=choose('Kézi szerepbesorolás · elsőbbséget kap a Skada felett',2,{AUTO='Automatikus (Skada)',TANK='Tank',HEALER='Heal',DAMAGER='DPS / nincs szerepbónusz'},function() return bonus().roles[roleName] or 'AUTO' end,function(v)
  if roleName=='' then return end;bonus().roles[roleName]=v~='AUTO' and v or nil
  local s=A.Active();if s and s.active and s.name==raid and tostring(s.size or s.difficulty:match('^%d+'))==size and A.IsHost() then A.RaidBonusPolicy(s.rewardPolicy).roles[roleName]=v~='AUTO' and v or nil end
 end),info=text('A pontösszegek a raidindítás snapshotját követik. A név szerinti szerep javítható az aktuális raidre is; szerepbónuszhoz igazolt raidrészvétel szükséges.',3)}
 rewards.assignments=frame('Tank / heal szerepek kézi javítása',8,assignments)
 return {type='group',name='RL / Loot Master',order=2,childGroups='tree',args={current={type='group',name='Raid indítása',order=1,args=start},controls={type='group',name='Loot és licit',order=2,args=controls},reserves={type='group',name='Reserve',order=3,args=res},rewards={type='group',name='Raid DKP-sablonok',order=4,args=rewards},account={type='group',name='DKP elszámolás',order=5,args=account},help=A.LMHelpOptions()}}
end
