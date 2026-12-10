"""Real fork LootRoll.lua, real DKP TOC, native-call order and frame lifecycle."""
import os,unittest
from pathlib import Path
from profile_fixture import client
from test_group_loot_runtime import SETUP

LOOT=Path(os.environ.get('ELVUI_LOOT_SOURCE',str(Path(__file__).parent/'IntegrationFixtures/elvui_loot_roll.lua')))
ELV_SETUP=r'''
GetLocale=function()return 'enUS'end
TimeLeft=60000;GetLootRollTimeLeft=function()return TimeLeft end
table.wipe=function(t)for k in pairs(t)do t[k]=nil end end
local m=getmetatable(UIParent).__index
for _,key in ipairs({'SetTemplate','CreateBackdrop','FontTemplate','SetInside','SetMotionScriptsWhileDisabled','SetBlendMode','SetGradientAlpha','SetHitRectInsets','SetFrameLevel','SetAlpha','SetTexCoord','UnregisterEvent'})do m[key]=function()end end
m.Size=m.SetSize;m.Point=m.SetPoint
m.FontTemplate=function(self)self:SetFont('Fonts/FRIZQT__.TTF',12,'OUTLINE')end
m.GetFrameLevel=function()return 5 end;m.GetWidth=function()return 328 end
m.GetNormalTexture=function()return {}end
m.SetFormattedText=function(self,fmt,...)self:SetText(string.format(fmt,...))end
m.SetVertexColor=function()end
Misc={numFrames=0};E={Border=1,Spacing=1,UIParent=UIParent,TexCoords={0,1,0,1},media={normTex='texture'},mylevel=80,
 db={general={autoRoll=true}},private={general={lootRoll=true}},GetModule=function()return Misc end,
 RegisterStatusBar=function()end,StaticPopup_Hide=function(_,which,id)Popups[#Popups+1]={which=which,id=id}end}
ElvUI={E};MAX_PLAYER_LEVEL=80;ITEM_QUALITY_COLORS={[2]={r=0,g=1,b=0},[3]={r=0,g=0,b=1},[4]={r=1,g=0,b=1}}
AlertFrame_FixAnchors=function()end;SetDesaturation=function()end
IsAddOnLoaded=function(name)return name=='ElvUI_GuildDKP'end
'''

class ElvUILootOwnerTests(unittest.TestCase):
 def setUp(self):
  self.vm=client('Writer');self.vm.execute(SETUP);self.vm.execute(ELV_SETUP)
  self.vm.eval('function(code)assert(loadstring(code))("ElvUI",{E,{},{},{},{}})end')(LOOT.read_text('utf-8-sig'))

 def test_both_start_orders_produce_one_native_choice_and_manual_overrides(self):
  self.vm.execute("RollItem=2;Quality=2;BOP=false;Misc:START_LOOT_ROLL(nil,1,60000);Event('START_LOOT_ROLL',1,60000);A.GroupLootTick();assert(#Rolls==1 and Rolls[1].id==1 and Rolls[1].kind==3 and #Misc.RollBars==1)")
  self.vm.execute("Event('START_LOOT_ROLL',2,60000);Misc:START_LOOT_ROLL(nil,2,60000);local b=Misc.RollBars[2].passButton;b.scripts.OnClick(b);A.GroupLootTick();assert(#Rolls==2 and Rolls[2].id==2 and Rolls[2].kind==0);Event('CONFIRM_LOOT_ROLL',2,3);A.GroupLootTick();assert(#Confirms==0)")

 def test_terminal_cancel_expiry_popup_id_and_frame_reuse(self):
  self.vm.execute("Misc:START_LOOT_ROLL(nil,1,60000);Misc:START_LOOT_ROLL(nil,1,60000);assert(#Misc.RollBars==1);Misc:CANCEL_LOOT_ROLL(nil,1);local f=Misc.RollBars[1];assert(not f.rollID and not f:IsShown()and Popups[#Popups].id==1);Misc:START_LOOT_ROLL(nil,1,60000);assert(not f.rollID);Misc:START_LOOT_ROLL(nil,2,60000);assert(#Misc.RollBars==1 and f.rollID==2);TimeLeft=0;f.status.scripts.OnUpdate(f.status);assert(not f.rollID and not f:IsShown()and Popups[#Popups].id==2);TimeLeft=60000;Misc:START_LOOT_ROLL(nil,3,60000);assert(#Misc.RollBars==1 and f.rollID==3)")

 def test_legacy_or_failed_dkp_provider_yields_without_hiding_manual_ui(self):
  self.vm.execute("RollItem=2;Quality=2;BOP=false;MortoizeGuildDKPRaidLootAPI=nil;Misc:START_LOOT_ROLL(nil,1,60000);assert(#Rolls==0 and Misc.RollBars[1]:IsShown());IsAddOnLoaded=function()return false end;Misc:START_LOOT_ROLL(nil,2,60000);assert(#Rolls==1 and Rolls[1].kind==3);MortoizeGuildDKPRaidLootAPI={GetCapabilities=function()error('unavailable')end};Misc:START_LOOT_ROLL(nil,3,60000);assert(#Rolls==1 and Misc.RollBars[3]:IsShown())")

if __name__=='__main__':unittest.main()
