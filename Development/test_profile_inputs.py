"""Actual AceGUI EditBox/FocusManager and ElvUI skin Lua; frames remain mocks."""
from pathlib import Path
import runpy

root=Path(__file__).resolve().parents[1]
ns=runpy.run_path(str(root/'Development/test_editbox_native.py'))
l=ns['l']
l.execute(r'''
checks=0;function check(v,m)checks=checks+1;assert(v,m)end
A.CommitProfileInputs();A.watchInlineEditor=nil;A.watchEditorWidget=nil
local gui=LibStub('AceGUI-3.0');gui:ClearFocus();A.RegisterProfileWidgets()
local options=A.RLRoleOptions().args.templates.args.boss.args.defaults.args
local normal=gui:Create('MortoizeGuildDKPProfileInput');normal.userdata.option=options.baseNM
local heroic=gui:Create('MortoizeGuildDKPProfileInput');heroic.userdata.option=options.baseHC
local host=CreateFrame('Frame',nil,UIParent);host:SetFrameLevel(100);host:Show()
normal.frame:SetParent(host);heroic.frame:SetParent(host);normal.frame:Show();heroic.frame:Show()
normal:SetText(options.baseNM.get());heroic:SetText(options.baseHC.get())
normal:SetFocus();normal.editbox:SetText('41')
check(gui.FocusedWidget==normal and normal.editbox:HasFocus()and A.BidderUIBusy(),'native FocusManager owns the input and busy guard sees it')
check(A.ProfileEditor('raid').modes.NM.boss=='41','actual native OnTextChanged stages typed value without Enter')
check(normal.editbox.fontSet and normal.editbox.fontSize==13 and normal.editbox.backdrop:GetFrameLevel()<normal.editbox:GetFrameLevel(),'profile font and original native skin preserve input geometry')
local original=LibStub;local calls=0
LibStub=function(name,silent)if name=='AceConfigRegistry-3.0-ElvUI'then return {NotifyChange=function()calls=calls+1 end}end;return original(name,silent)end
A.NotifyBidderConfiguration(true);check(calls==0 and normal.editbox:HasFocus(),'even immediate background notification cannot rebuild a focused editor')
heroic:SetFocus();heroic.editbox:SetText('73')
check(not normal.editbox:HasFocus()and heroic.editbox:HasFocus(),'native focus handover keeps exactly one focused editor')
A.CommitProfileInputs();check(not A.BidderUIBusy(),'explicit save ends editing before requesting a redraw')
check(A.SaveProfile('raid')and A.SelectedProfile('raid').modes.NM.boss==41 and A.SelectedProfile('raid').modes.HC.boss==73,'one save commits both typed fields with no Enter')
A.NotifyBidderConfiguration(true);check(calls==1,'deferred configuration can refresh after focus leaves')
LibStub=original;gui:Release(normal);gui:Release(heroic)
local again=gui:Create('MortoizeGuildDKPProfileInput');check(again==normal or again==heroic,'native wrapper is safely reused from its own pool')
again.userdata.option=options.baseNM;again.frame:Show();again:SetFocus();again.editbox:SetText('99');check(A.ProfileEditor('raid').modes.NM.boss=='99','reused input binds to current option rather than a stale draft')
gui:Release(again);check(not A.ConfigurationHasFocus(),'release cannot leave a permanent busy editor')
local item=gui:Create('MortoizeGuildDKPConsumableCheck');item.userdata.option={arg={item=46376}};item.frame.scripts.OnEnter(item.frame)
check(GameTooltip.link=='item:46376','consumable checkbox shows the real English item tooltip')
gui:Release(item);local reused=gui:Create('MortoizeGuildDKPConsumableCheck');reused.userdata.option={arg={item=40211}};reused.frame.scripts.OnEnter(reused.frame)
check(GameTooltip.link=='item:40211','pooled checkbox tooltip follows the newly bound item')
gui:Release(reused)
print('PASS '..checks..' actual native input, focus, redraw deferral, atomic save and pool checks')
''')
