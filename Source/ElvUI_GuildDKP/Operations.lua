local _,A=...
local E=ElvUI[1];local W=A.ManagementWidgets;local T=A.Text
local panel,picker,confirm
local textAreaID=0
local function closeDialogs()
 if A.CloseSidekick then A.CloseSidekick()end
 if picker then picker.search:ClearFocus();picker:Hide()end
 if confirm then confirm:Hide()end
end
local inputCommit
local function commitInputs()
 for _,row in ipairs(panel and panel.widgets or {})do if row.edit then inputCommit(row.option,row.edit)end end
end
local registry,registryLanguage
local function operationOptions()if not registry or registryLanguage~=A.Language()then registry=A.OperationalOptions();registryLanguage=A.Language()end;return registry end
local pages={'raid','boss','requests','finance','unclaimed','loot','queue','backup','directory','journal','diagnostics'}
local function evaluate(value,...)if type(value)=='function'then return value(...)end;return value end
local function caption(option)return tostring(evaluate(option.name)or '')end
local function descriptionHeight(label,text)
 local lines=1;for _ in text:gmatch('\n')do lines=lines+1 end
 return math.max(24,math.min(30000,math.max(lines*18,tonumber(label.GetStringHeight and label:GetStringHeight())or math.ceil(#text/80)*18)))
end
local function layoutRows(f,cached)
 local y=0
 for _,row in ipairs(cached.widgets)do
  local delta=y-row.y
  if delta~=0 then for _,control in ipairs(row.controls)do
   local point,parent,relative,x,offset=control:GetPoint()
   if point then control:ClearAllPoints();control:SetPoint(point,parent,relative,x,offset-delta)end
  end end
  row.y=y;y=y+row.height
 end
 cached.height=math.max(530,y);f.body:SetHeight(cached.height)
end
local function enable(widget,allowed)if allowed then widget:Enable();widget:SetAlpha(1)else widget:Disable();widget:SetAlpha(.45)end end
local function ordered(args)
 local out={};for key,option in pairs(args or {})do if not evaluate(option.hidden)then out[#out+1]={key=key,option=option}end end
 table.sort(out,function(a,b)local x,y=evaluate(a.option.order)or 0,evaluate(b.option.order)or 0;return x==y and tostring(a.key)<tostring(b.key)or x<y end);return out
end
local function errorReport(message)A.Message(message);if panel then panel.notice:SetText(message)end;if geterrorhandler then geterrorhandler()(message)end end
function A.OperationAllowed(page,key)
 if page=='finance'then
  if key=='panel'or key=='characters'or key=='resetScope'or key=='operation'then return true end
  if key=='adjust'then return A.CanManageFinance('MANUAL')end
 end
 if page=='requests'and(key=='characters'or key=='source'or key=='target'or key=='request')then return true end
 if page=='directory'or page=='journal'then return true end
 if page=='diagnostics'then return key~='resolve'or A.CanWrite()end
 if page=='loot'then return A.CanConfigureRaidLoot()end
 if page=='unclaimed'then return A.IsHost()end
 if page=='raid'then
  -- Local profile/role selection is preparation, not a financial operation.
  -- Keep the cached refresh consistent with the first rendering of selects.
  if key=='panel'or key=='profileEditor'or key=='rl'or key=='lm'or key=='template'or
   key=='profileloot'or key=='profileconsumables'or key=='profileroles'or key=='profiledkp'then return true end
  if key=='grant'then return A.VerifiedController(A.Viewer())end
  if key=='writer'then return A.IsGuildMaster()and A.OfficerEditable()end
  if key=='start'then return A.OfficerEditable()and A.SelectedRaidTemplate()~=nil end
 end
 return A.CanWrite()
end
local function invoke(option)
 commitInputs()
 if evaluate(option.disabled)then return end
 local ok,err=pcall(option.func,nil);if not ok then errorReport(tostring(err))end
 if panel then panel.dirty=true end
end
local function confirmAction(option)
 commitInputs()
 if not option.confirm then return invoke(option)end
 if not confirm then
  confirm=W.window('operationConfirmation',T('Művelet megerősítése','Confirm action'),620,250)
  confirm.message=W.label(confirm,16,-48,588);confirm.message:SetHeight(125);confirm.message:SetWordWrap(true)
  W.button(confirm,16,-205,280,T('Megerősítés','Confirm'),function()local option=confirm.option;confirm:Hide();invoke(option)end)
  W.button(confirm,310,-205,290,T('Mégse','Cancel'),function()confirm:Hide()end)
 end
 confirm.option=option;confirm.message:SetText(type(option.confirm)=='boolean'and caption(option)or tostring(evaluate(option.confirm)));W.dialog(confirm,panel)
end
local function pickerRows()
 local values=evaluate(picker.option.values)or {};local search=A.Trim(picker.search:GetText()):lower();local rows={}
 for key,text in pairs(values)do if tostring(text):lower():find(search,1,true)then rows[#rows+1]={key=key,text=tostring(text)}end end
 table.sort(rows,function(a,b)return a.text==b.text and tostring(a.key)<tostring(b.key)or a.text<b.text end)
 picker.page=math.max(1,math.min(picker.page or 1,math.max(1,math.ceil(#rows/10))))
 for i,button in ipairs(picker.rows)do local row=rows[(picker.page-1)*10+i];button.value=row;button.caption:SetText(row and row.text or '');if row then button:Show()else button:Hide()end end
 picker.counter:SetText(picker.page..' / '..math.max(1,math.ceil(#rows/10))..' · '..#rows)
end
function A.OpenManagementPicker(option)
 if not picker then
  picker=W.window('operationPicker',T('Választás','Select'),640,440);picker.page=1
  picker.search=W.edit(picker,16,-43,608,'',function()picker.page=1;pickerRows()end)
  picker.search:SetScript('OnTextChanged',function(_,user)if user then picker.page=1;pickerRows()end end)
  picker.rows={};for i=1,10 do local index=i;local b=W.button(picker,16,-80-(i-1)*29,608,'',function()local row=picker.rows[index].value;if row then picker.option.set(nil,row.key);picker:Hide();if panel then panel.dirty=true end end end);b.caption:SetWidth(590);b.caption:SetWordWrap(false);picker.rows[i]=b end
  W.button(picker,16,-385,95,'<',function()picker.page=picker.page-1;pickerRows()end)
  W.button(picker,116,-385,95,'>',function()picker.page=picker.page+1;pickerRows()end);picker.counter=W.label(picker,228,-391,390)
 end
 picker.option=option;picker.page=1;picker.search:SetText('');pickerRows();return W.dialog(picker,panel)
end
local function textarea(parent,width)
 textAreaID=textAreaID+1
 local holder=CreateFrame('ScrollFrame','MortoizeGuildDKP_OperationTextArea'..textAreaID,parent,'UIPanelScrollFrameTemplate');holder:SetSize(width-25,160);W.skin(holder)
 local edit=CreateFrame('EditBox',nil,holder);edit:SetMultiLine(true);edit:SetAutoFocus(false);edit:SetMaxLetters(2097152);edit:SetWidth(width-45);edit:SetHeight(160);A.StyleControl(edit,'edit',holder)
 holder:SetScrollChild(edit);holder.edit=edit
 local skin=E.GetModule and E:GetModule('Skins',true);local bar=_G[holder:GetName()..'ScrollBar'];if bar and skin and skin.HandleScrollBar then skin:HandleScrollBar(bar)end
 edit.cursorOffset=0;edit.cursorHeight=16
 edit:SetScript('OnEscapePressed',function(self)self:ClearFocus()end)
 edit:SetScript('OnEnterPressed',function(self)if IsControlKeyDown and IsControlKeyDown()then self:ClearFocus()else self:Insert('\n')end end)
 edit:SetScript('OnCursorChanged',ScrollingEdit_OnCursorChanged)
 edit:SetScript('OnUpdate',function(self,elapsed)ScrollingEdit_OnUpdate(self,elapsed,holder)end)
 edit:SetScript('OnTextChanged',function(self)local _,lines=self:GetText():gsub('\n','');self:SetHeight(math.max(160,math.min(30000,math.max(lines+2,math.ceil(#self:GetText()/80))*18)));ScrollingEdit_OnTextChanged(self,holder)end)
 return holder,edit
end
local function make()
 local f=W.window('operations',T('Raid és DKP kezelő','Raid and DKP operations'),940,700);panel=f;f.widgets={};f.controls={};f.nav={};f.page='raid'
 f.state=W.label(f,16,-43,900);f.state:SetHeight(30)
 for i,key in ipairs(pages)do local page=key;f.nav[key]=W.button(f,14,-82-(i-1)*41,182,'',function()A.OpenOperations(page)end);f.nav[key].caption:SetWidth(170);f.nav[key].caption:SetWordWrap(false)end
 f.section=W.label(f,212,-83,700);A.StyleFont(f.section,'gold')
 f.navigationSection=A.RuntimeSection(f,8,-76,194,574)
 f.contentSection=A.RuntimeSection(f,204,-100,722,550,f.section)
 local scroll=CreateFrame('ScrollFrame','MortoizeGuildDKP_OperationsScroll',f,'UIPanelScrollFrameTemplate');scroll:SetPoint('TOPLEFT',212,-111);scroll:SetSize(686,530)
 local body=CreateFrame('Frame',nil,scroll);body:SetSize(666,530);scroll:SetScrollChild(body);f.body=body;f.scroll=scroll
 local skin=E.GetModule and E:GetModule('Skins',true);local bar=scroll.ScrollBar or _G.MortoizeGuildDKP_OperationsScrollScrollBar;if bar and skin and skin.HandleScrollBar then skin:HandleScrollBar(bar)end
 f.notice=W.label(f,16,-660,900);f.notice:SetHeight(30);f.notice:SetWordWrap(true)
 f:SetScript('OnUpdate',function(_,elapsed)f.elapsed=(f.elapsed or 0)+elapsed;if f.elapsed>.4 then f.elapsed=0;A.RefreshOperations()end end)
 f:HookScript('OnHide',function()closeDialogs();for _,row in ipairs(f.widgets or {})do if row.edit then row.edit:ClearFocus()end end end)
 return f
end
inputCommit=function(option,edit)
 if edit.filling or evaluate(option.disabled)or edit.lastCommitted==edit:GetText()then return end
 edit.lastCommitted=edit:GetText()
 local ok,err=pcall(option.set,nil,edit:GetText());if not ok then errorReport(tostring(err))end
 if panel then panel.dirty=true end
end
function A.RefreshOperations()
 local f=panel;if not f or not f:IsShown()then return end
 local options=operationOptions();local page=options[f.page]or options.raid
 for _,key in ipairs(pages)do f.nav[key].caption:SetText(caption(options[key]));local surface=f.nav[key].backdrop or f.nav[key];if surface.SetBackdropBorderColor then surface:SetBackdropBorderColor(key==f.page and 118/255 or .22,key==f.page and 184/255 or .24,key==f.page and 231/255 or .27)end end
 f.section:SetText(caption(page));local s=A.Active();f.state:SetText(f.page=='finance'and(A.CanManageFinance('MANUAL')and T('Kézi DKP-korrekció engedélyezett · Officer Note írásjog · raid nélkül is','Manual DKP correction allowed · Officer Note write access · no raid required')or T('Kézi korrekcióhoz Officer Note írásjog; aktív raidben a kijelölt RL szükséges.','Manual correction requires Officer Note write access; active raids require the designated RL.'))or s and (s.templateName or s.name)..' · '..(s.phase or '')..' · RL: '..(s.roles and s.roles.rl or s.host)..' / LM: '..(s.roles and s.roles.lm or s.host)or T('Nincs futó raid.','No raid running.'))
 for _,widget in ipairs(f.widgets)do if widget.edit and widget.edit.HasFocus and widget.edit:HasFocus()then return end end
 local cacheKey=f.page..'/'..A.Language();f.cache=f.cache or {};local cached=f.cache[cacheKey]
 if cached then
  if f.activeControls~=cached.controls then for _,control in ipairs(f.activeControls or {})do control:Hide()end end
  f.widgets=cached.widgets;f.activeControls=cached.controls
  for _,control in ipairs(f.activeControls)do control:Show()end
  local reflow=false
  for _,row in ipairs(f.widgets)do local option=row.option
   if row.label then local text=caption(option);row.label:SetText(text);local height=descriptionHeight(row.label,text);if height~=row.textHeight then row.height=row.height+height-row.textHeight;row.textHeight=height;row.label:SetHeight(height);reflow=true end end
   if row.button then
    if option.type=='select'then local values=evaluate(option.values)or {};row.button.caption:SetText(tostring(values[evaluate(option.get)]or T('Válassz…','Select…')))
    elseif option.type=='toggle'then row.button:SetChecked(evaluate(option.get)==true)
    else row.button.caption:SetText(caption(option))end
    enable(row.button,not evaluate(option.disabled)and A.OperationAllowed(f.page,row.key))
   end
   if row.edit then A.SetEditEnabled(row.edit,not evaluate(option.disabled));local text=tostring(evaluate(option.get)or '');if row.edit:GetText()~=text then row.edit.filling=true;row.edit:SetText(text);row.edit.filling=nil end;row.edit.lastCommitted=text end
  end
  if reflow then layoutRows(f,cached)end
  f.body:SetHeight(cached.height);f.dirty=false;return
 end
 for _,control in ipairs(f.activeControls or {})do control:Hide()end
 f.widgets={};f.activeControls={};local y=0
 local currentRow
 local function remember(control)f.controls[#f.controls+1]=control;f.activeControls[#f.activeControls+1]=control;currentRow.controls[#currentRow.controls+1]=control;return control end
 for _,entry in ipairs(ordered(page.args))do
  local option=entry.option;local kind=option.type;local text=caption(option);local row={key=entry.key,option=option,y=y,controls={}};currentRow=row;f.widgets[#f.widgets+1]=row
  if kind=='description'or kind=='header'then
   local label=remember(W.label(f.body,2,-y,650));label:SetWordWrap(true);label:SetText(text)
   local height=descriptionHeight(label,text);row.textHeight=height
   label:SetHeight(height);row.label=label;y=y+height+12
  elseif kind=='execute'then
   local b=remember(W.button(f.body,2,-y,650,text,function()if A.OperationAllowed(f.page,entry.key)then confirmAction(option)end end));b.caption:SetWidth(630);b.caption:SetWordWrap(false);enable(b,not evaluate(option.disabled)and A.OperationAllowed(f.page,entry.key));row.button=b;y=y+36
  elseif kind=='toggle'then
   local b=remember(CreateFrame('CheckButton',nil,f.body));b:SetPoint('TOPLEFT',2,-y);b:SetSize(24,24);A.StyleControl(b,'check');b:SetChecked(evaluate(option.get)==true);b:SetScript('OnClick',function(self)option.set(nil,not not self:GetChecked());f.dirty=true end);enable(b,not evaluate(option.disabled))
   local label=remember(W.label(f.body,32,-y-5,615,text));row.button=b;y=y+36
  elseif kind=='input'or kind=='select'then
   remember(W.label(f.body,2,-y,650,text));y=y+23
   if kind=='select'then
    local values=evaluate(option.values)or {};local selected=evaluate(option.get);local b=remember(W.button(f.body,2,-y,650,tostring(values[selected]or T('Válassz…','Select…')),function()A.OpenManagementPicker(option)end));b.caption:SetWidth(630);b.caption:SetWordWrap(false);enable(b,not evaluate(option.disabled));row.button=b;y=y+36
   else
    local edit
    if option.multiline then local holder;holder,edit=textarea(f.body,650);remember(holder);holder:SetPoint('TOPLEFT',2,-y);y=y+174
    else edit=remember(W.edit(f.body,2,-y,650,'',function()end));y=y+36 end
    edit.filling=true;edit:SetText(tostring(evaluate(option.get)or ''));edit.filling=nil;edit:SetScript('OnEditFocusLost',function(self)inputCommit(option,self)end)
    edit:HookScript('OnTextChanged',function(self,user)if user then inputCommit(option,self)end end)
    if not option.multiline then edit:SetScript('OnEnterPressed',function(self)self:ClearFocus();inputCommit(option,self)end)end
    row.edit=edit;edit.lastCommitted=edit:GetText()
    A.SetEditEnabled(edit,not evaluate(option.disabled))
   end
  end
  row.height=y-row.y
 end
 f.cache[cacheKey]={widgets=f.widgets,controls=f.activeControls,height=math.max(530,y)};f.body:SetHeight(math.max(530,y));f.renderPage=f.page;f.language=A.Language();f.dirty=false;A.RebaseWindowInputs(f)
end
function A.OpenOperations(page)
 local f=panel or make();if page~=f.page then closeDialogs()end;for _,row in ipairs(f.widgets or {})do if row.edit then row.edit:ClearFocus()end end;f.page=page or 'raid';f.dirty=true;A.ShowManagementWindow(f);f.scroll:SetVerticalScroll(0);A.RefreshOperations();return f
end
