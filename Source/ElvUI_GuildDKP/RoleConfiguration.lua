local function __m(value) local L=_G["ElvUI_GuildDKP_DocumentationLocale"];return L and L:Source(value)or value end
local _,A=...
local E=ElvUI[1]
local T=A.Text
local state={reason='',characters='',amount='',mode='NM',boss='',consumable=40211,search='',stages='0=0\n11=10\n21=20',format='OWN',backup='',request='',snapshot='',operation='',mergeSource='',mergeTarget='',clearFlag=false}
A.AdminForm=state
local function notify()if A.NotifyBidderConfiguration then A.NotifyBidderConfiguration(true) end end
local function report(value,err)if not value then A.Message(A.FinanceError(err)) end;notify();return value end
local function name(hu,en)return function()return T(hu,en)end end
local function group(hu,en,order,args)return {type='group',name=name(hu,en),order=order,args=args,childGroups='tab'} end
local function desc(hu,en,order)return {type='description',name=name(hu,en),order=order,width='full',fontSize='medium'}end
local function run(hu,en,order,fn,disabled)return {type='execute',name=name(hu,en),order=order,width='full',func=function()fn();notify()end,disabled=disabled}end
local function field(hu,en,order,get,set,multiline)
 return {type='input',name=name(hu,en),order=order,width='full',multiline=multiline,get=get,set=function(_,v)set(v);notify()end}
end
local function select(hu,en,order,values,get,set)
 return {type='select',name=name(hu,en),order=order,width='full',values=values,get=get,set=function(_,v)set(v);notify()end}
end
local function toggle(hu,en,order,get,set)return {type='toggle',name=name(hu,en),order=order,width='full',get=get,set=function(_,v)set(v);notify()end}end
local function form(key,hu,en,order,multi)return field(hu,en,order,function()return state[key]end,function(v)
 if state[key]~=v and(key=='amount'or key=='reason')then A.InvalidateFinanceDraft()end
 state[key]=v
end,multi)end
local function number(hu,en,order,key,get,min,max)
 return field(hu,en,order,function()return tostring(get()[key] or 0)end,function(v)local n=A.Number(v,min or 0,max or 1000000000);if n then get()[key]=n else report(nil,'INVALID_AMOUNT')end end)
end
local function selected()return A.RaidTemplateEditor()end
local function common()return selected().common end
local function mode()return selected().modes[state.mode]end
local function loot()return selected().loot end
local function roles()A.Prefs().roles=A.Prefs().roles or {};return A.Prefs().roles end
local function bonus()return A.RaidBonusPolicy(mode())end
local function chars()
 if A.SelectedFinanceCharacters then return A.SelectedFinanceCharacters()end
 local out={};for word in state.characters:gmatch('[^,%s;]+')do out[#out+1]=word end;return out
end
local function banks()
 local out={};for _,r in ipairs(A.GuildDKPSnapshot().rows)do out[r.bank]=r.name end;return out
end
local function previewText()
 local p=state.preview;if not p then return T('Készíts előnézetet.','Create a preview.')end
 local lines={p.id..' · '..#p.rows..T(' bank',' banks')}
 for _,r in ipairs(p.rows)do lines[#lines+1]=r.bank..': N '..r.beforeN..' -> '..r.net..' / B '..r.beforeB..' -> '..r.gross end
 if p.import then lines[#lines+1]=T('A régi policy és napló csak archívumként kerül át.','Legacy policies and history are imported as archives only.') end
 return table.concat(lines,'\n')
end
function A.OpenRoleSettings(section,page)
 if E.ToggleOptionsUI then E:ToggleOptionsUI('mortoizeGuildDKP,'..(section or 'raid')..(page and ','..page or '')) end
end
function A.OpenLMSettings()A.OpenRoleSettings('lootMaster','auction')end
local function templateArgs()
 local args={
  selected=select('Mentett raid sablon','Saved raid template',1,A.RaidTemplateValues,function()local t=A.SelectedRaidTemplate();return t and t.id end,function(v)A.SelectRaidTemplate(v)end),
  name=field('Sablon neve','Template name',2,function()return selected().name end,function(v)selected().name=v end),
  raid=select('Raid','Raid',3,function()local v={};for _,r in ipairs(A.Raids)do v[r]=A.EncounterDefs[r].name end;return v end,function()return selected().raid end,function(v)selected().raid=v;selected().common.successBoss=A.DefaultTargetBoss(v);selected().common.minHeroicBosses=0;state.boss=''end),
  size=select('Létszám','Raid size',4,{['10']='10',['25']='25'},function()return selected().size end,function(v)selected().size=v end),
  status={type='description',order=5,width='full',name=function()return A.RaidTemplateDirty() and T('Módosult vázlat: indítás előtt mentsd el.','Unsaved changes: save before starting.')or T('Mentett sablon; indításkor saját policy snapshot készül.','Saved template; a policy snapshot is captured at start.')end},
  save=run('Sablon mentése','Save template',6,function()report(A.SaveRaidTemplate())end),
  reload=run('Mentett változat visszatöltése','Reload saved template',7,function()A.ReloadRaidTemplate()end),
  copy=run('Másolat készítése','Duplicate template',8,function()local t=A.SelectedRaidTemplate();A.NewRaidTemplate(nil,t.id)end),
  enabled=toggle('DKP-jutalmazás engedélyezése','Enable DKP rewards',9,function()return common().enabled==true end,function(v)common().enabled=v end),
  autostart=toggle('Automatikus raidindítás a kiválasztott sablonnal','Automatically start the selected raid template',10,function()return A.Prefs().autoRaidStart==true end,function(v)A.Prefs().autoRaidStart=v end),
  autosuccess=toggle('Automatikus siker felismerhető célbossnál','Recognize target boss success automatically',11,function()return common().autoSuccess~=false end,function(v)common().autoSuccess=v end),
  target=select('Siker célboss (English)','Success target boss (English)',12,function()return A.EncounterChoices(selected().raid)end,function()return common().successBoss or A.DefaultTargetBoss(selected().raid)end,function(v)common().successBoss=v end),
  minimumHC=field('Minimum HC boss a záróbónuszhoz (0 = nincs)','Minimum Heroic bosses for completion bonus (0 = none)',12.1,function()return tostring(common().minHeroicBosses or 0)end,function(v)local def=A.EncounterDefs[selected().raid];local maximum=def.heroic and #def.bosses or 0;local n=A.Number(v,0,maximum);if n then common().minHeroicBosses=n else A.Message(T('A HC-minimum 0 és ','Heroic minimum must be between 0 and ')..maximum..T(' közötti egész szám lehet.','.'))end end),
  review=toggle('Bossjutalom előnézete kifizetés előtt','Review boss rewards before payment',13,function()return common().reviewBoss==true end,function(v)common().reviewBoss=v end),
 }
 args.offer=toggle('Sablon felajánlása raidbelépéskor','Offer matching template on raid entry',10.1,function()return A.Prefs().offerRaidStart~=false end,function(v)A.Prefs().offerRaidStart=v end)
 args.posting=select('Bossjutalmak könyvelése','Post boss rewards',14,{BOSS=T('Boss után','After each boss'),END=T('Raid végén','When raid ends'),MIXED=T('Korábban eltérő módok szerint','Preserve previous mode-specific timing')},function()return selected().modes.NM.timing==selected().modes.HC.timing and (selected().modes.NM.timing or 'BOSS')or 'MIXED'end,function(v)if v~='MIXED'then selected().modes.NM.timing=v;selected().modes.HC.timing=v end end)
 args.enabled=nil
 args.matrix={type='description',dialogControl='MortoizeGuildDKPRewardMatrix',name=function() return __m('Reward matrix') end,order=20,width='full'}
 args.matrixHint=desc('Üres bossmező: az alap bossjutalom érvényes. Normal és Heroic külön oszlop. A két fejléc-kapcsoló az adott mód jutalmazását engedélyezi.','Blank boss fields use the default boss reward. Normal and Heroic have separate columns. Header checkboxes enable rewards for their mode.',19)
 args.minimumHC.disabled=function()return not A.EncounterDefs[selected().raid].heroic end
 return args
end
function A.RLRoleOptions()
 if A.RegisterRewardWidgets then A.RegisterRewardWidgets()end
 local raid={
  info=desc('Az RL és LM lehet ugyanaz vagy két külön játékos. Az RL a pénzügyi író; aktuális Officer Note írási jog szükséges.','RL and LM may be the same or different players. RL is the finance writer and needs current Officer Note write access.',1),
  rl=select('RL / DKP-könyvelő','RL / finance writer',2,A.RaidLootMasterValues,function()return A.Name(roles().rl or A.Viewer())end,function(v)roles().rl=v end),
  lm=select('Loot Master','Loot Master',3,A.RaidLootMasterValues,function()return A.Name(roles().lm or A.NativeLootMaster() or A.Viewer())end,function(v)roles().lm=v end),
  grant=run('Kijelölt RL/LM jóváhagyása (raid controller)','Approve selected RL/LM (raid controller)',4,function()report(A.AssignRaidRoles(roles().rl or A.Viewer(),roles().lm or A.NativeLootMaster() or A.Viewer()))end),
  start=run('Raid indítása mentett sablonnal','Start raid from saved template',5,function()local t=A.SelectedRaidTemplate();local s,err=A.BeginRaidTemplate(t.id,roles());if report(s,err) then A.OpenCommandCenter('RL')end end),
  panel=run('RL vezérlő megnyitása','Open RL controls',6,function()A.OpenCommandCenter('RL')end),
  reason=form('reason','Indok','Reason',7),
  writer=select('Guild pénzügyi író raid nélkül','Guild finance writer outside raids',8,banks,function()return A.Name(A.Authority())end,function(v)report(A.AssignGuildWriter(v,state.reason))end),
  close=run('Lezárt raid nézetének bezárása','Close completed raid view',9,function()report(A.CloseCompletedRaidView())end),
  recover=run('Elveszett LM-állapot helyreállítása az RL-ből','Recover lost LM state from RL',10,function()report(A.RecoverLootMasterState(state.reason))end),
  release=run('Pénzügyi írói szerep átadása lezárt raid után','Release finance authority after a completed raid',11,function()report(A.ReleaseFinanceAuthority(state.reason))end),
 }
 raid.recover.confirm=name('Csak elveszett LM-adatnál: a nyitott licit megszakad, üres kör indítható. A kész eredmény és a pénzügyi napló megmarad.','Only for lost LM data: cancel an open auction so a fresh round can start. Completed results and finance history remain.')
 local consumables=A.ConsumableEditorOptions()
 local requests={
  reason=form('reason','Indok','Reason',1),
  request=select('Mainkötési kérelmek','Main link requests',2,function()local out={};for id,r in pairs(A.ActiveBook().linkRequests or {})do if r.state=='PENDING' or r.state=='WRITING'then out[id]=r.character..' -> '..r.bank..' · '..r.state end end;return out end,function()return state.request end,function(v)state.request=v end),
  approve=run('Kérelem jóváhagyása','Approve request',3,function()report(A.ApproveMain(state.request,state.reason))end),
  reject=run('Kérelem elutasítása','Reject request',4,function()report(A.RejectMain(state.request,state.reason))end),
  characters=select('Kapcsolt karakter','Linked character',5,function()return A.CharacterChoices(false)end,function()return state.linkCharacter end,function(v)state.linkCharacter=v end),
  unlink=run('Kijelölt karakter bankkötésének törlése','Remove selected character bank link',6,function()report(A.RemoveBankLink(state.linkCharacter,state.reason))end),
  remind=run('Mainellenőrzési emlékeztető küldése','Send bank link reminder',7,function()report(A.SendMainReminder())end),
  source=select('Összevonandó forrásbank','Source bank to merge',8,banks,function()return state.mergeSource end,function(v)state.mergeSource=v end),
  target=select('Célbank','Target bank',9,banks,function()return state.mergeTarget end,function(v)state.mergeTarget=v end),

  clear=toggle('A forrás G jelölésének megszüntetését is ellenőriztem','I reviewed removing the source G bank flag',10,function()return state.clearFlag end,function(v)state.clearFlag=v end),
  merge=run('Bankösszevonás előnézete','Preview bank merge',11,function()local p,e=A.PreviewBankMerge(state.mergeSource,state.mergeTarget,state.clearFlag);if report(p,e)then state.preview=p;A.OpenCommandCenter('FINANCE')end end),
  flagOn=run('G bankjelölő beállítása a karakter bankjára','Set G flag on character bank',12,function()report(A.SetDKPBankFlag(state.linkCharacter,true,state.reason))end),
  flagOff=run('G bankjelölő eltávolítása','Remove G bank flag',13,function()report(A.SetDKPBankFlag(state.linkCharacter,false,state.reason))end),
 }
 local finance={
  panel=run('Kézi DKP-szerkesztő','Manual DKP editor',1,function()A.OpenDKPSidekick(A.UIFrames.operations)end),
  characters=run('Karakterek kiválasztása','Select characters',2,function()A.OpenFinanceSelection(A.UIFrames.operations)end),
  selection={type='description',name=function()return A.FinanceSelectionText()end,order=2.1,width='full'},
  amount=form('amount','DKP (+ jutalom / - büntetés)','DKP (+ reward / - penalty)',3),reason=form('reason','Kötelező indok','Required reason',4),
  adjust=run('Kézi korrekció előnézete','Preview manual correction',5,function()if report(A.PrepareManualAdjustment(chars(),tonumber(state.amount),state.reason))then A.OpenCommandCenter('FINANCE')end end),
  cap=field('Nettó DKP-plafon (0 = korlátlan)','Net DKP cap (0 = unlimited)',6,function()return tostring(A.NetCap())end,function(v)report(A.SetNetCap(tonumber(v),state.reason))end),
  percent=field('Decay százalék','Decay percentage',7,function()return state.percent or '20'end,function(v)state.percent=v end),
  threshold=field('Decay minimum nettó','Decay minimum net',8,function()return state.threshold or '0'end,function(v)state.threshold=v end),
  decay=run('Decay előnézete','Preview decay',9,function()local p,e=A.DecayPreview(tonumber(state.percent or 20),tonumber(state.threshold or 0));if report(p,e)then state.decay=p;state.preview=nil;A.OpenCommandCenter('FINANCE')end end),
  reset=run('GM reset előnézete (N/B = 0)','Preview GM reset (N/B = 0)',10,function()
   local targets=A.FinanceTargets();local names=chars();if state.resetScope~='ALL'and #names==0 then return report(nil,'EMPTY')end;if state.resetScope~='ALL'then local wanted={};for _,n in ipairs(names)do local r=A.ResolveBank(n);if not r then return report(nil,'UNKNOWN_BANK')end;wanted[r.bank]=true end;local chosen={};for _,r in ipairs(targets)do if wanted[r.bank]then chosen[#chosen+1]=r end end;targets=chosen end
   local p,e=A.PreviewFinanceChange('RESET',targets);if report(p,e)then state.preview=p;state.decay=nil;A.OpenCommandCenter('FINANCE')end
  end),
  resetScope=select('Reset hatóköre','Reset scope',9.5,{SELECTED=T('Csak kijelölt bankok','Selected banks only'),ALL=T('Teljes guild összes bankja','All guild banks')},function()return state.resetScope or 'SELECTED'end,function(v)state.resetScope=v end),
  preview={type='description',name=previewText,order=11,width='full'},
  operation=select('Művelet / köteg visszavonása','Operation / batch to compensate',12,function()local out={};for _,e in ipairs(A.ActiveBook().events)do if not e.undoOf and not e.compensatedBy then out[e.batch or e.reward or e.id]=(e.reason or '')..' · '..(e.batch or e.reward or e.id)end end;return out end,function()return state.operation end,function(v)state.operation=v end),
  undo=run('Kompenzálás előnézete','Preview compensation',13,function()local p,e=A.CompensationPreview(state.operation);if report(p,e)then state.compensation=p;state.preview=nil;state.decay=nil;A.OpenCommandCenter('FINANCE')end end),
 }
 local backup={
  reason=form('reason','Kötelező indok','Required reason',1),
  save=run('Pénzügyi snapshot készítése','Create finance snapshot',2,function()A.CreateFinanceSnapshot(state.reason)end),
  snapshot=select('Visszaállítási pont','Recovery point',3,function()local out={};for _,r in ipairs(A.FinanceState().snapshots)do out[r.id]=r.id..' · '..(r.label or '')end;return out end,function()return state.snapshot end,function(v)state.snapshot=v end),
  restore=run('Visszaállítás előnézete','Preview restoration',4,function()local p,e=A.PreviewRestore(state.snapshot);if report(p,e)then state.preview=p;A.OpenCommandCenter('FINANCE')end end),
  export=run('Guild pénzügyi export készítése','Generate guild finance export',5,function()state.backup=A.ExportGuildFinance()end),
  format=select('Import formátuma','Import format',6,{OWN='Mortoize GuildDKP v1',LEGACY='GuildDKP 1.7.78'},function()return state.format end,function(v)state.format=v end),
  data=form('backup','Másolható export / beilleszthető import','Copy export / paste import',7,14),
  stage=run('Import validálása és előnézete','Validate and preview import',8,function()local p,e=A.StageGuildImport(state.backup,state.format);if report(p,e)then state.preview=p;A.OpenCommandCenter('FINANCE')end end),
  safe=desc('Hiányzó sor nem törlés. Az import nem futtat Lua-kódot; a régi policy, potion-összesítés és history archívum marad.','Missing rows never delete banks. Import does not execute Lua; legacy policies, aggregate potion rules and history remain archives.',9),
 }
 return group('RL · raid és DKP','RL · raid and DKP',2,{
  current=group('Raid és szerepek','Raid and roles',1,raid),templates=group('Raidmátrix és sablonok','Raid matrix and templates',2,templateArgs()),
  operations=group('Boss és kifizetés ellenőrzése','Review bosses and payments',2.5,{
   boss=select('Boss (English)','Boss (English)',1,A.RaidBossChoices,function()return state.boss end,function(v)state.boss=v end),
   mode=select('Boss tényleges módja','Actual boss mode',2,function()local s=A.Active();local def=s and A.EncounterDefs[s.name];return def and(def.heroic)and {NM='Normal',HC='Heroic'}or {NM='Normal'}end,function()return state.bossMode or 'NM'end,function(v)state.bossMode=v end),
   reason=form('reason','Kötelező indok','Required reason',3),
   confirm=run('Boss megölésének kézi igazolása','Confirm boss defeat manually',4,function()report(A.RecordManualBoss(state.boss,state.bossMode or 'NM',state.reason))end),
   pending=select('Függő boss / bónusz jóváírás','Pending boss / bonus credit',5,function()local out={};for key,row in pairs(A.PendingRewardRows())do out[key]=row.row.bank..' · '..row.batch.reason end;return out end,function()return state.reward end,function(v)state.reward=v end),
   details={type='description',order=6,width='full',name=function()
    local item=A.PendingRewardRows()[state.reward];if not item then return ''end
    local r=item.row;local officer=A.OfficerRow(r.bank)
    return T('Előtte: ','Before: ')..r.note.before..T('\nVárt: ','\nExpected: ')..r.note.after..T('\nAktuális: ','\nCurrent: ')..(officer and officer.raw or '?')
   end},
   applied=run('Ellenőriztem: már jóváírták, csak naplózás','I verified: already credited, journal only',7,function()report(A.ResolveRewardConflict(state.reward,true,state.reason))end),
   retry=run('Ellenőriztem: nem írták jóvá, újrapróbálás','I verified: not credited, retry',8,function()report(A.ResolveRewardConflict(state.reward,false,state.reason))end),
   warning=desc('A két rendezési művelet kézi pénzügyi igazolás. Ellenőrizd a note-ot és a naplót; az indok megmarad.','These two recovery actions are manual finance attestations. Review the note and history; your reason is retained.',9),
  }),
  consumables=group('Consumable és szerepbónusz','Consumable and role bonuses',3,consumables),requests=group('Kérelmek és bankkötések','Requests and bank links',4,requests),
  finance=group('DKP-karbantartás','DKP maintenance',5,finance),backup=group('Mentés és import','Backup and import',6,backup),
  directory=group('Bankok és kapcsolt karakterek','Banks and linked characters',6.5,{
   bank=select('DKP-bank','DKP bank',1,banks,function()return state.directoryBank end,function(v)state.directoryBank=v end),
   details={type='description',order=2,width='full',name=function()
    local row=A.GuildDKPSnapshot().banks[state.directoryBank or ''];if not row then return T('Válassz bankot.','Select a bank.')end
    return row.name..' · N '..row.net..' / B '..row.gross..'\n'..table.concat(row.characters,', ')
   end},
   grm=run('GRM megnyitása','Open GRM',3,function()if GRM335_API and GRM335_API.Open then GRM335_API.Open()end end,function()return not(GRM335_API and GRM335_API.Open)end),
  }),
  journal=group('Pénzügyi eseménynapló','Finance event journal',6.6,{
   search=field('Keresés: bank, indok, actor, művelet ID','Search: bank, reason, actor, operation ID',1,function()return state.journalSearch or ''end,function(v)state.journalSearch=v;state.journalPage=1 end),
   previous=run('Előző oldal','Previous page',2,function()state.journalPage=math.max(1,(state.journalPage or 1)-1)end),
   next=run('Következő oldal','Next page',3,function()state.journalPage=(state.journalPage or 1)+1 end),
   rows={type='description',order=4,width='full',name=function()
    local rows=A.FinanceJournalRows(state.journalSearch);local pages=math.max(1,math.ceil(#rows/8));state.journalPage=math.min(state.journalPage or 1,pages)
    local lines={state.journalPage..' / '..pages..' · '..#rows}
    for i=(state.journalPage-1)*8+1,math.min(state.journalPage*8,#rows)do local e=rows[i]
     lines[#lines+1]=e.id..' · '..e.bank..' · '..(e.actor or '?')..' · '..(e.reason or '')
     lines[#lines+1]='N: '..tostring(e.beforeN or '?')..' -> '..tostring(e.afterN or '?')..' / B: '..tostring(e.beforeB or '?')..' -> '..tostring(e.afterB or '?')
     if e.batch or e.undoOf or e.compensatedBy then lines[#lines+1]=table.concat({e.batch or '',e.undoOf or '',e.compensatedBy or ''},' · ')end
    end
    return table.concat(lines,'\n')
   end},
  }),
  diagnostics=group('Diagnosztika','Diagnostics',7,{
   info=desc('Az ellenőrzés csak olvas; a negatív nettó megengedett tartozás.','Diagnostics is read only; negative net is permitted debt.',1),
   run=run('Ellenőrzés','Run diagnostics',2,function()state.diagnostics=A.Diagnostics()end),
   result={type='description',order=3,width='full',name=function()local lines={};for _,r in ipairs(state.diagnostics and state.diagnostics.rows or {})do lines[#lines+1]=r.code..' · '..r.id..' · '..(r.detail or '')end;return #lines>0 and table.concat(lines,'\n')or T('Nincs megjelenített eltérés.','No reported discrepancies.')end},
   retry=select('Rendezendő pénzügyi művelet','Finance operation to review',4,function()local out={};local f=A.FinanceState();for _,id in ipairs(f.order)do local op=f.operations[id];if op.state=='CONFLICT'then out[id]=op.bank..' · '..op.kind..' · '..A.FinanceError(op.error)end end;return out end,function()return state.operation end,function(v)state.operation=v end),reason=form('reason','Indok','Reason',5),
   pending=select('Elakadt pénzügyi művelet','Blocked finance operation',3.5,function()local out={};for id,op in pairs(A.FinanceState().operations)do if op.state=='CONFLICT'then out[id]=op.bank..' · '..op.kind..' · '..(op.error or '')end end;return out end,function()return state.operation end,function(v)state.operation=v end),
   resolve=run('Ellenőrzött újrapróbálás / note-ack feldolgozás','Reviewed retry / process note acknowledgement',6,function()report(A.RetryFinanceOperation(state.operation,state.reason))end),
  }),
 })
end
function A.LootMasterRoleOptions()
 local legacy=A.LMOptions()
 local auction={
  panel=run('Loot Master panel megnyitása','Open Loot Master panel',1,function()A.OpenCommandCenter('LM')end),
  mode=select('Mentett sablon lootmódja','Saved template loot mode',2,{DKP='DKP',ROLL='ROLL',MIXED='Normal ROLL / Heroic DKP'},function()return loot().mode end,function(v)loot().mode=v end),
  opening=number('Minimum licit','Minimum bid',3,'opening',loot,1),step=number('Minimális emelés','Minimum raise',4,'step',loot,1),
  seconds=number('Licit ideje (mp)','Auction duration (seconds)',5,'seconds',loot,5,300),delay=number('Előkészítési várakozás (mp, 0 = nincs)','Preparation delay (seconds, 0 = skip)',6,'initialDelay',loot,0,120),
  early=toggle('Korai zárás, ha minden jogosult reagált','Close early when every eligible participant responded',7,function()return loot().earlyClose==true end,function(v)loot().earlyClose=v end),
  noWinner=select('Nyertes nélküli loot','Loot with no winner',8,{MANUAL=T('Kézi választás','Manual choice'),DE='Disenchant'},function()return loot().noWinner or 'MANUAL'end,function(v)loot().noWinner=v end),
  autoCollect=toggle('Epic loot begyűjtése az LM-hez (opt-in)','Collect epic loot for the LM (opt in)',9,function()return loot().autoCollect==true end,function(v)loot().autoCollect=v end),
  autoPass=toggle('Saját Group Loot automatikus Pass az LM javára (opt-in)','Automatically Pass own Group Loot for the LM (opt in)',10,function()return A.Prefs().autoPassToLM==true end,function(v)A.Prefs().autoPassToLM=v end),
  de=select('Disenchanter','Disenchanter',11,A.RaidLootMasterValues,function()return A.Name(loot().disenchanter)end,function(v)loot().disenchanter=v end),
  warnings=toggle('Birtokolt item / T10 figyelmeztetés (nem tilt)','Owned item / T10 warning (does not block)',12,function()return loot().gearWarnings~=false end,function(v)loot().gearWarnings=v end),
  save=run('Sablon mentése','Save template',13,function()report(A.SaveRaidTemplate())end),
  setup=run('Natív Master Loot beállítása a kijelölt LM-re','Set native Master Loot to the selected LM',14,function()report(A.ConfigureRaidLoot(roles().lm))end),
  group=run('Natív Group Loot beállítása','Set native Group Loot',15,function()
   if not A.CanConfigureRaidLoot() or InCombatLockdown and InCombatLockdown() then return report(nil,'NO_AUTHORITY')end
   if SetLootMethod then SetLootMethod('group');SetLootThreshold(4)end
  end),
  info=desc('Egyszerre egy kézzel indított licit. Szünet/Folytatás, +10 mp, teljes idő, új üres kör és megszakítás az LM panelen. Érvényes ajánlat csak az utolsó 5 másodpercben hosszabbít 5-re.','One manually started auction at a time. Pause/Resume, +10s, full duration, fresh restart and cancel are on the LM panel. A valid bid restores 5 seconds only during the final 5 seconds.',16),
 }
 auction.maximum=number('DKP-plafon (0 = korlátlan)','DKP cap (0 = unlimited)',4.1,'maximum',loot,0)
 for _,key in ipairs({'opening','step','maximum'})do
  local option=auction[key];option.hidden=function()return loot().mode=='ROLL'end
 end
 auction.opening.name=function()return loot().mode=='MIXED'and T('Heroic DKP: minimum licit','Heroic DKP: minimum bid')or T('DKP: minimum licit','DKP: minimum bid')end
 auction.step.name=function()return loot().mode=='MIXED'and T('Heroic DKP: minimális emelés','Heroic DKP: minimum raise')or T('DKP: minimális emelés','DKP: minimum raise')end
 auction.maximum.name=function()return loot().mode=='MIXED'and T('Heroic DKP: plafon (0 = korlátlan)','Heroic DKP: cap (0 = unlimited)')or T('DKP: plafon (0 = korlátlan)','DKP: cap (0 = unlimited)')end
 auction.modeInfo={type='description',order=2.1,width='full',name=function()
  if loot().mode=='ROLL'then return T('ROLL: karakterenként egy 1–100 dobás szakaszonként, DKP nélkül. Holtversenynél csak a legnagyobbat dobó döntősök dobhatnak újra.','ROLL: one 1–100 roll per character per stage, without DKP. Only tied highest finalists may roll again.')end
  if loot().mode=='MIXED'then return T('Normal loot: egyszeri ROLL, DKP nélkül. Heroic loot: az alábbi DKP-minimum, emelés és plafon. Az időzítés közös.','Normal loot: one ROLL, without DKP. Heroic loot: the DKP minimum, raise and cap below. Timing is shared.')end
  return T('DKP-licit: minimum, minimális emelés és elkölthető keret alapján.','DKP bidding uses a minimum, minimum raise and available funds.')
 end}
 legacy.args.reserves.order=2
 return group('Loot Master · loot és licit','Loot Master · loot and auctions',3,{auction=group('Licit és gyűjtés','Auctions and collection',1,auction),reserves=legacy.args.reserves,
  unclaimed=group('Nyertes nélküli loot','Loot with no winner',3,{
   selected={type='description',order=1,width='full',name=function()local s,d=A.SelectedManagementDrop();return d and (s.name..' · '..d.label)or T('Válassz pontos dropot az LM panelen.','Select an exact drop on the LM panel.')end},
   target=select('Átvevő','Recipient',2,A.RaidLootMasterValues,function()return state.unclaimedRecipient end,function(v)state.unclaimedRecipient=v end),
   route=select('Rendezés típusa','Allocation type',3,{MANUAL=T('Kézi, 0 DKP','Manual, 0 DKP'),DE='Disenchant'},function()return state.unclaimedRoute or 'MANUAL'end,function(v)state.unclaimedRoute=v end),
   reason=form('reason','Kötelező indok','Required reason',4),
   assign=run('0 DKP-s átvevő rögzítése','Record recipient at 0 DKP',5,function()local s,d=A.SelectedManagementDrop();if d then report(A.WithRaidLootSession(s.id,A.AssignUnclaimedLoot,d,state.unclaimedRecipient,state.unclaimedRoute or 'MANUAL',state.reason))end end),
   info=desc('Csak nyertes nélküli, át nem adott példányhoz. Az átvevő rögzítése után a natív loot/trade átadás még szükséges; ez nem átadási igazolás.','Only for an undelivered copy with no winner. After recording the recipient, native loot/trade delivery is still required; allocation is not receipt proof.',6),
   release=run('Kijelölt foglalás feloldása','Release selected reservation',7,function()local s,d=A.SelectedManagementDrop();if d then report(A.WithRaidLootSession(s.id,A.ReleaseLootReservation,d,state.reason))end end),
   closure=select('Kiosztás nélküli lezárás oka','Close without award',8,{LEFT=T('A loot a helyszínen maradt','Loot left behind'),LOST=T('Elveszett / már nem elérhető','Lost / no longer available')},function()return state.lootClosure or 'LEFT'end,function(v)state.lootClosure=v end),
   close=run('Kijelölt WAIT loot lezárása kiosztás nélkül','Close selected WAIT loot without award',9,function()local s,d=A.SelectedManagementDrop();if d then report(A.CloseEpicObservation(s.id,d.id,state.lootClosure or 'LEFT',state.reason))end end),
  })})
end

-- EC publishes persistent policy only; operational descriptors are rendered in a separate native window.
A.AllRLRoleOptions=A.RLRoleOptions
A.AllLMRoleOptions=A.LootMasterRoleOptions
function A.RLRoleOptions()
 local all=A.AllRLRoleOptions();local args=all.args
 local policy=group('Működési szabályok','Behavior policies',3,{
  cap=args.finance.args.cap,
  reason=field('Szabálymódosítás indoka','Reason for policy change',1,function()return state.reason end,function(v)state.reason=v end),
  panel=run('Raid kezelő megnyitása','Open raid controls',10,function()A.OpenOperations('raid')end),
  finance=run('Külön pénzügyi kezelő','Open separate finance controls',11,function()A.OpenOperations('finance')end),
 })
 all.args={templates=args.templates,consumables=args.consumables,policy=policy}
 return all
end
function A.LootMasterRoleOptions()
 local all=A.AllLMRoleOptions();all.args.unclaimed=nil
 all.args.auction.args.setup=nil;all.args.auction.args.group=nil
 return all
end
local ec=A.OpenRoleSettings
local runtimePages={current='raid',operations='boss',requests='requests',finance='finance',backup='backup',directory='directory',journal='journal',diagnostics='diagnostics',unclaimed='unclaimed'}
function A.OpenRoleSettings(section,page)
 if runtimePages[page]and A.OpenOperations then return A.OpenOperations(runtimePages[page])end
 return ec(section,page)
end
function A.MatchingRaidTemplates()
 local raid,difficulty,kind=A.LMInstance();local size=difficulty and difficulty:match('^%d+')
 local out={};for id,t in pairs(A.RaidTemplates())do if kind~='raid'or t.raid==raid and t.size==size then out[id]=t.name end end;return out
end
function A.OperationalOptions()
 local rl=A.AllRLRoleOptions().args;local lm=A.AllLMRoleOptions().args
 rl.current.args.template=select('A jelenlegi raidhez illő mentett sablon','Saved template matching this instance',.5,A.MatchingRaidTemplates,function()local t=A.SelectedRaidTemplate();return t and t.id end,function(v)A.SelectRaidTemplate(v)end)
 rl.current.args.instance={type='description',order=.4,width='full',name=function()local raid,mode,kind=A.LMInstance();return kind=='raid'and (A.EncounterDefs[raid]and A.EncounterDefs[raid].name or raid or T('Ismeretlen raid','Unknown raid'))..' · '..tostring(mode)or T('Nem raid instance-ben vagy.','You are outside a raid instance.')end}
 rl.finance.args.cap=nil
 return {raid=rl.current,boss=rl.operations,requests=rl.requests,finance=rl.finance,backup=rl.backup,directory=rl.directory,journal=rl.journal,diagnostics=rl.diagnostics,unclaimed=lm.unclaimed,
  loot={type='group',name=T('Natív lootmód','Native loot method'),args={master=lm.auction.args.setup,group=lm.auction.args.group}}}
end
