from pathlib import Path
import sys,json,os
REPO=Path(__file__).resolve().parents[1]
R=REPO.parents[1];C=REPO.parent/'_ElvUI_WotLK';S=Path(os.environ.get('GDKP_TEST_SOURCE',str(REPO/'Source/ElvUI_GuildDKP')))
if not C.is_dir():C=R/'Upstream/ElvUI'
if len(sys.argv)>1:S=Path(sys.argv[1])
base=(REPO/'Development/test_bidder.py').read_text(encoding='utf-8-sig').split("l.execute('''\nchecks=0")[0]
ns={'__file__':str(REPO/'Development/test_bidder.py')};exec(compile(base,'bootstrap','exec'),ns)
l=ns['l']
l.execute('''
LibStub=nil
table.wipe=function(t) for k in pairs(t) do t[k]=nil end;return t end
geterrorhandler=function() return error end
local methods=getmetatable(UIParent).__index
function methods:GetWidth() return self.width or 400 end
function methods:GetHeight() return self.height or 26 end
function methods:SetParent(p) self.parent=p end
function methods:SetHeight(h) self.height=h end
function methods:SetWidth(w) self.width=w end
function methods:SetFrameLevel() end
function methods:GetFrameLevel() return 5 end
function methods:GetStringHeight() return 12 end
function methods:GetStringWidth() return #(self.text or '')*6 end
function methods:SetFont() end
function methods:GetFont() return 'Font',12,'' end
function methods:SetTextColor() end
function methods:SetJustifyV() end
function methods:SetDrawLayer() end
function methods:GetTexture() return nil end
function methods:SetVertexColor() end
GameFontHighlightSmall={GetFont=function() return 'Font',12,'' end}
A.settings=A.Settings()
''')
for p in [C/'ElvUI/Libraries/Ace3/LibStub/LibStub.lua',C/'ElvUI_OptionsUI/Libraries/Ace3/AceGUI-3.0/AceGUI-3.0.lua',C/'ElvUI_OptionsUI/Libraries/Ace3/AceGUI-3.0/widgets/AceGUIWidget-Label.lua']:
 l.execute(p.read_text(encoding='utf-8-sig'))
l.execute('''
A.RegisterCatalogProgressWidget()
local gui=LibStub('AceGUI-3.0')
assert(gui:GetWidgetVersion('MortoizeGuildDKPProgress'))
local w=gui:Create('MortoizeGuildDKPProgress')
w:SetFullWidth(true);w:SetText('Progress');w:SetFontObject(GameFontHighlightSmall)
assert(w.frame:GetHeight()==26 and A.catalogProgressHost==w.frame)
local f=NamedFrames.MortoizeGuildDKP_CatalogProgress
assert(f.parent==w.frame and f:IsShown())
gui:Release(w)
assert(not f:IsShown() and not A.catalogProgressHost)
local again=gui:Create('MortoizeGuildDKPProgress')
assert(again==w and f.parent==again.frame and f:IsShown())
gui:Release(again);assert(not f:IsShown())
''')
print('PASS actual AceGUI 3.0 + native Label: custom progress creation, height, embedding, release and pool reuse')
l.execute('''
local m=getmetatable(UIParent).__index
for _,k in ipairs({'SetToplevel','SetNormalTexture','SetPushedTexture','SetDisabledTexture','SetCheckedTexture',
 'SetHighlightFontObject','SetNormalFontObject','SetDisabledFontObject','SetHitRectInsets','SetTexCoord',
 'SetBlendMode','SetJustifyH','SetJustifyV','SetVertexColor','SetDrawLayer','SetTexture'}) do
 if not m[k] then m[k]=function() end end
end
function m:GetNormalTexture() return self:CreateTexture() end
function m:GetPushedTexture() return self:CreateTexture() end
function m:GetDisabledTexture() return self:CreateTexture() end
function m:SetFontString(s) self.fontString=s end
GameTooltip=CreateFrame('GameTooltip')
PlaySound=function() end
function GameTooltip:SetOwner(frame) self.owner=frame end
function GameTooltip:SetHyperlink(link) self.link=link end
''')
l.execute((C/'ElvUI_OptionsUI/Libraries/Ace3/AceGUI-3.0/widgets/AceGUIWidget-DropDown-Items.lua').read_text(encoding='utf-8-sig'))
l.execute('''
A.RegisterBidItemWidgets()
local gui=LibStub('AceGUI-3.0')
local w=gui:Create('MortoizeGuildDKPItem')
w:SetText('Upgrade');w.userdata.value=50363
w.frame.scripts.OnEnter(w.frame)
assert(GameTooltip.link=='item:50363' and GameTooltip.owner==w.frame and GameTooltip:IsShown())
w.frame.scripts.OnLeave(w.frame);assert(not GameTooltip:IsShown())
gui:Release(w)
local again=gui:Create('MortoizeGuildDKPItem');assert(again==w)
again.userdata.value=50364;again.frame.scripts.OnEnter(again.frame)
assert(GameTooltip.link=='item:50364','pooled dropdown tooltip uses the new item')
gui:Release(again)
local label=gui:Create('MortoizeGuildDKPItemLink')
label:SetText('|Hitem:50363:0:0|h[Item]|h · MS · MIN 10 / MAX 100 / STEP 10')
label.frame.scripts.OnEnter(label.frame)
assert(GameTooltip.link=='item:50363' and GameTooltip.owner==label.frame,'saved-row/selected-item hover')
label.frame.scripts.OnLeave(label.frame);assert(not GameTooltip:IsShown())
gui:Release(label)
''')
print('PASS actual native dropdown item and Label: item properties hover, leave, pool reuse and saved-item links')
l.execute('''
local m=getmetatable(UIParent).__index
for _,k in ipairs({'LockHighlight','UnlockHighlight','SetOrientation','SetThumbTexture','SetScrollChild','EnableMouseWheel','SetValueStep','SetVerticalScroll'}) do
 m[k]=function() end
end
function m:EnableMouse(v) self.mouseEnabled=v end
function m:SetJustifyH(v) self.justify=v end
function m:GetChildren() end
function m:GetTop() return 500 end
function m:GetBottom() return 0 end
function m:GetEffectiveScale() return 1 end
local create=CreateFrame
function CreateFrame(kind,name,parent,template)
 local f=create(kind,name,parent)
 if template=='UIDropDownMenuTemplate' then
  for _,suffix in ipairs({'Left','Middle','Right','Button','Text'}) do _G[name..suffix]=create('Frame',name..suffix,f) end
 end
 return f
end
''')
l.execute((C/'ElvUI_OptionsUI/Libraries/Ace3/AceGUI-3.0/widgets/AceGUIWidget-DropDown.lua').read_text(encoding='utf-8-sig'))
l.execute('''
local gui=LibStub('AceGUI-3.0')
local w=gui:Create('MortoizeGuildDKPItemSelect')
w:SetList({[50363]='Item 50363',[50364]='Item 50364'},nil,'MortoizeGuildDKPItem')
w:SetValue(50363)
assert(not w.frame.mouseEnabled and not w.dropdown.mouseEnabled,'tooltip must not enable non-click parent overlays')
assert(w.text.justify=='LEFT','selected item text left aligned')
local selected
w:SetCallback('OnValueChanged',function(_,_,value) selected=value end)
w.button:Click()
assert(w.open and w.pullout.frame:IsShown() and A.BidItemSelectorOpen(),'arrow opens actual native pullout')
local target
for _,entry in ipairs(w.pullout.items) do if entry.userdata.value==50364 then target=entry end end
assert(target,'choice exists');target.frame:Click()
assert(selected==50364 and w:GetValue()==50364 and not w.open,'click chooses item and closes dropdown')
w.button_cover:Click()
assert(w.open and w.pullout.frame:IsShown(),'full-width native button cover opens dropdown too')
w.button_cover:Click();assert(not w.open,'second click closes dropdown')
w:SetValue(50363)
w.button_cover.scripts.OnEnter(w.button_cover)
assert(GameTooltip.link=='item:50363','selected dropdown hover uses its current value')
w.button_cover.scripts.OnLeave(w.button_cover);assert(not GameTooltip:IsShown())
gui:Release(w);assert(not A.BidItemSelectorOpen(),'releasing selector clears open state')
local again=gui:Create('MortoizeGuildDKPItemSelect');assert(again==w)
again:SetList({[50364]='Item 50364'},nil,'MortoizeGuildDKPItem');again:SetValue(50364)
again.button_cover.scripts.OnEnter(again.button_cover)
assert(GameTooltip.link=='item:50364','pooled selected dropdown updates item')
gui:Release(again)
''')
print('PASS actual Dropdown/Pullout: selected item hover, item controls and release/reacquire')


l.execute('''
local m=getmetatable(UIParent).__index
function m:GetScript(k) return self.scripts[k] end
function m:GetParent() return self.parent end
function m:SetFocus() self.focused=true;if self.scripts.OnEditFocusGained then self.scripts.OnEditFocusGained(self) end end
function m:ClearFocus() self.focused=false end
function m:HasFocus() return self.focused==true end
function m:SetNumeric(v) self.numeric=v end
function m:SetFrameLevel(v) self.level=v end
function m:GetFrameLevel() return self.level or 5 end
function m:SetFrameStrata(v) self.strata=v end
function m:GetFrameStrata() return self.strata or 'MEDIUM' end
for _,k in ipairs({'SetAllPoints','SetFontObject','SetTextInsets','SetCursorPosition','HighlightText','SetPushedTextOffset','SetDisabledFontObject'}) do if not m[k] then m[k]=function() end end end
function m:SetHeight(v) local old=self.height;self.height=v;if old~=v and self.scripts.OnSizeChanged then self.scripts.OnSizeChanged(self,self:GetWidth(),v) end end
function m:SetWidth(v) local old=self.width;self.width=v;if old~=v and self.scripts.OnSizeChanged then self.scripts.OnSizeChanged(self,v,self:GetHeight()) end end
function m:SetText(v) local old=self.text;self.text=v;if old~=v and self.scripts.OnTextChanged then self.scripts.OnTextChanged(self) end end
GameFontHighlight=GameFontHighlightSmall;ChatFontNormal=GameFontHighlightSmall;OKAY='OK'
SetDesaturation=function() end;hooksecurefunc=function() end
''')
for file in ['AceGUIWidget-CheckBox.lua','AceGUIWidget-EditBox.lua']:
 l.execute((C/'ElvUI_OptionsUI/Libraries/Ace3/AceGUI-3.0/widgets'/file).read_text(encoding='utf-8-sig'))
l.execute('''
local m=getmetatable(UIParent).__index
function m:SetChecked(v) self.checked=v end
function m:GetChecked() return self.checked end
function m:SetSize(w,h) self.width=w;self.height=h end
A.Prefs=function() return A.settings end
A.settings.wishlist[50363]={MS={min=10,max=1000,step=10,auto=true},OS={min=10,max=500,step=10,auto=false}}
A.PlayerSession=function() end
local picked
A.BidWatchOptions(function(id,spec) picked=id..spec end)
local gui=LibStub('AceGUI-3.0')
local row=gui:Create('MortoizeGuildDKPWatchRow');row:SetText('50363')
local host=CreateFrame('Frame');host:SetFrameLevel(20);host:SetFrameStrata('FULLSCREEN_DIALOG');row.frame:SetParent(host);row.frame.scripts.OnShow(row.frame)
assert(row.cells.MS.check.mouseEnabled and row.cells.OS.check.mouseEnabled,'native checkbox hit surfaces enabled')
assert(row.cells.MS.check:GetFrameLevel()>row.frame:GetFrameLevel() and row.cells.MS.check:GetFrameStrata()=='FULLSCREEN_DIALOG','controls stay above their options parent')
for _,width in ipairs({400,700,1100}) do
 row:OnWidthSet(width)
 assert(row.frame:GetHeight()==32 and row.frame.height==32,'native frame and layout cache reserve exactly one row')
 for _,spec in ipairs({'MS','OS'}) do
  local cell=row.cells[spec]
  assert(cell.edit.point[4]+cell.edit.width<=width and cell.edit.point[5]==-2,'columns contained in one row')
 end
end
assert(row.cells.MS.control:GetValue() and not row.cells.OS.control:GetValue(),'separate MS and OS flags')
row.cells.MS.check.scripts.OnMouseDown(row.cells.MS.check);row.cells.MS.check.scripts.OnMouseUp(row.cells.MS.check)
assert(not A.settings.wishlist[50363].MS.auto and not row.cells.MS.control:GetValue(),'native mouse gesture switches existing auto OFF')
row.cells.MS.check.scripts.OnMouseDown(row.cells.MS.check);row.cells.MS.check.scripts.OnMouseUp(row.cells.MS.check)
assert(A.settings.wishlist[50363].MS.auto,'native mouse gesture switches auto back ON')
assert(row.cells.MS.caption:GetText():find('1000',1,true) and row.cells.OS.caption:GetText():find('500',1,true),'both limits in the same row')
row.cells.OS.check.scripts.OnMouseDown(row.cells.OS.check);row.cells.OS.check.scripts.OnMouseUp(row.cells.OS.check);assert(A.settings.wishlist[50363].OS.auto,'OS checkbox saves')
row.cells.MS.edit:Click();assert(A.watchInlineEditor.spec=='MS' and row.editor.frame:IsShown() and row.frame:GetHeight()==154,'in-place MS editor expands its own row')
row.editor.fields.min.editbox.scripts.OnTabPressed(row.editor.fields.min.editbox)
assert(row.editor.fields.max.editbox:HasFocus(),'Tab focuses next native field')
row.editor.fields.max.editbox:SetText('777');row.editor.fields.max.editbox.scripts.OnEnterPressed(row.editor.fields.max.editbox)
assert(A.settings.wishlist[50363].MS.max==777 and not A.watchInlineEditor and row.frame:GetHeight()==32,'in-place Save commits and collapses')
row.frame:Show();row.cells.MS.edit:Click();row.editor.fields.max.editbox:SetText('888')
assert(A.watchInlineEditor.rule.max==888 and A.BidderUIBusy(),'typed draft persists and protects editor from background refresh')
row:SetText('50363');assert(row.editor.fields.max:GetText()=='888','re-render preserves unsaved draft')
row.editor.fields.max.editbox.scripts.OnEscapePressed(row.editor.fields.max.editbox);assert(A.settings.wishlist[50363].MS.max==777,'Escape cancels without overwriting saved MAX')
row.cells.OS.edit:Click();assert(A.watchInlineEditor.spec=='OS','OS editor target')
row.editor.fields.max:SetText('250');row.editor.cancel:Click()
assert(A.settings.wishlist[50363].OS.max==500 and not A.watchInlineEditor,'Cancel leaves saved values intact')
row.cells.OS.edit:Click();row.editor.remove:Click()
assert(not A.settings.wishlist[50363].OS and A.settings.wishlist[50363].MS,'in-place Delete removes only selected spec')
row.itemButton.scripts.OnEnter(row.itemButton);assert(GameTooltip.link=='item:50363','single item name has properties tooltip')
gui:Release(row)
A.settings.wishlist[50364]={MS={min=10,max=200,step=10,auto=false}}
local reused=gui:Create('MortoizeGuildDKPWatchRow');assert(reused==row);reused:SetText('50364')
assert(not reused.cells.OS.control.disabled and not reused.cells.OS.control:GetValue() and reused.cells.OS.caption:GetText():find('(új)',1,true),'missing spec is explicitly switchable with visible default amounts')
reused.cells.OS.check.scripts.OnMouseDown(reused.cells.OS.check);reused.cells.OS.check.scripts.OnMouseUp(reused.cells.OS.check)
assert(A.settings.wishlist[50364].OS.auto and A.settings.wishlist[50364].OS.max==100,'first OS toggle creates explicit scoped rule with defaults')
reused.cells.OS.edit:Click();assert(A.watchInlineEditor.id==50364 and A.watchInlineEditor.spec=='OS','pooled row edits its new item in place')
reused.editor.fields.min:SetText('10');reused.editor.fields.max:SetText('300');reused.editor.fields.step:SetText('10');reused.editor.save:Click()
assert(A.settings.wishlist[50364].OS.max==300,'missing OS rule can be created in place')
local pooledInput=reused.editor.fields.max.editbox
reused.remove:Click();assert(not A.settings.wishlist[50364],'row delete removes the entire item')
gui:Release(reused);assert(pooledInput.numeric==false,'numeric-only mode restored before generic input pooling')
''')
print('PASS single-line deduplicated watch row: geometry, MS/OS controls, edit/tooltip and pool reuse')
l.execute('''
local gui=LibStub('AceGUI-3.0')
A.settings.wishlist[50364]={MS={min=10,max=200,step=10,auto=false}}
local a=gui:Create('MortoizeGuildDKPWatchRow');a:SetText('50363')
local b=gui:Create('MortoizeGuildDKPWatchRow');b:SetText('50364')
assert(a~=b and a.frame~=b.frame and a.bidItem==50363 and b.bidItem==50364,'concurrent rows cannot alias the same pooled widget')
gui:Release(a);gui:Release(b)
''')
print('PASS in-place save/cancel/spec-delete/item-delete, draft preservation and distinct simultaneous rows')
l.execute('''
local m=getmetatable(UIParent).__index
function m:GetParent() return self.parent end
function m:SetBackdropBorderColor(...) self.borderColor={...} end
function m:GetBackdropBorderColor() return unpack(self.borderColor or {0.4,0.4,0.4,1}) end
''')
l.execute((C/'ElvUI_OptionsUI/Libraries/Ace3/AceGUI-3.0/widgets/AceGUIContainer-InlineGroup.lua').read_text(encoding='utf-8-sig'))
l.execute('''
local gui=LibStub('AceGUI-3.0');local group=gui:Create('InlineGroup')
group:SetTitle('Figyelés beállítása')
local title=gui:Create('MortoizeGuildDKPItemLink');title:SetText('item:50363');group:AddChild(title)
title.frame.scripts.OnShow(title.frame)
assert(group.content:GetParent().borderColor[1]==(A.AcquireSectionBorder and 215/255 or 0.84),'visible native InlineGroup border is highlighted')
gui:Release(group)
''')
print('PASS native InlineGroup: highlighted separate watch settings frame')

l.execute("""
A.RegisterLMSections()
local gui=LibStub('AceGUI-3.0');local group=gui:Create('InlineGroup');group:SetTitle('Lootkiosztás')
local border=group.content:GetParent();local old={border:GetBackdropBorderColor()}
local marker=gui:Create('MortoizeGuildDKPSection');marker:SetText(' ');group:AddChild(marker)
marker.frame.scripts.OnShow(marker.frame)
assert(border.borderColor[1]==(A.AcquireSectionBorder and 215/255 or 0.84) and border.borderColor[2]==(A.AcquireSectionBorder and 181/255 or 0.71),'LM sections have visible native gold border')
gui:Release(group)
assert(border.borderColor[1]==old[1] and border.borderColor[2]==old[2],'LM border restored when native widgets return to pool')
""")
print('PASS native LM framed section: gold border and pooled-state restoration')
