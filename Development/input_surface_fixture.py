from pathlib import Path
import runpy,sys,os
ROOT=Path(__file__).resolve().parents[1]
PEER=ROOT.parent/'_ElvUI_WotLK'
if not PEER.is_dir():PEER=ROOT.parents[1]/'Upstream/ElvUI'
CORE=Path(os.environ.get('WOTLK_ELVUI_SOURCE',str(PEER/'ElvUI')))
def client(source=None):
 source=source or os.environ.get('GDKP_TEST_SOURCE')
 old=sys.argv[:];sys.argv=[__file__]+([str(source)]if source else [])
 try:n=runpy.run_path(str(ROOT/'Development/test_inline_gui.py'))
 finally:sys.argv=old
 l=n['l']
 l.execute((ROOT/'Development/tests/native_mover335.lua').read_text(encoding='utf-8-sig'))
 l.execute(r'''
 local m=getmetatable(UIParent).__index
 function m:GetPoint()return unpack(self.point or {})end
 function m:GetObjectType()return self.kind end;function m:IsObjectType(kind)return self.kind==kind end
 function m:SetFont(path,size,style)self.fontPath=path;self.fontSize=size;self.fontStyle=style;self.fontSet=true;return true end
 function m:SetShadowOffset()end;function m:SetShadowColor()end
 function m:EnableKeyboard(on)self.keyboard=on end
 function m:SetTextInsets(...)self.insets={...}end
 function m:GetChildren()local children={};for _,f in ipairs(Frames)do if f.parent==self and f.kind~='FontString'and f.kind~='Texture'then children[#children+1]=f end end;return unpack(children)end
 function hooksecurefunc(frame,name,after)if type(frame)=='string'then return end;local original=frame[name];frame[name]=function(self,...)local result=original(self,...);after(self,...);return result end end
 local E=ElvUI[1];E.db.general.font='Profile';E.db.general.fontSize=13;E.db.general.fontStyle='OUTLINE';E.texts={};E.media.textcolor={.9,.9,.9};E.mult=1;E.Border=1
 E.media.backdropcolor={.05,.05,.05};E.media.bordercolor={.2,.2,.2};E.frames={};E.unitFrameElements={};E.private={skins={ace3={enable=true}}};E.global={general={}};E.Scale=function(_,v)return v end
 NativeMethods=m;NativeSkin={Ace3_L={}};function NativeSkin:HandleButton()end
 function E:GetModule(name)if name=='Skins'then return NativeSkin end end
 ''')
 toolkit=(CORE/'Core/Toolkit.lua').read_text(encoding='utf-8-sig');skins=(CORE/'Modules/Skins/Skins.lua').read_text(encoding='utf-8-sig')
 # Original Toolkit template/points/backdrop bodies, including non-pixel borders.
 body=toolkit[toolkit.index('local backdropr,'):toolkit.index('local function CreateShadow(')]
 native=l.eval('function(E)'+body+' return {Point=Point,SetOutside=SetOutside,SetInside=SetInside,SetTemplate=SetTemplate,CreateBackdrop=CreateBackdrop}end')(l.globals().ElvUI[1])
 for name in ['Point','SetOutside','SetInside','SetTemplate','CreateBackdrop']:l.globals().NativeMethods[name]=native[name]
 font=toolkit[toolkit.index('local function FontTemplate('):toolkit.index('local function StyleButton(')]
 l.globals().NativeMethods.FontTemplate=l.eval('function(E,LSM)'+font+' return FontTemplate end')(l.globals().ElvUI[1],l.eval("{Fetch=function()return 'Fonts\\FRIZQT__.TTF'end}"))
 edit=skins[skins.index('function S:HandleEditBox('):skins.index('local dropdownArrowColor')]
 l.eval('function(s)local S=NativeSkin;local find=string.find;assert(loadstring("local S,find=...;"..s))(S,find)end')(edit)
 l.eval('function(s)assert(loadstring(s))("ElvUI",ElvUI)end')((CORE/'Modules/Skins/Addons/Ace3.lua').read_text(encoding='utf-8-sig'))
 return l
