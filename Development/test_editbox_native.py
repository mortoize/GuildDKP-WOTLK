"""Native ElvUI raw edit skin + actual AceGUI custom inputs; no client launch."""
from pathlib import Path
import hashlib,json,runpy,zipfile
from input_surface_fixture import ROOT,CORE
n=runpy.run_path(str(ROOT/'Development/test_inline_gui.py'));l=n['l']
from framexml_fixture import load_scrolling
load_scrolling(l)
l.execute((ROOT/'Development/tests/native_mover335.lua').read_text(encoding='utf-8-sig'))
l.execute(r'''
local m=getmetatable(UIParent).__index
function m:GetObjectType()return self.kind end;function m:IsObjectType(kind)return self.kind==kind end
function m:SetFont(path,size,style)self.fontPath=path;self.fontSize=size;self.fontStyle=style;self.fontSet=true;return true end
function m:SetShadowOffset()end;function m:SetShadowColor()end
function m:SetOutside(frame)self.outside=frame end
function m:EnableKeyboard(on)self.keyboard=on end
function m:SetTextInsets(...)self.insets={...}end
function m:GetChildren()local children={};for _,f in ipairs(Frames)do if f.parent==self and f.kind~='FontString'and f.kind~='Texture'then children[#children+1]=f end end;return unpack(children)end
function hooksecurefunc(frame,name,after)local original=frame[name];frame[name]=function(self,...)local result=original(self,...);after(self,...);return result end end
local E=ElvUI[1];E.db.general.font='Profile';E.db.general.fontSize=13;E.db.general.fontStyle='OUTLINE';E.texts={};E.media.textcolor={.9,.9,.9};E.mult=1
NativeMethods=m
''')
toolkit=(CORE/'Core/Toolkit.lua').read_text(encoding='utf-8-sig');skins=(CORE/'Modules/Skins/Skins.lua').read_text(encoding='utf-8-sig')
font=toolkit[toolkit.index('local function FontTemplate('):toolkit.index('local function StyleButton(')]
backdrop=toolkit[toolkit.index('local function CreateBackdrop('):toolkit.index('local function CreateShadow(')]
edit=skins[skins.index('function S:HandleEditBox('):skins.index('local dropdownArrowColor')]
l.globals().NativeMethods.FontTemplate=l.eval('function(E,LSM)'+font+' return FontTemplate end')(l.globals().ElvUI[1],l.eval("{Fetch=function()return 'Fonts\\FRIZQT__.TTF'end}"))
l.globals().NativeMethods.CreateBackdrop=l.eval('function(E)'+backdrop+' return CreateBackdrop end')(l.globals().ElvUI[1])
l.execute('NativeSkin={};local E=ElvUI[1];function E:GetModule(name)if name=="Skins"then return NativeSkin end end')
l.eval('function(s)local S=NativeSkin;local find=string.find;assert(loadstring("local S,find=...;"..s))(S,find)end')(edit)
with zipfile.ZipFile(ROOT/'Development/IntegrationFixtures/Mortoizes_GuildDKP_v0.9.0_beta3.zip')as z:old=z.read('ElvUI_GuildDKP/LocaleStyle.lua').decode('utf-8-sig')
current=(ROOT/'Source/ElvUI_GuildDKP/LocaleStyle.lua').read_text(encoding='utf-8-sig')
load=l.eval('function(s)assert(loadstring("local _,A=...;local E=ElvUI[1];"..s))("ElvUI_GuildDKP",A)end')
load(old[old.index('function A.StyleControl('):])
l.execute("oldInput=CreateFrame('EditBox',nil,UIParent,'InputBoxTemplate');A.StyleControl(oldInput,'edit');oldInput:SetText('25');assert(oldInput.backdrop:GetFrameLevel()==oldInput:GetFrameLevel(),'beta3 native skin covers text at same level')")
out=ROOT/'Development/UI0100';out.mkdir(exist_ok=True)
(out/'EDITBOX_REPRODUCTION.json').write_text(json.dumps({'baseline':'0.9.0-beta3 StyleControl from preserved ZIP','same_level_native_edit_backdrop':True,'native_code_sha256':{'Toolkit.lua':hashlib.sha256(toolkit.encode()).hexdigest(),'Skins.lua':hashlib.sha256(skins.encode()).hexdigest()},'wow_launched':False},indent=2)+'\n',encoding='utf-8')
load(current[current.index('function A.StyleControl('):])
l.execute(r'''
checks=0;function check(v,m)checks=checks+1;assert(v,m)end
local gui=LibStub('AceGUI-3.0');A.RegisterRewardWidgets();local matrix=gui:Create('MortoizeGuildDKPRewardMatrix');local holder=CreateFrame('Frame',nil,UIParent);holder:SetFrameLevel(80);matrix.frame:SetParent(holder);matrix:SetWidth(650);matrix.frame:Show()
local field=matrix.rows[1].NM
check(field.fontSet and field.fontSize==13,'custom numeric input uses native profile font')
check(field.backdrop:GetFrameLevel()<field:GetFrameLevel()and field.backdrop.mouseEnabled==false,'native backing frame stays below editable text and ignores mouse')
check(field.mouseEnabled and field.keyboard,'input accepts both pointer and keyboard')
check(matrix.frame:GetFrameLevel()>holder:GetFrameLevel()and field:GetFrameLevel()>matrix.frame:GetFrameLevel(),'custom matrix follows AceGUI parent level')
field.scripts.OnMouseDown(field,'LeftButton');check(field:HasFocus(),'left mouse press focuses custom input')
field:SetText('37');check(A.SaveRaidTemplate()and A.SelectedRaidTemplate().modes.NM.boss==37,'focused matrix amount saves without Enter')
field:SetFrameLevel(140);check(field.backdrop:GetFrameLevel()==139,'level changes keep native edit background behind text')
A.saved={positions={}};A.book=A.Book();local f=A.OpenOperations('finance');for _,row in ipairs(f.widgets)do if row.edit then check(row.edit.backdrop:GetFrameLevel()<row.edit:GetFrameLevel()and row.edit.keyboard,'runtime input uses the same safe edit contract')end end
local backup=A.OpenOperations('backup');for _,row in ipairs(backup.widgets)do if row.edit and row.option.multiline then local surface=row.edit.mgdkpFocusSurface or row.edit.backdrop;check(row.edit.fontSet and row.edit.keyboard and surface:GetFrameLevel()<row.edit:GetFrameLevel(),'multiline import/export viewport is initialized explicitly')end end
gui:Release(matrix);check(not A.activeRewardMatrix,'pooled matrix releases active editing context')
print('PASS '..checks..' native edit skin/font/focus/layer/matrix/operations checks')
''')
