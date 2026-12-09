-- Primitive-only fixture. Native Movers.lua and Config.lua execute unchanged.
local m=getmetatable(UIParent).__index
NativeCombat=false
function InCombatLockdown()return NativeCombat end
function IsShiftKeyDown()return false end
function IsControlKeyDown()return false end
function IsAltKeyDown()return false end
local rawCreate=CreateFrame
function m:GetScript(event)return self.scripts[event]end
function CreateFrame(kind,name,parent,template)
 local f=rawCreate(kind,name,parent);if name then _G[name]=f end
 if template=='OptionsCheckButtonTemplate'or template=='OptionsButtonTemplate'then
  _G[name..'Text']=f:CreateFontString(nil,'OVERLAY','GameFontNormal')
 end
 if name=='ElvUIMoverPopupWindow'then PopupCreates=(PopupCreates or 0)+1 end
 return f
end
function m:Size(w,h)self:SetSize(w,h or w)end
function m:Point(point,anchor,relative,x,y)
 if type(anchor)=='number'then y=relative;x=anchor;anchor=self.parent or UIParent;relative=point
 elseif type(relative)=='number'then y=x;x=relative;relative=point end
 if type(anchor)=='string'then anchor=_G[anchor]end
 self.point={point,anchor or self.parent or UIParent,relative or point,x or 0,y or 0}
end
m.SetPoint=m.Point
function m:GetSize()return self:GetWidth(),self:GetHeight()end
function m:GetFrameLevel()return self.level or (self.parent and self.parent:GetFrameLevel()+1)or 0 end
function m:GetFrameStrata()return self.strata or (self.parent and self.parent:GetFrameStrata())or 'BACKGROUND'end
function m:EnableMouse(value)self.mouseEnabled=value end
function m:SetFrameLevel(v)self.level=v end
function m:SetFontString(fs)self.fontString=fs end
function m:FontTemplate()self:SetFont('Fonts\FRIZQT__.TTF',12,'')end
function m:SetFontObject()self.fontSet=true end
function m:CreateShadow()self.shadow=rawCreate('Frame',nil,self)end
function m:StartMoving()self.moving=true end
function m:StopMovingOrSizing()self.moving=false end
function m:GetCenter()if self==UIParent then return 960,540 end;return 1200,700 end
function m:GetLeft()return self:GetCenter()-self:GetWidth()/2 end
function m:GetRight()if self==UIParent then return 1920 end;return self:GetCenter()+self:GetWidth()/2 end
function m:GetTop()if self==UIParent then return 1080 end;local _,y=self:GetCenter();return y+self:GetHeight()/2 end
function m:GetBottom()local _,y=self:GetCenter();return y-self:GetHeight()/2 end
for _,name in ipairs({'SetScale','SetTemplate','SetToplevel','EnableMouseWheel','SetTextColor','SetJustifyV','SetUserPlaced','HighlightText','SetBlendMode','SetDrawLayer'})do m[name]=function()end end
function m:GetAlpha()return 1 end
function m:Show()local hidden=self.hidden;self.hidden=false;if hidden and self.scripts.OnShow then self.scripts.OnShow(self)end end
function m:Hide()local shown=not self.hidden;self.hidden=true;if shown and self.scripts.OnHide then self.scripts.OnHide(self)end end
local function noop()end
function UIDropDownMenu_Initialize()end
function UIDropDownMenu_SetSelectedValue()end
function EditBox_ClearFocus(f)f:ClearFocus()end
function strsplit(delimiter,text)
 local parts,start={},1
 while true do local pos=text:find(delimiter,start,true);if not pos then parts[#parts+1]=text:sub(start);break end;parts[#parts+1]=text:sub(start,pos-1);start=pos+#delimiter end
 return unpack(parts)
end
strupper=string.upper
RESET='Reset';ALL='All';GENERAL='General'
local E=ElvUI[1]
E.UIParent=UIParent;E.db={movers={},general={stickyFrames=false},gridSize=32,layoutSetting='ALL'}
E.media={rgbvaluecolor={.46,.72,.9}};E.snapBars={};E.LayoutMoverPositions={ALL={}}
E.Libs={SimpleSticky={StartMoving=function(_,f)StickyStarts=(StickyStarts or 0)+1;f:StartMoving()end,StopMoving=function(_,f)StickyStops=(StickyStops or 0)+1;f:StopMovingOrSizing()end}}
local S={HandleCheckBox=noop,HandleButton=noop,HandleEditBox=noop,HandleNextPrevButton=noop,HandleScrollBar=noop}
function S:HandleDropDownBox(f)f.backdrop=rawCreate('Frame',nil,f)end
function E:GetModule(name)if name=='Skins'then return S end end
function E:Round(n)return math.floor(n+.5)end
function E:GetXYOffset()return 4,4 end
function E:Print()end
function E:UIFrameFadeIn()end
function E:UIFrameFadeOut()end
NativeLocale=setmetatable({},{__index=function(_,k)return k end})
function E:Grid_Show()ElvUIGrid=ElvUIGrid or CreateFrame('Frame','ElvUIGrid',UIParent);ElvUIGrid:Show()end
function E:Grid_Hide()if ElvUIGrid then ElvUIGrid:Hide()end end
