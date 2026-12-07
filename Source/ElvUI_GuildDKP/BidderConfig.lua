local function __m(value) local L=_G["ElvUI_GuildDKP_DocumentationLocale"];return L and L:Source(value)or value end
local _,A=...
local E=ElvUI[1]
local draft,selection
local scans={}
local watchUntil,nextNotify,dirty=0,0,false
local scanCursor=1
local raidNames={NAXX='Naxxramas',EOE='Eye of Eternity',OS='Obsidian Sanctum',ULDUAR='Ulduar',
 TOC='Trial of the Crusader',ONY='Onyxia',ICC='Icecrown Citadel',RS='Ruby Sanctum',VOA='Vault of Archavon'}
local function prefs() return A.Prefs() end
local function scope() return prefs().bidderEditSpec or 'MS' end
local function item() return A.bidderSelectedItem end
local function notify()
 if A.BidderUIBusy and A.BidderUIBusy() then dirty=true;watchUntil=GetTime()+30;return end
 if A.profileOptionsDirty and A.RebuildOptions then A.profileOptionsDirty=nil;A.RebuildOptions()end
 if A.RefreshBidWatchOptions then A.RefreshBidWatchOptions() end
 local registry=LibStub and LibStub('AceConfigRegistry-3.0-ElvUI',true)
 if registry and registry.NotifyChange then registry:NotifyChange('ElvUI') end
end
local function selectItem(id,watch)
 A.bidderWatchEditing=watch==true
 A.bidderSelectedItem=id;draft=nil;selection=nil
 notify()
end
local function current()
 local id=item();if not id then return end
 local key=id..'/'..scope()
 if selection~=key then
  selection=key;draft=A.Copy(A.BidRule(id,scope()))
 end
 return draft
end
function A.BidWatchChanged(id,spec)
 if item()==id and scope()==spec then draft=nil;selection=nil end
end
local function save()
 local id,spec,rule=item(),scope(),current()
 if not id then return end
 local ok,why=A.SaveBidWatch(id,spec,rule)
 if not ok then A.Message(why) end
end
local function catalogRows()
 local p=prefs();local provider=p.catalog or 'Merfin';local raid=p.bidderRaid or 'ICC';local diff='ALL'
 local key=provider..'/'..raid..'/'..diff
 if not scans[key] or #scans[key]==0 then scans={};scans[key]=A.RaidCatalog(provider,raid,diff) end
 return scans[key]
end
local scan,progress,requested
local function progressBar()
 if progress then return progress end
 progress=CreateFrame('StatusBar','MortoizeGuildDKP_CatalogProgress',UIParent)
 progress:SetSize(360,20);progress:SetPoint('TOP',UIParent,'TOP',0,-160)
 if progress.SetTemplate then progress:SetTemplate() end
 progress:SetStatusBarTexture(E.media and E.media.normTex or 'Interface\\Buttons\\WHITE8X8')
 progress:SetStatusBarColor(0.09,0.52,0.82,0.8)
 progress.bg=progress:CreateTexture(nil,'BACKGROUND');progress.bg:SetSize(360,20);progress.bg:SetPoint('TOPLEFT',0,0)
 progress.bg:SetTexture('Interface\\Buttons\\WHITE8X8')
 if progress.bg.SetVertexColor then progress.bg:SetVertexColor(0.03,0.08,0.13,1) end
 if E.RegisterStatusBar then E:RegisterStatusBar(progress) end
 progress.text=progress:CreateFontString(nil,'OVERLAY','GameFontNormalSmall');A.StyleFont(progress.text)
 progress.text:SetPoint('CENTER');progress.text:SetWidth(350)
 local show=progress.Show
 progress.Show=function(self)
  local host=A.catalogProgressHost
  if not host then return end
  if self.catalogHost~=host then
   self.catalogHost=host;self:SetParent(host);self:ClearAllPoints()
   self:SetPoint('TOPLEFT',host,'TOPLEFT',0,0);self:SetPoint('BOTTOMRIGHT',host,'BOTTOMRIGHT',0,0)
   if self.bg.SetAllPoints then self.bg:SetAllPoints(self) end
  end
  if host.GetFrameStrata then self:SetFrameStrata(host:GetFrameStrata()) end
  if host.GetFrameLevel and self.SetFrameLevel then self:SetFrameLevel(host:GetFrameLevel()+1) end
  show(self)
 end
 progress:Hide()
 return progress
end
function A.RegisterCatalogProgressWidget()
 if A.RegisterBidItemWidgets then A.RegisterBidItemWidgets() end
 local gui=LibStub and LibStub('AceGUI-3.0',true)
 if not gui or gui:GetWidgetVersion('MortoizeGuildDKPProgress') then return end
 gui:RegisterWidgetType('MortoizeGuildDKPProgress',function()
  local widget=gui:Create('Label')
  local acquire,release=widget.OnAcquire,widget.OnRelease
  widget.type='MortoizeGuildDKPProgress'
  widget.OnAcquire=function(self)
   if acquire then acquire(self) end
   A.catalogProgressHost=self.frame;self:SetHeight(26)
   self.label:Hide();progressBar():Show()
  end
  widget.OnRelease=function(self)
   if A.catalogProgressHost==self.frame then A.catalogProgressHost=nil;if progress then progress:Hide() end end
   if release then release(self) end
  end
  widget.SetText=function(self) self.label:Hide();self:SetHeight(26);progressBar():Show() end
  widget.OnWidthSet=function(self) self:SetHeight(26) end
  widget.SetFont=function() end
  widget.SetFontObject=function() end
  return widget
 end,1)
end
function A.InvalidateCatalogScan() scan=nil;dirty=true end
local function scanKey()
 local p=prefs();local gl=E.GearLens;local c=gl and gl.context
 return table.concat({p.catalog or 'Merfin',p.bidderRaid or 'ICC','ALL',scope(),
  p.osProfile or 'NONE',c and c.revision or 0,p.bidderLootKind or 'GEAR'},'/')
end
local function rowLabel(row)
 return A.Label(row.item)..(row.modes and ' ['..table.concat(row.modes,' / ')..']' or '')
end
local function listValues()
 local values=scan and (prefs().bidderLootKind=='OTHER' and scan.otherValues or scan.values)or {};local out={}
 for id,text in pairs(values)do local saved=prefs().wishlist[id];if not saved or not(saved.MS or saved.OS)then out[id]=text end end
 return out
end
local function addOther(state,row)
 if not A.IsOtherRaidLoot(row.item) then return false end
 if not state.otherValues[row.item] then state.otherCount=state.otherCount+1 end
 state.otherValues[row.item]=rowLabel(row)..' · token / alapanyag / egyéb'
 return true
end
local function upgradeOrder()
 local order={}
 local names={}
 if not scan then return order end
 for id in pairs(listValues()) do order[#order+1]=id;names[id]=GetItemInfo(id) or tostring(id) end
 table.sort(order,function(a,b)
  local x,y=scan.upgrades[a],scan.upgrades[b]
  local xp,yp=x and x.pct or -math.huge,y and y.pct or -math.huge
  if xp~=yp then return xp>yp end
  local xd,yd=x and x.delta or 0,y and y.delta or 0
  if xd~=yd then return xd>yd end
  local xn,yn=names[a],names[b]
  if xn~=yn then return xn<yn end
  return a<b
 end)
 return order
end
local function finishSelection(state)
 if not A.bidderWatchEditing and not listValues()[item()] then
  A.bidderSelectedItem=upgradeOrder()[1];draft=nil;selection=nil
 end
end
local function ensureScan()
 if scan and scan.key==scanKey() then return end
 if A.CancelCatalogBidJobs then A.CancelCatalogBidJobs() end
 local f=progressBar();f:SetMinMaxValues(0,1);f:SetValue(0)
 f.text:SetText(__m('Lootlista betöltése…'));f:Show();f:Raise()
 local ok,rows=pcall(catalogRows)
 A.catalogSourceError=not ok and tostring(rows) or nil
 scan={key=scanKey(),spec=scope(),rows=ok and type(rows)=='table' and rows or {},pending={},next=1,done=0,ready=0,values={},otherValues={},otherCount=0,upgrades={},reasons={},started=GetTime()}
 -- Cached rows are ready immediately; no new provider/item/GLS work on a hit.
 for _,row in ipairs(scan.rows) do
  local other=addOther(scan,row)
  local result,why
  if other then why='NOT_EQUIPMENT'
  elseif prefs().bidderLootKind=='OTHER' then
   why=A.IsOtherRaidLoot(row.item)==false and 'GEAR' or 'DATA'
  else result,why=A.BidUpgrade(row.item,scan.spec,true) end
  if result or why~='PENDING' and why~='DATA' then
   scan.done=scan.done+1;scan.completed=scan.completed or {};scan.completed[row.item]=true
   if result and result.good then
    scan.upgrades[row.item]=result;scan.ready=scan.ready+1;scan.values[row.item]=rowLabel(row)..' · GLS '..(result.label or 'jobb')
    if not item() then A.bidderSelectedItem=row.item end
   end
  end
 end
 dirty=true
end
function A.StartCatalogScan()
 A.RegisterCatalogProgressWidget()
 requested=true;watchUntil=GetTime()+30
 ensureScan()
end
local function finishRow(state,row,result,why,detail)
 state.done=state.done+1
 addOther(state,row)
 if result and result.good then
  state.upgrades[row.item]=result
  state.ready=state.ready+1
  state.values[row.item]=rowLabel(row)..' · GLS '..(result.label or 'jobb')
  if not item() then A.bidderSelectedItem=row.item end
 else
  state.reasons[why or 'NOT_UPGRADE']=(state.reasons[why or 'NOT_UPGRADE'] or 0)+1
  local label=({OWNED='már megvan',INELIGIBLE='másik profilhoz',NOT_EQUIPMENT='nem felszerelés',TIER='tier kikapcsolva',PROFILE='válassz OS profilt',NOT_UPGRADE='nem jobb',MISSING='itemadat lekérés alatt'})[why] or 'GLS számítás'
  if state.spec=='MS' and detail and detail.pct then label=string.format('GLS %+.1f%%',detail.pct) end
  state.values[row.item]=nil
 end
 dirty=true
end
function A.StepCatalogScan()
 if not scan or scan.key~=scanKey() then
  if not requested or GetTime()>watchUntil then requested=nil;if progress then progress:Hide() end;return end
  ensureScan()
 end
 local state=scan;local now=GetTime()
 if #state.rows==0 and now-state.started<30 then
  if not state.sourceAt or now-state.sourceAt>=1 then
   state.sourceAt=now
   local ok,rows=pcall(catalogRows)
   if ok and type(rows)=='table' then
    state.rows=rows;A.catalogSourceError=nil
    dirty=true
   else A.catalogSourceError=tostring(rows) end
  end
  if #state.rows==0 then
   local f=progressBar();f:SetMinMaxValues(0,1);f:SetValue(0)
   f.text:SetText(A.catalogSourceError and __m('Lootforrás-hiba · részletek a panelen') or __m('Lootforrás betöltése · ')..(prefs().catalog or __m('Merfin')));f:Show();return
  end
 end
 if state.done==#state.rows and #state.rows>0 and not state.finished then state.finished=now end
 if state.finished then
  finishSelection(state)
  A.bidderListReady,A.bidderListPending,A.bidderListTotal=state.ready,0,#state.rows
  local f=progressBar();f:SetMinMaxValues(0,math.max(1,#state.rows));f:SetValue(state.done)
  f.text:SetText(__m('Kész · ')..state.done..' / '..#state.rows..' · 100% · '..state.ready..__m(' upgrade · ')..state.otherCount..__m(' egyéb'));f:Show()
  return
 end
 local active=0;for _ in pairs(state.pending) do active=active+1 end
 while active<16 and state.next<=#state.rows do
  local row=state.rows[state.next];state.next=state.next+1
  if not (state.completed and state.completed[row.item]) then
   state.pending[row.item]={row=row,at=now};active=active+1
  end
 end
 for id,work in pairs(state.pending) do
  local result,why,detail
  if addOther(state,work.row) then why='NOT_EQUIPMENT'
  elseif prefs().bidderLootKind=='OTHER' then
   if A.IsOtherRaidLoot(id)==false then why='GEAR' else A.RequestBidItem(id);why='DATA' end
  else result,why,detail=A.BidUpgrade(id,state.spec,false,'CATALOG') end
  if result or (why~='PENDING' and why~='DATA') or why=='DATA' and now-work.at>30 then
   finishRow(state,work.row,result,(why=='DATA' or why=='PENDING') and 'MISSING' or why,detail)
   state.pending[id]=nil
  end
 end
 A.bidderListReady,A.bidderListPending,A.bidderListTotal=state.ready,#state.rows-state.done,#state.rows
 A.bidderListReasons=state.reasons
 local f=progressBar();f:SetMinMaxValues(0,math.max(1,#state.rows));f:SetValue(state.done)
 if state.done==#state.rows then state.finished=now;finishSelection(state) end
 f.text:SetText((state.finished and __m('Kész · ') or __m('Loot / GLS · '))..state.done..' / '..#state.rows..' · '..math.floor(100*state.done/math.max(1,#state.rows))..'% · '..state.ready..__m(' upgrade · ')..state.otherCount..__m(' egyéb'))
 if #state.rows==0 then f.text:SetText(__m('Nincs lootadat ehhez a raidhez / nehézséghez.')) end
 f:Show()
end
local function upgradeList()
 A.StartCatalogScan()
 A.StepCatalogScan()
 if scan and not item() then for id in pairs(listValues()) do A.bidderSelectedItem=id;break end end
 return listValues()
end
function A.NotifyBidderConfiguration(immediate)
 if immediate then notify() else dirty=true end
end
function A.PollBidderConfiguration()
 A.StepCatalogScan()
 local now=GetTime()
 if A.BidderUIBusy and A.BidderUIBusy() then watchUntil=now+30;return end
 if dirty and now<=watchUntil and now>=nextNotify then dirty=false;nextNotify=now+1.5;notify() end
end
function A.BidderConfiguration()
 A.RegisterCatalogProgressWidget()
 local defaults=A.BidderSettingsOptions()
 defaults.args.recommendation={type='range',name=function() return __m('A nettó DKP 80%-a ennél az upgrade %-nál') end,order=20,
  min=1,max=100,step=1,get=function() return prefs().bidRecommendationPct or 20 end,
  set=function(_,v) prefs().bidRecommendationPct=v end,
  desc=function() return __m('MAX-javaslat alapja a nettó DKP, nem az alap MAX. Nem BiS: arányos upgrade, legfeljebb 80% nettó. Alap: 5% upgrade = 20% nettó, 20% = 80% nettó. GearLens BiS: 100%, ALL-IN. Külön alkalmazandó.') end}
 defaults.inline=nil;defaults.name='Alapértékek és profil';defaults.order=1
 local args={
  defaults=defaults,
  bar=A.BidBarOptions(),
  loot={type='group',name=function() return __m('Raid és upgrade-lista') end,order=2,args={
   provider={type='select',name=function() return __m('Lootforrás') end,order=1,values={Merfin='Merfin AtlasLoot',Atlas='AtlasLoot'},
    get=function() return prefs().catalog end,set=function(_,v) prefs().catalog=v;scans={};notify() end},
   tiers={type='multiselect',name=function() return __m('Engedélyezett raid tierek') end,order=2,
    values={[7]='T7',[8]='T8',[9]='T9',[10]='T10'},
    get=function(_,k) return prefs().tiers[k] end,
    set=function(_,k,v) prefs().tiers[k]=v;A.InvalidateBidder();notify() end},
   raid={type='select',name=function() return __m('Raid') end,order=3,values=raidNames,sorting=A.Raids,
    get=function() A.StartCatalogScan();return prefs().bidderRaid or 'ICC' end,
    set=function(_,v) prefs().bidderRaid=v;scans={};notify() end},
   spec={type='select',name=function() return __m('Értékelt felszerelés') end,order=5,values={MS='MS – jelenlegi GearLens profil',OS='OS – választott profil és táskás alternatívák'},
    get=scope,set=function(_,v) prefs().bidderEditSpec=v;draft=nil;notify() end},
   progress={type='description',name=function() return __m('Loot / GLS feldolgozás') end,order=6,width='full',dialogControl='MortoizeGuildDKPProgress'},
   kind={type='select',name=function() return __m('Loot típusa') end,order=4.5,width='full',values={GEAR='Felszerelés – csak GLS upgrade',OTHER='Token, alapanyag, vér és egyéb raidloot'},get=function() return prefs().bidderLootKind or 'GEAR' end,set=function(_,v) prefs().bidderLootKind=v;A.bidderSelectedItem=nil;draft=nil;selection=nil;A.bidderWatchEditing=false;notify() end},
   item={type='select',sorting=upgradeOrder,name=function() return prefs().bidderLootKind=='OTHER' and 'Egyéb raidloot – válassz tárgyat' or 'Upgrade-ek – legnagyobb javulás elöl' end,order=7,width='full',values=upgradeList,dialogControl='MortoizeGuildDKPItemSelect',itemControl='MortoizeGuildDKPItem',
    get=function() return item() end,set=function(_,v) selectItem(v) end},
   refresh={type='execute',name=function() return __m('Lootforrás újraolvasása') end,order=8,func=function()
    if A.InvalidateRaidCatalog then A.InvalidateRaidCatalog(prefs().catalog,prefs().bidderRaid or 'ICC') end
    scans={};scan=nil;upgradeList();notify()
   end},
   hint={type='description',order=9,name=function() return __m('Felszerelésnél csak a még nem birtokolt GLS upgrade-ek. A Loot típusa választóban külön token, vér, alapanyag és más raidloot is beállítható GLS nélkül, ismételt példányokra is. Minden 10/25 NM/HC loot együtt. Válassz tárgyat -> MAX -> Mentés. MIN/STEP alapból 10/10; az ajánlás külön gombbal alkalmazható.') end},
   sourceError={type='description',order=9.1,
    hidden=function() return not A.catalogSourceError end,
    name=function() return 'Lootforrás-hiba: '..tostring(A.catalogSourceError or '') end},
  }},
  rules={type='group',name=function() return __m('Itemszabályok') end,order=3,args={
   spec={type='select',name=function() return __m('Szabály típusa') end,order=1,values={MS='MS',OS='OS'},get=scope,
    set=function(_,v) prefs().bidderEditSpec=v;draft=nil;selection=nil;notify() end},
   saved={type='select',hidden=true,name=function() return __m('Korábban beállított tárgy') end,order=2,width='full',values=function()
    local values={}
    for id,rules in pairs(prefs().wishlist) do if rules[scope()] then values[id]=A.Label(id)..' · '..scope() end end
    return values
   end,get=function() return item() end,set=function(_,v) selectItem(v) end},
   id={type='input',hidden=true,name=function() return __m('Itemlink vagy item ID') end,order=3,width='full',
    desc=function() return __m('A raidlistából is kijelölhető. Ismeretlen ID-re mentett terv nem kerüli meg a raid/GLS/birtoklás ellenőrzését.') end,
    get=function() return item() and tostring(item()) or '' end,
    set=function(_,v) local id=A.ItemID(v);if id then selectItem(id) else A.Message('Érvényes itemlink vagy ID szükséges.') end end},
   title={type='description',dialogControl='MortoizeGuildDKPItemLink',order=4,name=function() return item() and A.Label(item())..' · '..scope() or 'Válassz egy tárgyat a raidlistából vagy adj meg item ID-t.' end},
   auto={type='toggle',name=function() return __m('Automatikus licit erre a tárgyra') end,order=8,width='full',
    disabled=function() return not item() end,
    get=function() local r=current();return r and r.auto or false end,
    set=function(_,v) current().auto=v end},
   save={type='execute',name=function() return __m('Figyelés mentése') end,order=9,disabled=function() return not item() end,func=save},
   remove={type='execute',name=function() return __m('Az adott MS/OS szabály törlése') end,order=10,disabled=function() return not item() end,
    func=function()
     local id,spec=item(),scope();A.RemoveBidWatch(id,spec)
     draft=nil;selection=nil;notify()
    end},
   summary={type='description',order=11,hidden=true,name=function() return __m('Az Automatikus indulás külön MS és OS engedély. Kikapcsolva a mentett összegek betöltődnek a lootcsíkba, de csak az Indítás küld licitet. Minden ajánlatot korlátoz a nettó DKP-egyenleg is.') end},
  }},
  controls={type='group',name=function() return __m('Licit és saját napló') end,order=4,args={
   open={type='execute',name=function() return __m('Licitcsík megnyitása') end,order=1,func=function() A.OpenPlayer() end},
   lists={type='execute',name=function() return __m('AtlasLoot / Merfin kedvenclista csatlakoztatása') end,order=2,func=function() A.OpenLists() end},
   dkp={type='execute',name=function() return __m('Saját DKP-levonások') end,order=3,func=function() A.OpenHistory('DKP') end},
   help={type='description',order=4,name=function() return __m('Szabály nélkül 10/100/10 és kézi Indítás. Plafonnál megállás után emelhető a MAX. Szünet után folytatható; a Passz az eredeti GuildDKP-ban végleges. Raidbelépéskor helyi RW jelez hiányzó itemkonfigurációnál.') end},
  }},
 }

 args.watches={type='group',name=function() return __m('Mentett figyelések (MS/OS)') end,order=3,args={
  legend={type='description',order=1.5,width='full',name=function() return __m('Egy sor = egy tárgy. MS és OS: MIN / MAX / STEP. Jelölőnégyzet: automatikus licit; Szerk.: az adott spec szabálya.') end},
  visible={type='toggle',name=function() return __m('Figyelési adatpanel mutatása') end,order=1,width='full',
   get=function() return prefs().showBidWatches~=false end,
   set=function(_,v) prefs().showBidWatches=v;notify() end},
  rows={type='group',name=function() return __m('Mentett szabályok') end,order=2,inline=true,
   hidden=function() return prefs().showBidWatches==false end,args=A.BidWatchOptions(function(id,spec)
    A.OpenInlineWatch(id,spec)
   end)}
 }}
 args.rules.args.recommend={type='description',order=6.1,width='full',name=function()
  if not item() then return '' end
  local amount,why=A.SuggestBidMax(item(),scope(),current())
  return amount and ('Ajánlott MAX: '..amount..' DKP · '..why) or ('MAX-javaslat: '..why)
 end}
 args.rules.args.apply={type='execute',name=function() return __m('Ajánlott MAX használata') end,order=6.2,
  disabled=function() return not item() or not A.SuggestBidMax(item(),scope(),current()) end,
  func=function() local amount=A.SuggestBidMax(item(),scope(),current());if amount then current().max=math.max(current().min,amount);notify() end end}
 args.loot.name='Raid és itemszabályok'
 args.rules.inline=true;args.rules.order=10;args.rules.name='|cffd7b56dFigyelés beállítása · külön mentendő MS/OS szabály|r'
 args.rules.args.spec=nil
 args.loot.args.editor=args.rules;args.rules=nil
 args.controls=nil
 for n,key in ipairs({'min','max','step'}) do
  local field=key
  args.loot.args.editor.args[field]={type='input',name=({min='Minimum DKP',max='Maximum DKP',step='Emelés (STEP)'})[field],order=({min=7,max=6,step=7.1})[field],width=0.8,
   disabled=function() return not item() end,
   get=function() local r=current();return r and tostring(r[field]) or '' end,
   set=function(_,v)
    local r=current();local n=A.Number(v,1)
    if r and n then r[field]=n elseif r then A.Message('Pozitív egész DKP-összeg szükséges.') end
   end}
 end
 -- Explicit full-width row groups keep inputs, recommendation and actions apart.
 local loot=args.loot.args
 loot.provider.order=1;loot.provider.width=1.2
 loot.raid.order=2;loot.raid.width=1.2
 loot.spec.order=3;loot.spec.width=1.8
 loot.spec.values={MS='MS – aktív GearLens profil',OS='OS – választott profil + táskák'}
 loot.tiers.order=4
 local editor=loot.editor.args
 editor.title.width='full';editor.title.order=1
 editor.title.name=function() return item() and A.Label(item())..' · '..scope() or 'Válassz egy upgrade-et a fenti listából vagy nyiss meg egy mentett figyelést.' end
 editor.amounts={type='group',name=function() return __m('DKP összegek') end,order=2,inline=true,args={}}
 for i,key in ipairs({'min','max','step'}) do
  local field=editor[key];field.order=i;field.width=1
  editor.amounts.args[key]=field;editor[key]=nil
 end
 editor.recommendation={type='group',name=function() return __m('MAX-javaslat') end,order=3,inline=true,
  args={value=editor.recommend,apply=editor.apply}}
 editor.recommend.order=1;editor.apply.order=2;editor.apply.width=1.3
 editor.recommend=nil;editor.apply=nil
 editor.auto.order=4
 editor.actions={type='group',name=function() return __m('Figyelés kezelése') end,order=5,inline=true,
  args={save=editor.save,remove=editor.remove}}
 editor.save.order=1;editor.save.width=1.3
 editor.remove.order=2;editor.remove.width=1.3;editor.remove.name='MS/OS figyelés törlése'
 editor.save=nil;editor.remove=nil
 return {type='group',name=function() return __m('Licitáló') end,order=1,childGroups='tree',args=args}
end
function A.OpenBidderOptions()
 if E.ToggleOptionsUI then E:ToggleOptionsUI('mortoizeGuildDKP,bidder,loot')
 else A.Message('/ec -> Mortoize GuildDKP -> Licitáló -> Raid és itemszabályok') end
end
