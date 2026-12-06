local _,A=...
local T=A.Text;local W=A.ManagementWidgets
local attached,chooser,editor
local function report(err)A.Message(A.FinanceError(err))end
function A.CloseSidekick()
 local link=attached;if not link then return end;attached=nil
 link.child.attached=nil;link.child:Hide();link.owner:SetSize(link.width,link.height)
 if link.owner.mover then link.owner.mover:SetSize(link.width,link.height)end
 A.FitManagementWindow(link.owner)
end
function A.AttachSidekick(owner,child)
 A.CloseSidekick();owner=owner or A.UIFrames.operations or A.UIFrames.history
 if not owner or not owner:IsShown()then return end
 local width,height=owner:GetWidth(),owner:GetHeight()
 attached={owner=owner,child=child,width=width,height=height};child.attached=true
 child:SetParent(owner);child:ClearAllPoints();child:SetPoint('TOPLEFT',owner,'TOPLEFT',width+8,0)
 owner:SetSize(width+8+child:GetWidth(),math.max(height,child:GetHeight()))
 if owner.mover then owner.mover:SetSize(owner:GetWidth(),owner:GetHeight())end
 child:SetFrameStrata('FULLSCREEN_DIALOG');child:SetFrameLevel(math.max(100,owner:GetFrameLevel()+40))
 if not owner.sidekickHook then owner.sidekickHook=true;owner:HookScript('OnHide',function()if attached and attached.owner==owner then A.CloseSidekick()end end)end
 child:Show();child:SetScale(1);A.FitManagementWindow(owner);A.RebaseWindowInputs(child)
 return child
end
function A.CharacterChoices(banksOnly)
 local out={};local snapshot=A.GuildDKPSnapshot()
 if banksOnly then
  for _,r in ipairs(snapshot.rows)do out[r.bank]={text=r.name,detail='N '..r.net..' / B '..r.gross,search=r.search}end
  if A.OfficerEditable()then for key,r in pairs(snapshot.index)do
   if not out[key]and not snapshot.characters[key]and A.Trim(r.raw)==''then
    local candidate=snapshot.resolve(key,true)
    if candidate and candidate.initialize and candidate.bank==key then
     out[key]={text=r.name,detail=T('Új DKP-bank · induló N 0 / B 0','New DKP bank · starting N 0 / B 0'),search=table.concat(A.PersonNames(r.name).names,' ')}
    end
   end
  end end
 else
  for _,m in pairs(A.GetRoster())do out[m.name]=m.name end
  for _,r in pairs(snapshot.index)do out[r.name]=r.name end
  for key,r in pairs(A.ActiveBook().directory or {})do if r.state=='APPROVED'then out[r.character or key]=r.character or key end end
 end
 return out
end
function A.FinanceSelection()
 local form=A.AdminForm;form.selectedBanks=form.selectedBanks or {}
 -- Compatibility with old local forms/scripts; new UI never asks for a list.
 if form.characters~=form.selectionLegacy then
  form.selectionLegacy=form.characters;form.selectedBanks={}
  for name in tostring(form.characters or ''):gmatch('[^,%s;]+')do local r=A.ResolveBank(name);form.selectedBanks[r and r.bank or A.Name(name)]=true end
 end
 return form.selectedBanks
end
function A.SetFinanceSelection(selected,canonical)
 local form=A.AdminForm;form.selectedBanks={}
 for name,value in pairs(selected or {})do if value then
  local key=A.Name(name)
  if not canonical then local r=A.ResolveBank(name);key=r and r.bank or key end
  if key~=''then form.selectedBanks[key]=true end
 end end
 form.characters='';form.selectionLegacy=''
 A.InvalidateFinanceDraft()
end
function A.SelectedFinanceCharacters()
 local out={};for bank,v in pairs(A.FinanceSelection())do if v then out[#out+1]=bank end end;table.sort(out);return out
end
function A.FinanceSelectionText()
 local names=A.SelectedFinanceCharacters();return #names..T(' kijelölt DKP-bank',' selected DKP banks')..(#names>0 and ' · '..table.concat(names,', ')or '')
end
local function refreshChooser(reload)
 local f=chooser;if not f or not f.option then return end
 local option=f.option
 if reload or not f.allEntries then
  local values=type(option.values)=='function'and option.values()or option.values or {};local all={}
  for key,value in pairs(values)do
   local row=type(value)=='table'and value or {text=tostring(value)}
   all[#all+1]={key=key,text=row.text or tostring(key),detail=row.detail,search=row.search,item=row.item,stamp=row.stamp,
    query=((row.text or '')..' '..(row.detail or '')..' '..(row.search or '')):lower()}
  end
  table.sort(all,function(a,b)if option.sort=='recent'and a.stamp~=b.stamp then return(a.stamp or 0)>(b.stamp or 0)end;return a.text==b.text and tostring(a.key)<tostring(b.key)or a.text<b.text end)
  f.allEntries=all;f.query=nil
 end
 local query=A.Trim(f.search:GetText()):lower()
 if f.query~=query then
  local entries={};for _,row in ipairs(f.allEntries)do if query==''or row.query:find(query,1,true)then entries[#entries+1]=row end end
  f.entries=entries;f.query=query
 end
 local entries=f.entries;local selection=option.multiple and option.get()or {[option.get()or '']=true}
 f.page=math.max(1,math.min(f.page or 1,math.max(1,math.ceil(#entries/10))))
 for i,b in ipairs(f.rows)do
  local row=entries[(f.page-1)*10+i];b.entry=row
  if row then b.caption:SetText((option.readonly and ''or selection[row.key]and '[x] 'or '[ ] ')..row.text);b.detail:SetText(row.detail or '');b:Show()else b:Hide()end
 end
 f.counter:SetText(f.page..' / '..math.max(1,math.ceil(#entries/10))..' · '..#entries)
 f.summary:SetText(option.multiple and A.FinanceSelectionText()or T('Kattints egy sorra.','Click a row.'))
 if #entries==0 then f.empty:Show()else f.empty:Hide()end
 if option.multiple then f.visibleAll:Show();f.clear:Show()else f.visibleAll:Hide();f.clear:Hide()end
end
function A.OpenSelectionSidekick(owner,option)
 if not chooser then
  local f=W.window('selectionSidekick',T('Kiválasztás','Selection'),360,570);chooser=f
  f.search=W.edit(f,14,-42,238,'',function()f.page=1;refreshChooser()end)
  W.button(f,260,-42,86,T('Frissítés','Refresh'),function()A.InvalidateDKPView();refreshChooser(true)end)
  f.listTitle=W.label(f,16,-81,330,T('Kereshető lista','Searchable list'));A.RuntimeSection(f,8,-98,344,371,f.listTitle)
  f.empty=W.label(f,16,-150,328,T('Nincs találat vagy rögzített adat.','No matching or recorded data.'));f.empty:SetHeight(60);f.empty:SetWordWrap(true)
  f.rows={};for i=1,10 do local index=i
   local b=W.button(f,14,-106-(i-1)*35,332,'',function()
    local row=f.rows[index].entry;if not row then return end
    if f.option.readonly then return end
    if f.option.multiple then local selected=A.Copy(f.option.get());selected[row.key]=not selected[row.key]or nil;f.option.set(selected);refreshChooser()
    else f.option.set(row.key);A.CloseSidekick()end
   end);b:SetHeight(33);b.caption:ClearAllPoints();b.caption:SetPoint('TOPLEFT',b,'TOPLEFT',7,-3);b.caption:SetWidth(316);b.caption:SetJustifyH('LEFT')
   b.detail=W.label(b,7,-18,316);b.detail:SetHeight(13)
   b:SetScript('OnEnter',function(self)local r=self.entry;if r then GameTooltip:SetOwner(self,'ANCHOR_LEFT');if r.item then GameTooltip:SetHyperlink('item:'..r.item);if GameTooltip.AddLine then GameTooltip:AddLine(r.detail or '',.85,.85,.85,true)end else GameTooltip:SetText(r.text..'\n'..(r.detail or '')..'\n'..(r.search or ''),.85,.85,.85,1,true)end;GameTooltip:Show()end end)
   b:SetScript('OnLeave',function()GameTooltip:Hide()end);f.rows[i]=b
  end
  W.button(f,14,-476,46,'<',function()f.page=f.page-1;refreshChooser()end);W.button(f,64,-476,46,'>',function()f.page=f.page+1;refreshChooser()end)
  f.counter=W.label(f,120,-482,225);f.summary=W.label(f,14,-507,332);f.summary:SetHeight(22)
  f.visibleAll=W.button(f,14,-535,126,T('Találatok kijelölése','Select matches'),function()local selected=A.Copy(f.option.get());for _,r in ipairs(f.entries)do selected[r.key]=true end;f.option.set(selected);refreshChooser()end)
  f.clear=W.button(f,144,-535,96,T('Ürítés','Clear'),function()f.option.set({});refreshChooser()end)
  W.button(f,244,-535,102,T('Kész','Done'),function()local done=f.option and f.option.done;A.CloseSidekick();if done then done()end end)
  f:HookScript('OnHide',function()f.search:ClearFocus();GameTooltip:Hide();if attached and attached.child==f then A.CloseSidekick()end end)
 end
 chooser.option=option;chooser.page=1;chooser.search:SetText('');refreshChooser(true)
 return A.AttachSidekick(owner,chooser)
end
function A.OpenFinanceSelection(owner,done)
 return A.OpenSelectionSidekick(owner,{multiple=true,values=function()return A.CharacterChoices(true)end,get=A.FinanceSelection,set=function(selected)A.SetFinanceSelection(selected,true)end,done=done})
end
local function refreshEditor()
 local f=editor;if not f or not f:IsVisible()then return end
 f.title:SetText(A.title..' · '..T('DKP szerkesztése','Edit DKP'))
 f.targets:SetText(A.FinanceSelectionText())
 local allowed=A.CanManageFinance('MANUAL');f.permission:SetText(allowed and T('Kézi könyvelés engedélyezett · raid nélkül is','Manual accounting allowed · no raid required')or T('Officer Note írásjog / aktív raidben kijelölt RL szükséges.','Officer Note write rights / designated RL in an active raid required.'))
 local p=f.preview;local lines={}
 if p then
  f.previewPage=math.max(1,math.min(f.previewPage or 1,math.max(1,math.ceil(#p.rows/2))))
  for i=(f.previewPage-1)*2+1,math.min(f.previewPage*2,#p.rows)do local r=p.rows[i];lines[#lines+1]=r.bank..'\nN '..r.beforeN..' -> '..r.net..' / B '..r.beforeB..' -> '..r.gross end
 end
 f.previewText:SetText(#lines>0 and table.concat(lines,'\n')or T('Adj meg összeget és indokot, majd készíts előnézetet.','Enter amount and reason, then preview.'))
 W.enabled(f.previewButton,allowed);W.enabled(f.applyButton,allowed and p~=nil and not p.batch)
 f.previewCounter:SetText(p and (f.previewPage or 1)..' / '..math.max(1,math.ceil(#p.rows/2))or '')
 for _,pair in ipairs({{f.plus,1},{f.minus,-1}})do local surface=pair[1].backdrop or pair[1];if surface.SetBackdropBorderColor then if pair[2]==f.direction then surface:SetBackdropBorderColor(118/255,184/255,231/255)else surface:SetBackdropBorderColor(.22,.24,.27)end end end
end
function A.OpenDKPSidekick(owner,names)
 local selected={};for _,name in ipairs(names or A.SelectedFinanceCharacters())do local r=A.ResolveBank(name);selected[r and r.bank or A.Name(name)]=true end
 A.SetFinanceSelection(selected)
 if not editor then
  local f=W.window('dkpSidekick',T('DKP szerkesztése','Edit DKP'),360,570);editor=f
  f.targets=W.label(f,14,-44,332);f.targets:SetHeight(48);f.targets:SetWordWrap(true)
  W.button(f,14,-96,212,T('Karakterek kiválasztása','Select characters'),function()local owner=attached and attached.owner;A.OpenFinanceSelection(owner,function()A.OpenDKPSidekick(owner)end)end)
  W.button(f,230,-96,116,T('Előzmények','History'),function()local names=A.SelectedFinanceCharacters();if #names==1 then A.OpenCharacterHistorySidekick(attached and attached.owner,names[1])end end)
  f.direction=1
  W.label(f,16,-139,330,T('Módosítás','Change'));A.RuntimeSection(f,8,-156,344,167)
  local function invalidate()A.InvalidateFinanceDraft();f.preview=nil;refreshEditor()end
  f.plus=W.button(f,14,-165,162,T('Jóváírás (+)','Credit (+)'),function()f.direction=1;invalidate()end)
  f.minus=W.button(f,182,-165,164,T('Levonás (-)','Deduct (-)'),function()f.direction=-1;invalidate()end)
  W.label(f,14,-204,80,'DKP');f.amount=W.edit(f,96,-198,250,'',invalidate)
  W.label(f,14,-240,332,T('Kötelező indok','Required reason'));f.reason=W.edit(f,14,-259,332,'',invalidate)
  f.permission=W.label(f,14,-292,332);f.permission:SetHeight(30);f.permission:SetWordWrap(true)
  local heading=W.label(f,16,-338,330,T('Előtte / utána','Before / after'));A.RuntimeSection(f,8,-355,344,125,heading)
  f.previewText=W.label(f,14,-367,332);f.previewText:SetHeight(80);f.previewText:SetWordWrap(true)
  W.button(f,14,-451,46,'<',function()f.previewPage=(f.previewPage or 1)-1;refreshEditor()end)
  W.button(f,64,-451,46,'>',function()f.previewPage=(f.previewPage or 1)+1;refreshEditor()end);f.previewCounter=W.label(f,120,-457,225)
  f.previewButton=W.button(f,14,-489,160,T('Előnézet','Preview'),function()
   local amount=A.Number(f.amount:GetText(),1,1000000000);if not amount then return report('INVALID_AMOUNT')end
   local p,e=A.PrepareManualAdjustment(A.SelectedFinanceCharacters(),amount*f.direction,f.reason:GetText());if not p then return report(e)end
   f.preview=p;f.previewPage=1;refreshEditor()
  end)
  f.applyButton=W.button(f,182,-489,164,T('Könyvelés','Apply'),function()
   local p=f.preview;if not p then return end
   local batch,e=A.ApplyFinancePreview(p.id,f.reason:GetText());if not batch then return report(e)end
   f.result=batch;refreshEditor()
  end)
  f.resultText=W.label(f,14,-525,332);f.resultText:SetHeight(35);f.resultText:SetWordWrap(true)
  f:SetScript('OnUpdate',function(_,elapsed)f.elapsed=(f.elapsed or 0)+elapsed;if f.elapsed>.4 then f.elapsed=0;refreshEditor();local b=f.result;if b then f.resultText:SetText(A.FinanceBatchSummary and A.FinanceBatchSummary(b).text or b.state=='DONE'and T('Könyvelve és visszaigazolva.','Posted and acknowledged.')or T('Könyvelés folyamatban: ','Accounting: ')..b.state..(b.error and ' · '..A.FinanceError(b.error)or ''))end end end)
  f:HookScript('OnHide',function()f.amount:ClearFocus();f.reason:ClearFocus();if attached and attached.child==f then A.CloseSidekick()end end)
 end
 editor.preview=nil;editor.result=nil;editor.amount:SetText('');editor.reason:SetText('');editor.resultText:SetText('');A.AttachSidekick(owner,editor);refreshEditor();return editor
end
function A.OpenCharacterHistorySidekick(owner,character)
 local h=A.CharacterHistory(character)
 local f=A.OpenSelectionSidekick(owner,{readonly=true,sort='recent',get=function()end,set=function()end,values=function()
  local out={};for _,r in ipairs(A.CharacterHistory(character).loot)do out[r.id]={text=r.label or A.Label(r.item),detail=A.LootHistoryText(r),item=r.item,stamp=r.stamp,search=(r.raid or '')..' '..date('%Y-%m-%d',r.stamp or 0)}end;return out
 end})
 if f then f.title:SetText(A.title..' · '..character);f.summary:SetText(h.attended..' / '..h.total..T(' rögzített raid · ',' recorded raids · ')..(h.percent and h.percent..'%'or '?'));f.listTitle:SetText(T('Elvitt loot / kihirdetett nyertes','Loot / announced awards'))end
 return f
end
-- All operational selectors use the same attached surface rather than a
-- centered sibling popup, including roles, banks and pending operations.
function A.OpenManagementPicker(option)
 local owner=A.UIFrames.operations
 return A.OpenSelectionSidekick(owner,{values=function()
  local values=type(option.values)=='function'and option.values()or option.values;local out={};local banks=A.GuildDKPSnapshot().banks
  for key,value in pairs(values or {})do local bank=banks[A.Name(key)]
   out[key]=bank and(value==bank.name or value==bank.bank)and {text=bank.name,detail='N '..bank.net..' / B '..bank.gross,search=bank.search}or value
  end;return out
 end,get=function()return option.get(nil)end,set=function(v)option.set(nil,v);if A.RefreshOperations then A.RefreshOperations()end end})
end
