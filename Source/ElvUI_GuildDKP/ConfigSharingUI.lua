-- Select only at the native constructor boundary; base retains its semantic kind.
local function MortoizeNativeWidget(gui,kind)
 if gui and gui.GetWidgetVersion and gui:GetWidgetVersion(kind..'-ElvUI')then return kind..'-ElvUI'end
 return kind
end
local function __m(value) local L=_G["ElvUI_GuildDKP_DocumentationLocale"];return L and L:Source(value)or value end
local _,A=...
local T=A.Text
local labels={raid={'Raid','Raid'},loot={'Loot','Loot'},consumables={'Consumable','Consumable'},roles={'Szerepbónusz','Role bonus'},dkp={'DKP','DKP'}}
local function label(kind)local r=labels[kind];return r and T(r[1],r[2])or kind end
function A.ConfigError(code)
 local words={INVALID_CONFIG={'Érvénytelen vagy nem támogatott konfiguráció.','Invalid or unsupported configuration.'},CONFIG_SCHEMA={'Nem támogatott konfigurációformátum vagy verzió.','Unsupported configuration format or version.'},CONFIG_SIZE={'A konfiguráció túllépi a méretkorlátot.','Configuration exceeds the size limit.'},CONFIG_CHECKSUM={'A konfigurációkód sérült vagy hiányos.','Configuration code is damaged or incomplete.'},CONFIG_CONFLICT={'Az előnézet óta változtak a sablonok. Készíts új előnézetet.','Profiles changed since the preview. Create a new preview.'},CONFIG_SELECTION={'Válassz legalább egy mentett sablont.','Select at least one saved profile.'},CONFIG_NO_GUILD={'A guildes megosztáshoz guildtagság és elérhető addonkommunikáció szükséges.','Guild sharing requires guild membership and addon communication.'},CONFIG_RATE={'A következő ajánlat előtt várj legalább 10 másodpercet.','Wait at least 10 seconds before another offer.'},CONFIG_EXPIRED={'Az ajánlat már nem érhető el.','This offer is no longer available.'},CONFIG_TIMEOUT={'Az átvitel lejárt; újra lekérhető.','Transfer timed out; request it again.'},CONFIG_CANCELLED={'Az átvitel megszakadt.','Transfer cancelled.'},INVALID_STAGES={'Egyedi, nemnegatív egész minimumokat és DKP-értékeket adj meg.','Enter unique non-negative integer minima and DKP amounts.'}}
 local r=words[code];return r and T(r[1],r[2])or A.ProfileError(code)
end
local function ui()
 if not A.configSharingUI then
  local selected=A.SelectedProfile('raid');A.configSharingUI={selected={},links=true,input='',output='',guildKind='raid',guildSelections={raid=selected and selected.id},guildLinks=true}
  if selected then A.configSharingUI.selected['raid/'..selected.id]=true end
 end;return A.configSharingUI
end
local function refresh()A.profileOptionsDirty=true;A.NotifyBidderConfiguration(true)end
local function title(hu,en)return function()return T(hu,en)end end
local function description(order,fn)return {type='description',order=order,width='full',name=fn}end
local function run(hu,en,order,fn)
 return {type='execute',order=order,width='full',name=title(hu,en),func=function()
  A.CommitProfileInputs();local ok,e=fn();ui().error=not ok and A.ConfigError(e)or nil;refresh()
 end}
end
local function choices(kind)
 local out={};for id,p in pairs(A.Profiles(kind))do out[id]=p.name end;return out
end
local function guildProfile()
 local x=ui();local kind=x.guildKind
 if not labels[kind]then return end
 local id=x.guildSelections and x.guildSelections[kind];local p=id and A.Profiles(kind)[id]
 return p,kind,id
end
function A.GuildConfigExport()
 local p,kind,id=guildProfile();if not p then return nil,'CONFIG_SELECTION'end
 -- Build from the selected saved definition each time. The offline Export
 -- page's output may describe an entirely different or older selection.
 local code,e,bundle=A.ExportConfig({{kind=kind,id=id}},ui().guildLinks)
 return code,e,bundle,p.name
end
local function configText(hu,en,order,get,set,readonly)
 return {type='input',dialogControl='MortoizeGuildDKPConfigText',multiline=6,order=order,width='full',name=title(hu,en),get=get,set=function(_,v)set(v)end,arg={configText=set,readonly=readonly,value=get}}
end
function A.RegisterConfigTextWidget()
 local gui=LibStub and LibStub('AceGUI-3.0',true);if not gui or gui:GetWidgetVersion('MortoizeGuildDKPConfigText')then return end
 gui:RegisterWidgetType('MortoizeGuildDKPConfigText',function()
  local w=gui:Create(MortoizeNativeWidget(gui,'MultiLineEditBox'));w.type='MortoizeGuildDKPConfigText'
  local acquire,release=w.OnAcquire,w.OnRelease
  w.OnAcquire=function(self)
   acquire(self)
   -- Keep the border on the fixed viewport, never on the tall scroll child.
   local surface=self.scrollBG or select(2,self.frame:GetChildren())
   if surface and surface.SetTemplate and not surface.template then surface:SetTemplate('Default')end
   A.StyleControl(self.editBox,'edit',surface);A.StyleFont(self.label);self:SetMaxLetters(A.ConfigLimits.encoded);self:DisableButton(true)
   self:SetCallback('OnTextChanged',function(widget,_,value)
    local arg=widget.userdata and widget.userdata.option and widget.userdata.option.arg
    if arg then if arg.readonly then widget:SetText(arg.value())elseif arg.configText then arg.configText(value)end end
    widget:DisableButton(true)
   end)
  end
  w.OnRelease=function(self)self:ClearFocus();if release then release(self)end end
  return w
 end,1)
end
function A.ConfigSharingOptions()
 A.RegisterConfigTextWidget();local x=ui()
 local export={note=description(1,function()return T('Csak mentett sablonok és kapcsolataik. Pénzügyi és személyes adatok nem kerülnek a csomagba.','Saved profiles and links only. Financial and personal data are not included.')end),
  links={type='toggle',name=title('Kapcsolt sablonokkal együtt','Include linked profiles'),width='full',order=2,get=function()return ui().links end,set=function(_,v)ui().links=v end}}
 for n,kind in ipairs(A.ProfileKinds)do local k=kind;local args={};local ids={};for id in pairs(A.Profiles(k))do ids[#ids+1]=id end;table.sort(ids)
  for index,id in ipairs(ids)do local key=k..'/'..id;local profile=A.Profiles(k)[id]
   args['p'..index]={type='toggle',name=profile.name,order=index,width='full',get=function()return ui().selected[key]==true end,set=function(_,v)ui().selected[key]=v or nil end}
  end
  export[k]={type='group',name=label(k),order=2+n,inline=true,args=args}
 end
 export.generate=run('Exportkód készítése','Generate export code',10,function()
  local selected={};for _,kind in ipairs(A.ProfileKinds)do local ids={};for id in pairs(A.Profiles(kind))do if ui().selected[kind..'/'..id]then ids[#ids+1]=id end end;table.sort(ids);for _,id in ipairs(ids)do selected[#selected+1]={kind=kind,id=id}end end
  local code,e,b=A.ExportConfig(selected,ui().links);if not code then return nil,e end;ui().output=code;ui().exportCount=#b.profiles;return true
 end)
 export.code=configText('Másolható konfigurációkód','Copyable configuration code',11,function()return ui().output end,function()end,true)
 export.count=description(12,function()return ui().exportCount and T('Sablonok száma: ','Profiles: ')..ui().exportCount or ''end)
 local import={code=configText('Konfigurációkód beillesztése','Paste configuration code',1,function()return ui().input end,function(v)ui().input=v;if A.configImport and A.configImport.code~=v then A.configImport=nil end end),
  preview=run('Import előnézete','Preview import',2,function()return A.StageConfigImport(ui().input)end),
  note=description(3,function()return T('Alapból új másolat készül. A csere kézi célválasztást igényel; a futó raid és a mentetlen vázlatok megmaradnak.','New copies are created by default. Replacement requires an explicit target; running raids and unsaved drafts are preserved.')end)}
 local plan=A.configImport
 if plan then
  for index,record in ipairs(plan.bundle.profiles)do local r=record;local args={
   mode={type='select',name=title('Import módja','Import action'),order=1,width='full',values={COPY=T('Új másolat','New copy'),REPLACE=T('Kijelölt helyi sablon cseréje','Replace selected local profile'),USE=T('Meglévő helyi sablon használata','Use existing local profile')},get=function()return plan.choices[r.key].mode end,set=function(_,mode)plan.choices[r.key]={mode=mode};refresh()end},
   target={type='select',name=title('Helyi cél-sablon','Local target profile'),order=2,width='full',hidden=function()return plan.choices[r.key].mode=='COPY'end,values=function()return choices(r.kind)end,get=function()return plan.choices[r.key].id end,set=function(_,id)A.SetConfigImportChoice(r.key,plan.choices[r.key].mode,id);refresh()end},
   diff=description(8,function()
    local c=plan.choices[r.key];local previous=c.id and A.Profiles(r.kind)[c.id]
    local before=previous and A.ConfigProfile(r.kind,previous)
    return c.mode=='USE'and T('A helyi értékek változatlanul maradnak.','Local values remain unchanged.')or A.ConfigChanges(before,r.profile)
   end),
   references=description(9,function()local id=plan.choices[r.key].id;if not id or plan.choices[r.key].mode~='REPLACE'then return ''end;local lines={};for _,v in ipairs(A.ProfileReferences(r.kind,id))do lines[#lines+1]=v.name end;return #lines>0 and T('Érintett raid sablonok: ','Affected raid profiles: ')..table.concat(lines,', ')or ''end)}
   for kind,ref in pairs(r.refs or {})do if type(ref)=='table'then local k,externalName=kind,ref.name
    args['bind'..k]={type='select',name=function()return label(k)..' · '..externalName end,order=3+#k/20,width='full',values=function()return choices(k)end,get=function()return plan.bindings[r.key]and plan.bindings[r.key][k]end,set=function(_,id)plan.bindings[r.key]=plan.bindings[r.key]or {};plan.bindings[r.key][k]=id;refresh()end}
   end end
   import['record'..index]={type='group',name=label(r.kind)..' · '..r.profile.name,inline=true,order=4+index/1000,args=args}
  end
  import.validation=description(10,function()local result,e=A.ConfigImportPreview();return result and T('Az összeállítás érvényes. Módosított sablonok: ','Composition is valid. Changed profiles: ')..#result.changes or A.ConfigError(e)end)
  import.apply=run('Importálás az előnézet szerint','Import as previewed',11,A.ApplyConfigImport)
  import.cancel=run('Előnézet bezárása','Close preview',11.5,function()A.configImport=nil;return true end)
  import.source=description(3.5,function()return plan.sender and T('Feladó: ','Sender: ')..plan.sender..' · '..plan.title or ''end)
 end
 import.undo=run('Legutóbbi sablonimport visszavonása','Undo last profile import',12,A.UndoConfigImport);import.undo.disabled=function()return not A.Prefs().configUndo end
 local guild={note=description(1,function()return T('Válassz mentett sablont ezen az oldalon. A csomag neve automatikusan a sablon neve; előzetes export nem szükséges. A fogadó kérésére töltődik le, és csak kézi import változtat beállítást.','Select a saved profile here. The package uses its name automatically; no prior export is needed. Download requires a receiver request, and only manual import changes settings.')end),
  kind={type='select',name=title('Sablon típusa','Profile type'),width='full',order=2,values=function()local values={};for _,kind in ipairs(A.ProfileKinds)do values[kind]=label(kind)end;return values end,
   get=function()return ui().guildKind end,set=function(_,kind)
    if not labels[kind]then return end
    local x=ui();x.guildKind=kind;x.guildSelections=x.guildSelections or {}
    if not A.Profiles(kind)[x.guildSelections[kind]or '']then local p=A.SelectedProfile(kind);x.guildSelections[kind]=p and p.id end
    x.error=nil;refresh()
   end},
  profile={type='select',name=title('Megosztandó mentett sablon','Saved profile to share'),width='full',order=2.1,values=function()return choices(ui().guildKind)end,
   get=function()local x=ui();return x.guildSelections and x.guildSelections[x.guildKind]end,
   set=function(_,id)local x=ui();x.guildSelections=x.guildSelections or {};x.guildSelections[x.guildKind]=id;x.error=nil;refresh()end,
   disabled=function()return next(A.Profiles(ui().guildKind))==nil end},
  links={type='toggle',name=title('Kapcsolt sablonokkal együtt','Include linked profiles'),width='full',order=2.2,hidden=function()return ui().guildKind~='raid'end,
   get=function()return ui().guildLinks end,set=function(_,v)ui().guildLinks=v;ui().error=nil;refresh()end},
  contents=description(2.3,function()
   local code,e,bundle,name=A.GuildConfigExport();if not code then return A.ConfigError(e)end
   local lines={T('Csomag: ','Package: ')..name..' · '..#bundle.profiles..T(' sablon',' profiles')}
   for _,r in ipairs(bundle.profiles)do lines[#lines+1]=label(r.kind)..' · '..r.profile.name end
   if ui().guildKind=='raid'and not ui().guildLinks then lines[#lines+1]=T('A kapcsolt sablonokat a fogadó importáláskor választja ki.','The recipient selects linked profiles during import.')end
   return table.concat(lines,'\n')
  end),
  offer=run('A kiválasztott sablon felkínálása a guildnek','Offer selected profile to the guild',3,function()
   local code,e,_,name=A.GuildConfigExport();if not code then return nil,e end
   return A.OfferConfig(code,name)
  end),
  refresh=run('Beérkezett ajánlatok frissítése','Refresh received offers',4,function()return true end)}
 guild.offer.disabled=function()return A.GuildConfigExport()==nil end
 local s=A.ConfigTransferState();local keys={};for key in pairs(s.offers)do keys[#keys+1]=key end;table.sort(keys)
 for index,key in ipairs(keys)do local offer=s.offers[key];local k=key;local words={OFFERED={'Elérhető','Available'},RECEIVING={'Letöltés','Downloading'},READY={'Előnézetre kész','Ready for preview'},FAILED={'Sikertelen','Failed'}}
  guild['offer'..index]={type='group',name=offer.title..' · '..offer.sender,inline=true,order=5+index/100,args={
   status=description(1,function()local word=words[offer.status]or words.OFFERED;return T(word[1],word[2])..' · '..offer.count..T(' sablon',' profiles')..(offer.error and '\n'..A.ConfigError(offer.error)or '')end),
   request=run('Lekérés','Request',2,function()return A.RequestConfigOffer(k)end),
   preview=run('Előnézet az Import lapon','Preview on the Import page',3,function()if not offer.code then return nil,'BUSY'end;ui().input=offer.code;local p,e=A.StageConfigImport(offer.code);if p then p.sender=offer.sender;p.title=offer.title end;return p,e end),
   cancel=run('Letöltés megszakítása','Cancel download',4,function()return A.CancelConfigRequest(k)end)}}
 end
 for id,offer in pairs(s.own)do local own=id;guild['withdraw'..id]=run(T('Ajánlat visszavonása: ','Withdraw offer: ')..offer.title,T('Ajánlat visszavonása: ','Withdraw offer: ')..offer.title,8,function()return A.WithdrawConfigOffer(own)end)end
 local status=description(0,function()return ui().error or ''end)
 export.status=status;import.status=status;guild.status=status
 return {type='group',name=title('Sablonok megosztása','Share profiles'),order=3.5,childGroups='tree',args={
  overview=description(1,function()return T('Közös megosztás mind az öt sablontípushoz. Az Export faágon másolható kód készül. A Guild faágon közvetlenül választhatsz mentett sablont megosztáshoz. Az Import faágon előnézet és kézi jóváhagyás után alkalmazható; a fogadás önmagában nem változtat beállítást.','Shared tools for all five profile types. Export produces a copyable code. Guild lets you select a saved profile directly for sharing. Import requires a preview and explicit approval; receiving alone never changes settings.')end),
  status=status,
  export={type='group',name=function() return __m('Export') end,order=1,args=export},import={type='group',name=function() return __m('Import') end,order=2,args=import},guild={type='group',name=function() return __m('Guild') end,order=3,args=guild}}}
end
