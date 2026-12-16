-- Select only at the native constructor boundary; base retains its semantic kind.
local function MortoizeNativeWidget(gui,kind)
 if gui and gui.GetWidgetVersion and gui:GetWidgetVersion(kind..'-ElvUI')then return kind..'-ElvUI'end
 return kind
end
local _,A=...
local inputs=setmetatable({},{__mode='k'})
local stageLabels=setmetatable({},{__mode='k'})
function A.RefreshStageMaximums()
 for widget in pairs(stageLabels)do local arg=widget.userdata and widget.userdata.option and widget.userdata.option.arg
  if arg and arg.stageText and widget.frame:IsVisible()then widget:SetText(arg.stageText())end
 end
end
function A.RegisterConfigurationInput(edit)inputs[edit]=true end
function A.FocusConfigurationInput(edit)
 -- Raw runtime fields and pooled AceGUI fields share one addon-owned focus
 -- boundary. Do not rely on C SetFocus to commit/blur the previous editor.
 for other in pairs(inputs)do if other~=edit and other.HasFocus and other:HasFocus()then other:ClearFocus()end end
end
function A.RebaseWindowInputs(root)
 for edit in pairs(inputs)do
  local parent=edit
  while parent and parent~=root do parent=parent.GetParent and parent:GetParent()end
  if parent==root then A.SyncEditBackdrop(edit,true)end
 end
end
function A.ConfigurationHasFocus()
 for edit in pairs(inputs)do if edit.HasFocus and edit:HasFocus()and(not edit.IsVisible or edit:IsVisible())then return true end end
 local gui=LibStub and LibStub('AceGUI-3.0',true);local w=gui and gui.FocusedWidget
 return w and w.editbox and w.editbox:HasFocus()or false
end
local loader=CreateFrame('Frame');loader:RegisterEvent('ADDON_LOADED')
loader:SetScript('OnEvent',function(_,_,name)if name=='ElvUI_Options'then A.RegisterProfileWidgets()end end)
function A.CommitProfileInputs()
 for edit in pairs(inputs)do if edit.HasFocus and edit:HasFocus()then edit:ClearFocus()end end
end
function A.RegisterProfileWidgets()
 local gui=LibStub and LibStub('AceGUI-3.0',true);if not gui then return end
 if not gui:GetWidgetVersion('MortoizeGuildDKPStageMaximum')then
  gui:RegisterWidgetType('MortoizeGuildDKPStageMaximum',function()
   local w=gui:Create('Label');w.type='MortoizeGuildDKPStageMaximum';local acquire,release=w.OnAcquire,w.OnRelease
   w.OnAcquire=function(self)acquire(self);A.StyleFont(self.label);stageLabels[self]=true end
   w.OnRelease=function(self)stageLabels[self]=nil;if release then release(self)end end
   return w
  end,1)
 end
 if (gui:GetWidgetVersion('MortoizeGuildDKPProfileInput')or 0)<2 then
 gui:RegisterWidgetType('MortoizeGuildDKPProfileInput',function()
  -- Keep the native wrapper, focus manager and pooling contract intact.
  local w=gui:Create(MortoizeNativeWidget(gui,'EditBox'));w.type='MortoizeGuildDKPProfileInput'
  local acquire,release,setParent=w.OnAcquire,w.OnRelease,w.SetParent
  w.SetParent=function(self,parent)setParent(self,parent);A.SyncEditBackdrop(self.editbox,true)end
  w.frame:HookScript('OnShow',function()A.SyncEditBackdrop(w.editbox)end)
  w.OnAcquire=function(self)
   acquire(self);A.StyleControl(self.editbox,'edit');A.StyleFont(self.label)
   inputs[self.editbox]=true
   self:SetCallback('OnTextChanged',function(widget,_,text)
    local option=widget.userdata and widget.userdata.option;local arg=option and option.arg
    if arg and arg.profileInput then widget:DisableButton(true);arg.profileInput(text)end
   end)
  end
  w.OnRelease=function(self)inputs[self.editbox]=nil;release(self)end
  return w
 end,2)
 end
 if not gui:GetWidgetVersion('MortoizeGuildDKPConsumableCheck')then
  gui:RegisterWidgetType('MortoizeGuildDKPConsumableCheck',function()
   local w=gui:Create('CheckBox');w.type='MortoizeGuildDKPConsumableCheck'
   local acquire=w.OnAcquire;w.OnAcquire=function(self)acquire(self);A.StyleFont(self.text)end
   w.frame:HookScript('OnEnter',function()
    local option=w.userdata and w.userdata.option;local item=option and option.arg and option.arg.item
    if item then A.ShowBidItemTooltip(w.frame,item)end
   end)
   w.frame:HookScript('OnLeave',function()GameTooltip:Hide()end)
   return w
  end,1)
 end
end
