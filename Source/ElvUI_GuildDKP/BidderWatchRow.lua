local function __m(value) local L=_G["ElvUI_GuildDKP_DocumentationLocale"];return L and L:Source(value)or value end
local _,A=...
function A.RegisterWatchRowWidget()
 local gui=LibStub and LibStub('AceGUI-3.0',true)
 if not gui then return end
 if not gui:GetWidgetVersion('MortoizeGuildDKPWatchHeader')then
  gui:RegisterWidgetType('MortoizeGuildDKPWatchHeader',function()
   local root=CreateFrame('Frame',nil,UIParent);local w={type='MortoizeGuildDKPWatchHeader',frame=root,texts={}}
   for i=1,3 do local text=root:CreateFontString(nil,'OVERLAY','GameFontNormalSmall');A.StyleFont(text,'gold');text:SetJustifyH('LEFT');w.texts[i]=text end
   local function layout(self,width)width=math.max(300,width or root:GetWidth()or 600);local item=(width-28)*.36;local col=(width-28-item)/2;self.texts[1]:SetPoint('TOPLEFT',root,'TOPLEFT',4,-4);self.texts[1]:SetWidth(item-8);for i=2,3 do self.texts[i]:SetPoint('TOPLEFT',root,'TOPLEFT',item+(i-2)*col+4,-4);self.texts[i]:SetWidth(col-8)end;for _,text in ipairs(self.texts)do text:SetHeight(34)end;self:SetHeight(40)end
   w.OnAcquire=function(self)self.texts[1]:SetText(__m('Item'));self.texts[2]:SetText(A.Text('MS automata\nMIN/MAX/STEP','MS auto\nMIN/MAX/STEP'));self.texts[3]:SetText(A.Text('OS automata\nMIN/MAX/STEP','OS auto\nMIN/MAX/STEP'));layout(self)end
   w.SetText=function()end;w.OnWidthSet=layout;w.OnRelease=function()end;w.SetFont=function()end;w.SetFontObject=function()end
   return gui:RegisterAsWidget(w)
  end,1)
 end
 if (gui:GetWidgetVersion('MortoizeGuildDKPWatchRow')or 0)>=4 then return end
 gui:RegisterWidgetType('MortoizeGuildDKPWatchRow',function()
  local root=CreateFrame('Frame',nil,UIParent);root:Hide();root:EnableMouse(false)
  local pane=CreateFrame('Frame',nil,root);pane:EnableMouse(false)
  local w={type='MortoizeGuildDKPWatchRow',frame=root,cells={},editor={frame=pane,fields={}}}
  local update,layout,save,cancel
  local function text(parent,value)
   local f=parent:CreateFontString(nil,'OVERLAY','GameFontNormalSmall');f:SetJustifyH('LEFT');f:SetWordWrap(false);A.StyleFont(f);f:SetText(value or '');return f
  end
  local function button(parent,value,click)
   local b=CreateFrame('Button',nil,parent);b:EnableMouse(true)
   if b.RegisterForClicks then b:RegisterForClicks('LeftButtonUp') end
   if b.SetTemplate then b:SetTemplate('Default') end
   b.caption=text(b,value);b.caption:SetPoint('LEFT',b,'LEFT',4,0);b.caption:SetPoint('RIGHT',b,'RIGHT',-4,0);b:SetScript('OnClick',click);A.StyleControl(b,'button');return b
  end
  local function reflow() if w.parent and w.parent.DoLayout then w.parent:DoLayout() end end
  local function open(spec)
   if not w.bidItem then return end
   A.OpenInlineWatch(w.bidItem,spec);update(w);reflow()
   w.editor.fields.max:SetFocus();w.editor.fields.max:HighlightText()
  end
  w.itemButton=button(root,'',function() open(A.Prefs().bidderEditSpec or 'MS') end)
  w.itemButton:SetScript('OnEnter',function(self) A.ShowBidItemTooltip(self,w.bidItem) end)
  w.itemButton:SetScript('OnLeave',function() GameTooltip:Hide() end)
  w.remove=button(root,'×',function() if w.bidItem then A.RemoveBidWatch(w.bidItem) end end)
  w.editButtons={}
  for _,kind in ipairs({'MS','OS'}) do local spec=kind;w.editButtons[spec]=button(root,'Szerk.',function() open(spec) end) end
  if pane.SetTemplate then pane:SetTemplate('Default') end
  A.StyleSection(pane)
  w.editor.title=text(pane);w.editor.title:SetPoint('TOPLEFT',pane,'TOPLEFT',10,-6);w.editor.title:SetPoint('TOPRIGHT',pane,'TOPRIGHT',-10,-6)
  save=function()
   local state=A.watchInlineEditor;if not state or state.id~=w.bidItem then return end
   local rule=A.Copy(state.rule);for key,field in pairs(w.editor.fields) do rule[key]=tonumber(field:GetText()) end
   local ok,why=A.SaveBidWatch(state.id,state.spec,rule)
   if not ok then w.editor.title:SetText(why) elseif w.bidItem==state.id then update(w);reflow() end
  end
  cancel=function()
   for _,field in pairs(w.editor.fields) do field:ClearFocus() end
   A.watchInlineEditor=nil;update(w);reflow();A.NotifyBidderConfiguration(true)
  end
  w.editor.save=button(pane,'Mentés',save);w.editor.cancel=button(pane,'Mégse',cancel)
  w.editor.remove=button(pane,'Spec törlése',function()
   local state=A.watchInlineEditor
   if state and state.id==w.bidItem then A.RemoveBidWatch(state.id,state.spec);if w.bidItem==state.id then update(w);reflow() end end
  end)
  local function levels()
   local parent=root.GetParent and root:GetParent()
   if parent and parent.GetFrameLevel then root:SetFrameLevel(parent:GetFrameLevel()+1) end
   local level=root:GetFrameLevel();pane:SetFrameLevel(level+1)
   w.itemButton:SetFrameLevel(level+2);w.remove:SetFrameLevel(level+2)
   for _,cell in pairs(w.cells) do cell.control.frame:SetFrameLevel(level+2);cell.edit:SetFrameLevel(level+2) end
   for _,field in pairs(w.editor.fields) do field.frame:SetFrameLevel(level+2);field.editbox:SetFrameLevel(level+3) end
   for _,b in ipairs({w.editor.save,w.editor.cancel,w.editor.remove}) do b:SetFrameLevel(level+3) end
   local strata=parent and parent.GetFrameStrata and parent:GetFrameStrata()
   if strata then
    root:SetFrameStrata(strata);pane:SetFrameStrata(strata);w.itemButton:SetFrameStrata(strata);w.remove:SetFrameStrata(strata)
    for _,cell in pairs(w.cells) do cell.control.frame:SetFrameStrata(strata);cell.edit:SetFrameStrata(strata) end
    for _,field in pairs(w.editor.fields) do field.frame:SetFrameStrata(strata);field.editbox:SetFrameStrata(strata) end
    for _,b in ipairs({w.editor.save,w.editor.cancel,w.editor.remove}) do b:SetFrameStrata(strata) end
   end
  end
  layout=function(self,width)
   if self.layingOut then return end;self.layingOut=true
   width=math.max(1,width or root:GetWidth())
   local state=A.watchInlineEditor;local expanded=state and state.id==self.bidItem
   self:SetHeight(expanded and 154 or 32)
   local content=width-28;local itemWidth=content*0.36;local col=(content-itemWidth)/2
   self.itemButton:ClearAllPoints();self.itemButton:SetPoint('TOPLEFT',root,'TOPLEFT',0,-2);self.itemButton:SetSize(math.max(1,itemWidth-5),28)
   self.remove:ClearAllPoints();self.remove:SetPoint('TOPLEFT',root,'TOPLEFT',width-24,-2);self.remove:SetSize(22,28)
   for i,spec in ipairs({'MS','OS'}) do
    local cell=self.cells[spec];local x=itemWidth+(i-1)*col
    if cell then
     cell.control.frame:ClearAllPoints();cell.control.frame:SetPoint('TOPLEFT',root,'TOPLEFT',x,-2)
     cell.control:SetWidth(math.max(1,col-52));cell.control:SetHeight(28)
     cell.edit:ClearAllPoints();cell.edit:SetPoint('TOPLEFT',root,'TOPLEFT',x+col-48,-2);cell.edit:SetSize(44,28)
    end
   end
   pane:ClearAllPoints();pane:SetPoint('TOPLEFT',root,'TOPLEFT',0,-34);pane:SetSize(width,118)
   for i,key in ipairs({'min','max','step'}) do
    local field=self.editor.fields[key]
    if field then field.frame:ClearAllPoints();field.frame:SetPoint('TOPLEFT',pane,'TOPLEFT',10+(i-1)*(width-20)/3,-25);field:SetWidth(math.max(1,(width-20)/3-12));field:SetHeight(44) end
   end
   for i,b in ipairs({self.editor.save,self.editor.cancel,self.editor.remove}) do b:ClearAllPoints();b:SetPoint('TOPLEFT',pane,'TOPLEFT',10+(i-1)*92,-82);b:SetSize(i==3 and 112 or 84,26) end
   if expanded then pane:Show() else
    for _,field in pairs(self.editor.fields) do field:ClearFocus() end
    pane:Hide()
   end
   levels();self.layingOut=nil
  end
  update=function(self)
   self.itemButton.caption:SetText(self.bidItem and A.Label(self.bidItem) or '')
   local rules=self.bidItem and A.Prefs().wishlist[self.bidItem]
   for _,spec in ipairs({'MS','OS'}) do
    local cell=self.cells[spec];local rule=rules and rules[spec]
    if cell then cell.control:SetLabel(self.bidItem and A.BidWatchSummary(self.bidItem,spec) or spec);cell.control:SetValue(rule and rule.auto==true or false);cell.control:SetDisabled(self.disabled or not self.bidItem) end
   end
   local state=A.watchInlineEditor
   if state and state.id==self.bidItem then
    A.watchEditorWidget=self;self.filling=true;self.editor.title:SetText(__m('Figyelés · ')..state.spec..__m(' · Enter: mentés · Esc: mégse'))
    for key,field in pairs(self.editor.fields) do local value=tostring(state.rule[key] or '');if field:GetText()~=value then field:SetText(value) end end
    self.filling=nil
   end
   layout(self)
  end
  w.OnAcquire=function(self)
   A.RegisterProfileWidgets()
   self.disabled=false;self.bidItem=nil;self.cells={};self.editor.fields={}
   for _,kind in ipairs({'MS','OS'}) do
    local spec=kind;local control=gui:Create('CheckBox')
    control.frame:SetParent(root);control.parent=self;control.frame:EnableMouse(true);control.frame:Show();self.editButtons[spec]:Show()
    control:SetCallback('OnValueChanged',function(_,_,value) if self.bidItem then A.SetWatchAuto(self.bidItem,spec,value==true) end end)
    self.cells[spec]={control=control,check=control.frame,caption=control.text,edit=self.editButtons[spec]}
   end
   for _,kind in ipairs({'min','max','step'}) do
    local key=kind;local field=gui:Create('MortoizeGuildDKPProfileInput');field.frame:SetParent(pane);field.parent=self;field.frame:Show()
    field:SetLabel(({min='MIN',max='MAX',step='STEP'})[key]);field:DisableButton(true);field:SetMaxLetters(7)
    if field.editbox.SetNumeric then field.editbox:SetNumeric(true) end
    field:SetCallback('OnTextChanged',function(_,_,value) local state=A.watchInlineEditor;if not self.filling and state and state.id==self.bidItem then state.rule[key]=tonumber(value) end end)
    field:SetCallback('OnEnterPressed',function() save();return true end)
    field.gdkpScripts={escape=field.editbox:GetScript('OnEscapePressed'),tab=field.editbox:GetScript('OnTabPressed')}
    field.editbox:SetScript('OnEscapePressed',cancel)
    field.editbox:SetScript('OnTabPressed',function() local nextKey=({min='max',max='step',step='min'})[key];self.editor.fields[nextKey]:SetFocus();self.editor.fields[nextKey]:HighlightText() end)
    self.editor.fields[key]=field
   end
   update(self)
  end
  w.OnRelease=function(self)
   if A.watchEditorWidget==self then A.watchEditorWidget=nil end;self.bidItem=nil
   for _,cell in pairs(self.cells) do gui:Release(cell.control);cell.edit:Hide() end
   for _,field in pairs(self.editor.fields) do
    field.editbox:SetScript('OnEscapePressed',field.gdkpScripts.escape);field.editbox:SetScript('OnTabPressed',field.gdkpScripts.tab);field.gdkpScripts=nil
    if field.editbox.SetNumeric then field.editbox:SetNumeric(false) end
    gui:Release(field)
   end
   self.cells={};self.editor.fields={};pane:Hide();if GameTooltip then GameTooltip:Hide() end
  end
  w.SetText=function(self,value) self.bidItem=A.ItemID(value);update(self) end
  w.SetDisabled=function(self,value) self.disabled=value==true;update(self) end
  w.SetFont=function() end;w.SetFontObject=function() end;w.OnWidthSet=layout
  root:SetScript('OnShow',levels)
  return gui:RegisterAsWidget(w)
 end,4)
end
