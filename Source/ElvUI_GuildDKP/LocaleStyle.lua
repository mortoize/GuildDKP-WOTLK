local _,A=...
local E=ElvUI[1]
local recentTranslations,recentOrder={},{}
function A.Language(announcement)
 local p=A.settings or {}
 local value=(announcement and p.announcementLanguage) or p.uiLanguage
 if value=='EN' or value=='enUS' then return 'EN' end
 return 'HU'
end
function A.Text(hu,en,announcement)
 if type(hu)=='string' and type(en)=='string' and #hu<=1024 then
  if not recentTranslations[hu] then if #recentOrder>=128 then recentTranslations[table.remove(recentOrder,1)]=nil end;recentOrder[#recentOrder+1]=hu end
  recentTranslations[hu]=en
 end
 return A.Language(announcement)=='EN' and en or hu
end
function A.RequiredReason(value)
 value=A.Trim(value)
 if value=='' or #value>240 or value:find('[%c|]') then return nil,A.Text('Legfeljebb 240 bájtos indok megadása kötelező.','A reason of at most 240 bytes is required.') end
 return value
end
function A.CharacterName(value)
 if type(value)~='string' then return nil end
 value=A.Trim(value)
 local name,realm=value:match('^([^%-]+)%-([^%-]+)$')
 if realm then
  local localRealm=(GetRealmName() or ''):gsub('%s',''):lower()
  if realm:gsub('%s',''):lower()~=localRealm then return nil end
  value=name
 end
 if #value<2 or #value>48 or not value:match('^[%a\128-\255]+$') then return nil end
 return value:lower()
end
local fontRoles={gold={215/255,181/255,109/255},blue={118/255,184/255,231/255}}
function A.StyleFont(font,role)
 if not font then return end
 if font.FontTemplate then font:FontTemplate(nil,nil,nil) end
 local c=fontRoles[role] or E.media and E.media.textcolor or HIGHLIGHT_FONT_COLOR
 if c and font.SetTextColor then font:SetTextColor(c.r or c[1],c.g or c[2],c.b or c[3]) end
 if A.LocalizeFont and font.GetObjectType and font:GetObjectType()=='FontString' then A.LocalizeFont(font) end
end
local fragments
local localizedOptions=setmetatable({},{__mode='k'})
local localizedFonts=setmetatable({},{__mode='k'})
function A.LocalizeText(value,announcement)
 if type(value)~='string' or A.Language(announcement)~='EN' then return value end
 if recentTranslations[value] then return recentTranslations[value] end
 local dictionary=A.LocaleEnglish or {};if dictionary[value] then return dictionary[value] end
 if not value:find('[\128-\255]') then return value end
 if #value>400 then return value end
 if not fragments then
  fragments={};for key in pairs(dictionary)do if key:find('[\128-\255]') and key:find('%s') then fragments[#fragments+1]=key end end
  table.sort(fragments,function(a,b)return #a>#b end)
 end
 for _,key in ipairs(fragments)do
  if value:find(key,1,true) then value=value:gsub(key:gsub('([%%%^%$%(%)%.%[%]%*%+%-%?])','%%%1'),function()return dictionary[key]end)end
 end
 return value
end
function A.LocalizeFont(font)
 if font.mgdkpLocalized or not font.SetText then return end
 local original=font.SetText;font.mgdkpLocalized=true
 font.SetText=function(self,value,...)localizedFonts[self]=value;return original(self,self.mgdkpNoTranslation and value or A.LocalizeText(value),...)end
 if font.GetText then font:SetText(font:GetText())end
end
function A.RefreshLocaleFonts()for font,value in pairs(localizedFonts)do font:SetText(value)end end
function A.LocalizeOptions(options)
 if not options or localizedOptions[options] then return options end
 localizedOptions[options]=true
 for _,key in ipairs({'name','desc','confirm'})do
  local original=options[key]
  if type(original)=='string' or type(original)=='function' then
   options[key]=function(info)return A.LocalizeText(type(original)=='function' and original(info)or original)end
  end
 end
 local values=options.values
 if type(values)=='table' or type(values)=='function' then
  options.values=function(info)
   local original=type(values)=='function' and values(info)or values;local result={}
   local roster=A.GetRoster and A.GetRoster()
   for key,value in pairs(original or {})do
    local member=roster and roster[A.Name(key)]
    result[key]=member and member.name==value and value or A.LocalizeText(value)
   end
   return result
  end
 end
 -- Keep GuildDKP's ordinary single-line inputs on the same native focus and
 -- parent-level contract as profile inputs; never patch the shared AceGUI.
 if options.type=='input'and not options.multiline and not options.dialogControl and not options.control then options.dialogControl='MortoizeGuildDKPProfileInput'end
 for _,child in pairs(options.args or {})do A.LocalizeOptions(child)end
 return options
end
function A.SyncEditBackdrop(frame,rebase)
 -- Ace3 reparents its EditBox under the skin backdrop. That backdrop has an
 -- explicit level, so moving only the widget wrapper can leave the input
 -- below its new scroll/content frame. Raw inputs have the opposite tree.
 if frame.mgdkpSyncingInput or not frame.GetFrameLevel then return end
 frame.mgdkpSyncingInput=true
 local backdrop=frame.backdrop
 local parent=frame.GetParent and frame:GetParent()
 -- Original 3.3.5's scroll renderer can draw a child Frame backdrop over
 -- EditBox glyphs/caret even when GetFrameLevel says it is lower. Match the
 -- native Ace3 skin: background in the content, input under that background.
 if backdrop and backdrop.GetParent and parent and(backdrop:GetParent()==frame or frame.mgdkpOwnInputBackdrop and parent~=backdrop)then
  backdrop:SetParent(parent);frame:SetParent(backdrop);parent=backdrop
  frame.mgdkpOwnInputBackdrop=true
 end
 local host=parent==backdrop and backdrop and backdrop:GetParent()or parent
 local minimum=host and host.GetFrameLevel and host:GetFrameLevel()+2 or 2
 if parent==backdrop and backdrop then minimum=minimum+1 end
 local level=rebase==true and minimum or math.max(frame:GetFrameLevel(),minimum)
 local function setBackdrop()
  if backdrop then
   if backdrop.EnableMouse then backdrop:EnableMouse(false)end
   if backdrop.GetFrameLevel and backdrop.SetFrameLevel and backdrop:GetFrameLevel()~=level-1 then backdrop:SetFrameLevel(level-1)end
  end
 end
 -- Parent first, child last. Native SetFrameLevel also moves descendants:
 -- raw EditBox -> backdrop is the reverse of Ace3 backdrop -> EditBox.
 if parent==backdrop then setBackdrop()end
 if frame.SetFrameLevel and frame:GetFrameLevel()~=level then frame:SetFrameLevel(level)end
 if parent~=backdrop then setBackdrop()end
 frame.mgdkpSyncingInput=nil
end
function A.UpdateEditFocus(frame,focused)
 -- Tint only our native skin border. Preserve the actual resting colour,
 -- including alpha, rather than assuming a particular ElvUI profile theme.
 local active=frame.mgdkpFocusBorder
 local backdrop=frame.mgdkpFocusSurface or frame.backdrop
 if active and (not focused or active.frame~=backdrop)then
  active.frame:SetBackdropBorderColor(unpack(active.color))
  frame.mgdkpFocusBorder=nil;active=nil
 end
 if focused and not active and backdrop and backdrop.GetBackdropBorderColor and backdrop.SetBackdropBorderColor then
  local r,g,b,a=backdrop:GetBackdropBorderColor()
  if r then
   frame.mgdkpFocusBorder={frame=backdrop,color={r,g,b,a or 1}}
   backdrop:SetBackdropBorderColor(unpack(fontRoles.blue))
  end
 end
end
function A.StyleControl(frame,kind,focusSurface)
 if not frame then return end
 if focusSurface then frame.mgdkpFocusSurface=focusSurface end
 local skin=E.GetModule and E:GetModule('Skins',true)
 if not frame.mgdkpNativeSkin and skin then
  local method=kind=='button' and 'HandleButton' or kind=='edit' and 'HandleEditBox' or kind=='check' and 'HandleCheckBox'
  if method and skin[method]and not(kind=='edit'and focusSurface)then
   -- EditBox regions also belong to the native text/caret/selection renderer.
   -- HandleEditBox already hides the named template decorations itself.
   if kind~='edit'and frame.StripTextures then frame:StripTextures() end
   skin[method](skin,frame,true);frame.mgdkpNativeSkin=true
  end
 end
 if frame.GetFontString then A.StyleFont(frame:GetFontString());local L=_G["ElvUI_GuildDKP_DocumentationLocale"];if kind=='button' and L then L:FitButton(frame)end end
 if kind=='edit'then
  if A.RegisterConfigurationInput then A.RegisterConfigurationInput(frame)end
  if frame.SetFontObject then frame:SetFontObject(ChatFontNormal or GameFontHighlight or 'ChatFontNormal')end
  A.StyleFont(frame)
  if frame.EnableMouse then frame:EnableMouse(true)end
  if frame.EnableKeyboard then frame:EnableKeyboard(true)end
  if frame.SetTextInsets then frame:SetTextInsets(5,5,3,3)end
  if frame.SetBlinkSpeed then frame:SetBlinkSpeed(.5)end
  A.SyncEditBackdrop(frame)
  A.UpdateEditFocus(frame,frame.HasFocus and frame:HasFocus()and frame:IsVisible())
  if not frame.mgdkpInputHooks then
   frame.mgdkpInputHooks=true
   frame:HookScript('OnMouseDown',function(self,button)if button=='LeftButton'and not self.mgdkpDisabled and self.SetFocus then self:SetFocus()end end)
   frame:HookScript('OnShow',function(self)if self.mgdkpOwnInputBackdrop then self.backdrop:Show()end;A.SyncEditBackdrop(self)end)
   frame:HookScript('OnShow',function(self)A.UpdateEditFocus(self,self:HasFocus())end)
   frame:HookScript('OnEditFocusGained',function(self)
    if self.mgdkpDisabled then self:ClearFocus();return end
    if A.FocusConfigurationInput then A.FocusConfigurationInput(self)end
    A.UpdateEditFocus(self,true)
   end)
   frame:HookScript('OnEditFocusLost',function(self)A.UpdateEditFocus(self,false)end)
   frame:HookScript('OnHide',function(self)self:ClearFocus();A.UpdateEditFocus(self,false)end)
   if hooksecurefunc then
    if frame.SetFrameLevel then hooksecurefunc(frame,'SetFrameLevel',A.SyncEditBackdrop)end
    if frame.SetParent then hooksecurefunc(frame,'SetParent',function(self)A.SyncEditBackdrop(self,true)end)end
    -- OnHide also fires for ancestor visibility changes. Mirror only explicit
    -- input Show/Hide calls, otherwise a hidden parent background deadlocks
    -- the input's subsequent OnShow when its window is reopened.
    if frame.Show then hooksecurefunc(frame,'Show',function(self)if self.mgdkpOwnInputBackdrop then self.backdrop:Show()end end)end
    if frame.Hide then hooksecurefunc(frame,'Hide',function(self)if self.mgdkpOwnInputBackdrop then self.backdrop:Hide()end end)end
   end
  end
 end
end
function A.SetEditEnabled(edit,allowed)
 edit.mgdkpDisabled=not allowed
 if not allowed then edit:ClearFocus()end
 edit:EnableMouse(allowed);if edit.EnableKeyboard then edit:EnableKeyboard(allowed)end;edit:SetAlpha(allowed and 1 or .45)
end
