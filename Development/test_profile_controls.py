"""Native Flow/widgets for completion, rewards, loot settings and sharing."""
from pathlib import Path
import contextlib,io,json,os
from test_profile_row_layout import setup,CORE,ROOT
with contextlib.redirect_stdout(io.StringIO()):l=setup()
l.execute(r'''
local gui=LibStub('AceGUI-3.0');NativeSkin:HookAce3(gui,100);A.RegisterProfileWidgets()
NativeSkin.HandleScrollBar=function()end
function NativeSkin:HandleButton(button)if not button.backdrop then button:CreateBackdrop('Default')end end
local original=CreateFrame
function CreateFrame(kind,name,parent,template)
 local f=original(kind,name,parent,template)
 if template=='UIPanelScrollFrameTemplate'then _G[name..'ScrollBar']=original('Slider',name..'ScrollBar',f)end
 return f
end
local m=getmetatable(UIParent).__index
function m:GetFontString()if not self.fontString then self.fontString=self:CreateFontString(nil,'OVERLAY','GameFontHighlight')end;return self.fontString end
function m:SetHitRectInsets()end;function m:GetNumLetters()return #self:GetText()end
function m:SetCountInvisibleLetters()end
function m:ClearFocus()if self.focused then self.focused=false;if self:GetScript('OnEditFocusLost')then self:GetScript('OnEditFocusLost')(self)end end end
function m:SetFocus()if self.focused then return end;for _,f in ipairs(Frames)do if f~=self and f.focused then f:ClearFocus()end end;self.focused=true;if self:GetScript('OnEditFocusGained')then self:GetScript('OnEditFocusGained')(self)end end
function m:SetBlinkSpeed(n)self.blinkSpeed=n end
function ScrollingEdit_OnCursorChanged()end;function ScrollingEdit_OnTextChanged()end;function ScrollingEdit_OnUpdate()end
''')
for file in ['AceGUIWidget-Button.lua','AceGUIWidget-MultiLineEditBox.lua']:
 l.execute((CORE.parent/'ElvUI_OptionsUI/Libraries/Ace3/AceGUI-3.0/widgets'/file).read_text(encoding='utf-8-sig'))
l.execute((CORE/'Libraries/Ace3/AceSerializer-3.0/AceSerializer-3.0.lua').read_text(encoding='utf-8-sig'))
l.execute("A.serializer=LibStub('AceSerializer-3.0')")
l.execute(r'''
checks=0;function check(v,m)checks=checks+1;assert(v,m)end
local gui=LibStub('AceGUI-3.0');local held={}
for i=1,25 do held[#held+1]=gui:Create('EditBox');held[#held+1]=gui:Create('MortoizeGuildDKPProfileInput')end
local cp=A.ProfileEditor('consumables');cp.groups.POTION.stages={{count=0,dkp=0},{count=11,dkp=10},{count=21,dkp=20}};cp.groups.FLASK_ELIXIR.stages=A.Copy(cp.groups.POTION.stages)
local all=A.RLRoleOptions().args
local function value(v)if type(v)=='function'then return v()end;return v end
function FeedProfileOptions(options,parent,path,controls,rows)
 parent:PauseLayout()
 local ordered={};for key,o in pairs(options)do if not value(o.hidden)then ordered[#ordered+1]={key=key,o=o}end end;table.sort(ordered,function(a,b)return a.o.order<b.o.order end)
 for _,entry in ipairs(ordered)do local key,o=path..entry.key,entry.o;local w
  if o.type=='group'then
   check(o.inline==true,'inline option group is fed as a native row/container')
   w=gui:Create('SimpleGroup');w.width='fill';w:SetLayout('Flow');parent:AddChild(w);rows[key]=w;FeedProfileOptions(o.args,w,key..'.',controls,rows)
  else
   if o.type=='input'then w=gui:Create(o.dialogControl or 'EditBox');w:SetLabel(value(o.name));w:SetText(o.get());w.userdata.option=o;w:SetDisabled(value(o.disabled))
   elseif o.type=='toggle'then w=gui:Create('CheckBox');w:SetLabel(value(o.name));w:SetValue(o.get());w:SetDisabled(value(o.disabled))
   elseif o.type=='execute'then w=gui:Create('Button');w:SetText(value(o.name));w:SetCallback('OnClick',o.func)
   else w=gui:Create(o.dialogControl or 'Label');w:SetText(value(o.name));w.userdata.option=o end
   if o.width=='full'then w.width='fill'else w:SetWidth(170*(type(o.width)=='number'and o.width or o.width=='half'and .5 or 1))end
   controls[key]=w;parent:AddChild(w)
  end
 end
 parent:ResumeLayout();parent:DoLayout()
end
local views={completion=all.templates.args.completion.args,roles=all.roles.args,potion=all.consumables.args.POTION.args.stages.args,elixir=all.consumables.args.FLASK_ELIXIR.args.stages.args}
for page,options in pairs(views)do
 local host=CreateFrame('Frame',nil,UIParent);host.content=host;host:SetSize(1100,1000);host:SetPoint('TOPLEFT',UIParent,'TOPLEFT',100,-20);host:SetFrameLevel(100);host:Show()
 local root=gui:Create('SimpleGroup');root:SetParent(host);root:SetLayout('Flow');root:SetWidth(1000);root.frame:SetPoint('TOPLEFT',host,'TOPLEFT',0,0);root.frame:Show()
 local controls,rows={},{};FeedProfileOptions(options,root,'',controls,rows)
 for _,width in ipairs({650,780,1000})do
  root:SetWidth(width);root:DoLayout()
  local last,lastHeight
  local order=page=='completion'and{'NM','HC'}or page=='roles'and{'tank','healer'}or{'stage1','stage2','stage3'}
  for _,key in ipairs(order)do
   -- Use the actual Flow TOPLEFT offset and explicit height. A RIGHT edge
   -- anchor controls width; the rectangular pointer model treats its centre
   -- as a second vertical constraint and is unsuitable for container height.
   local y=rows[key].frame.points.TOPLEFT[5];local h=rows[key].frame:GetHeight()
   check(not last or y+h<=last+1,'native Flow places logical rows separately at '..page..'/'..width);last,lastHeight=y,h
   -- Numeric fields remain in the same row container after all reflows.
   for name,control in pairs(controls)do if name:sub(1,#key+1)==key..'.'then check(control.parent==rows[key],'control belongs to its own logical row')end end
  end
 end
 if page=='potion'then
  local edit=controls['stage2.minimum'];InputFrameStart=#Frames+1
  edit:SetFocus();edit:HighlightText();InputType(edit.editbox,'15')
  check(controls['stage1.maximum'].label:GetText():find('14',1,true),'editing next minimum updates computed maximum without a rebuild')
  check(edit.editbox:HasFocus(),'computed label update preserves input focus')
 end
 gui:Release(root);host:Hide()
end
-- Exact options for new loot matrix preserve old distinct non-epic routes.
local profile=A.ProfileEditor('loot');profile.matrix[3]={NM='ROLL',HC='DKP'}
local pages=A.LootMasterRoleOptions().args.auction.args;local opts=pages.routing.args
check(pages.disenchant.args.de.values()['']==A.Text('Nincs','None'),'None is offered for disenchanter in the selected language')
check(opts.quality0.args.common and not opts.quality0.args.NM,'Poor has a single common route')
check(opts.quality4.args.NM and opts.quality4.args.HC and not opts.quality4.args.common,'Epic keeps Normal and Heroic routes')
check(opts.quality3.args.NM and opts.quality3.args.HC and opts.quality3.args.common,'legacy differing Rare routes remain accessible')
check(profile.matrix[3].NM=='ROLL'and profile.matrix[3].HC=='DKP','view construction does not collapse old routes')
opts.quality3.args.common.set(nil,'HOLD');check(profile.matrix[3].NM=='HOLD'and profile.matrix[3].HC=='HOLD','explicit common route changes both modes')
-- Native multiline: viewport border, actual userInput callback and focus guard.
local sharing=A.ConfigSharingOptions();local option=sharing.args.import.args.code
local w=gui:Create(option.dialogControl);w.userdata.option=option;w:SetLabel(option.name());w:SetText('');w.frame:Show();w.editBox:SetFocus()
w.editBox:SetText('paste test');w.editBox:GetScript('OnTextChanged')(w.editBox,true)
check(option.get()=='paste test','native multiline userInput stages pasted import code immediately')
check(A.ConfigurationHasFocus(),'multiline focus participates in configuration redraw deferral')
check(w.editBox.mgdkpFocusSurface==w.scrollBG and not w.editBox.backdrop,'multiline focus border stays on viewport, not expanding scroll child')
local r,g,b=w.scrollBG:GetBackdropBorderColor();check(math.abs(r-118/255)<.0001,'multiline viewport receives active blue border')
gui:Release(w);check(not A.ConfigurationHasFocus(),'multiline release clears focus')
for _,kind in ipairs(A.ProfileKinds)do A.ReloadProfile(kind)end
local opts=A.ConfigSharingOptions();opts.args.export.args.generate.func()
local code=opts.args.export.args.code.get();check(code:find('MGDKP%-CONFIG:1:')==1,'native options action generates the real configuration code: '..tostring(A.configSharingUI.error))
local out=gui:Create('MortoizeGuildDKPConfigText');out.userdata.option=opts.args.export.args.code;out:SetText(code);out.frame:Show();out.editBox:SetFocus()
out.editBox:SetText('accidental edit');out.editBox:GetScript('OnTextChanged')(out.editBox,true)
check(out:GetText()==code and opts.args.export.args.code.get()==code,'copyable export field restores accidental user edits')
gui:Release(out)
local input=gui:Create('MortoizeGuildDKPConfigText');input.userdata.option=opts.args.import.args.code;input:SetText('');input.frame:Show();input.editBox:SetFocus();input.editBox:SetText(code);input.editBox:GetScript('OnTextChanged')(input.editBox,true)
opts.args.import.args.preview.func();check(A.configImport~=nil,'native input and Preview button stage the pasted code')
gui:Release(input)
local preview=A.ConfigSharingOptions().args.import.args;check(preview.apply~=nil and preview.cancel~=nil,'staged preview exposes explicit apply and cancel')
preview.apply.func();check(A.configImport==nil and A.Prefs().configUndo~=nil,'native Apply action completes the configuration-only transaction')
print('PASS '..checks..' native rows, computed maxima, loot option preservation and multiline input checks')
''')
out=Path(os.environ.get('GUILDDKP_TEST_REPORT_DIR',ROOT/'Development/Sharing0120'));out.mkdir(exist_ok=True)
(out/'PROFILE_CONTROL_RESULTS.json').write_text(json.dumps({'checks':l.eval('checks'),'passed':True,'widths':[650,780,1000],'scope':'actual native Lua Flow/CheckBox/EditBox/Label/Button/MultiLineEditBox; frame/input primitives modelled, no WoW renderer'},indent=2)+'\n',encoding='utf-8')
