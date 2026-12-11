"""Current-source Lua 5.1 diagnostics. No WoW process or desktop control.

Known findings intentionally remain unmet acceptance criteria in the report.
The production Source tree is loaded read-only. Controlled GLS availability
isolates the HUD lifecycle; this is not a GLS model or native rendering test.
"""
from pathlib import Path
import hashlib
import os
import json
import subprocess
import sys
import traceback

REPO = Path(__file__).resolve().parents[2]
SOURCE = Path(os.environ['GDKP_TEST_SOURCE']) if os.environ.get('GDKP_TEST_SOURCE') else REPO/'Source/ElvUI_GuildDKP'
OUT = Path(__file__).resolve().parent
ELVUI_FIXTURE = REPO.parent/'_ElvUI_WotLK'
if not ELVUI_FIXTURE.is_dir(): ELVUI_FIXTURE = REPO.parents[1]/'Upstream/ElvUI'
ACE = ELVUI_FIXTURE/'ElvUI/Libraries/Ace3'
from lupa.lua51 import LuaRuntime

def source_hashes():
    return {p.name:hashlib.sha256(p.read_bytes()).hexdigest() for p in SOURCE.iterdir() if p.is_file()}

def client():
    lua=LuaRuntime(unpack_returned_tuples=True)
    lua.execute((REPO/'Development/tests/wow335.lua').read_text(encoding='utf-8-sig'))
    lua.execute('''
local m=getmetatable(UIParent).__index
function m:SetSize(w,h) self.width=w;self.height=h end
function m:SetWidth(w) self.width=w end
function m:SetHeight(h) self.height=h end
function m:SetFrameStrata(v) self.strata=v end
function m:Raise() self.raises=(self.raises or 0)+1 end
function m:RegisterEvent(event) self.events=self.events or {};self.events[event]=true end
function m:SetStatusBarTexture() end
function m:SetStatusBarColor() end
function m:SetMinMaxValues(a,b) self.low=a;self.high=b end
function m:SetValue(v) self.value=v end
function Event(event,...)
 for _,frame in ipairs(Frames) do if frame.events and frame.events[event] and frame.scripts.OnEvent then frame.scripts.OnEvent(frame,event,...) end end
end
function Advance(seconds)
 Now=Now+seconds
 for _,frame in ipairs(Frames) do if frame:IsVisible() and frame.scripts.OnUpdate then frame.scripts.OnUpdate(frame,seconds) end end
end
GetInventoryItemLink=function() end;GetItemCount=function() return 0 end
GetContainerNumSlots=function() return 0 end;GetContainerItemLink=function() end
UnitClass=function() return 'Paladin','PALADIN' end
UnitFactionGroup=function() return 'Alliance' end
Me='Reader'
''')
    lua.execute((ACE/'LibStub/LibStub.lua').read_text(encoding='utf-8-sig'))
    serializer_source=Path(os.environ.get('GDKP_TEST_SERIALIZER_SOURCE',str(ACE/'AceSerializer-3.0/AceSerializer-3.0.lua')))
    lua.execute(serializer_source.read_text(encoding='utf-8-sig'))
    lua.execute('SetSerializer(LibStub("AceSerializer-3.0"));LibStub=MockLibrary')
    addon=lua.table();lua.globals().A=addon
    load=lua.eval('function(source,name,a) assert(loadstring(source,"@"..name))("ElvUI_GuildDKP",a) end')
    for name in (SOURCE/'ElvUI_GuildDKP.toc').read_text(encoding='utf-8-sig').splitlines():
        if name.endswith('.lua'):load((SOURCE/name.replace('\\','/')).read_text(encoding='utf-8-sig'),name,addon)
    lua.execute('''
-- Business/protocol scenarios historically deliver complete AceComm messages
-- without simulating CTL time. Keep that boundary; native fragmentation/rates
-- are exercised separately by test_comm_guard.py through NativeReceive.
NativeReceive=Receive
if A.RegisterBoundedComm then
 local register=A.RegisterBoundedComm
 A.RegisterBoundedComm=function(callback,...)
  local result=register(callback,...)
  Receive=function(payload,channel,sender)callback("MORTGDKP2",payload,channel,sender)end
  return result
 end
end
Initialize()
GLSReady=true
A.RaidItemAllowed=function() return true end
A.BidUpgrade=function() if GLSReady then return {good=true,pct=5,delta=10,label='Fixture upgrade'} end;return nil,'PENDING' end
function State(options)
 options=options or {}
 local r={id=options.id or 'round1',drop='drop1',item=50363,spec='MS',mode=options.mode or 'DKP',
  phase=options.phase or 'OPEN',counting=options.counting~=false,left=options.left or 25,seconds=25,
  opening=10,step=10,maximum=0,finalists=options.finalists,tieGeneration=options.tieGeneration,
  winner=options.winner,leader=options.leader}
 local data={id='session1',name='ICC',difficulty='25',active=options.active~=false,revision=options.revision or 1,round=r}
 if not options.noDrop then data.drop={id='drop1',item=50363,label="Deathbringer's Will",status='OPEN'} end
 Receive(A.serializer:Serialize('STATE',data),'RAID',options.sender or 'Writer')
end
function Strip() return NamedFrames.MortoizeGuildDKP_player end
function Shown() return Strip()~=nil and Strip():IsShown() end
function Legacy(language)
 local link=select(2,GetItemInfo(50363))
 local message=language=='EN' and ('[GuildDKP] The MS auction for '..link..' has started. Minimum price: 10 DKP. Bid step: 10 DKP.') or
  ('[GuildDKP] Az '..link..' item MS licitálása megkezdődött. Minimum ár: 10 DKP. Licitlépcső: 10 DKP.')
 Event('CHAT_MSG_RAID_WARNING',message,'Writer')
end
function SentKind(kind)
 local count=0
 for _,packet in ipairs(NetOut) do local ok,k=A.serializer:Deserialize(packet[2]);if ok and k==kind then count=count+1 end end
 return count
end
''')
    return lua

CASES = [
 ('BAR-01','Native full STATE shows relevant bar without bidding',
  "State();return Shown() and #ChatOut==0 and SentKind('BID')==0",True),
 ('BAR-02','HU GuildDKP start event opens the bar',"Legacy('HU');return Shown()",True),
 ('BAR-03','EN GuildDKP start event opens the bar',"Legacy('EN');return Shown()",True),
 ('BAR-04','Untrusted native host cannot open bar',"State({sender='Chatbidder'});return not Shown()",True),
 ('BAR-05','GLS pending postpones current automatic popup',"GLSReady=false;State();return not Shown()",True),
 ('BAR-06','First GLS result can reveal same waiting round',"GLSReady=false;State();GLSReady=true;Advance(1);return Shown()",True),
 ('BAR-07','An already revealed bar recovers from temporary data loss',
  "State();GLSReady=false;A.Refresh();local hid=not Shown();GLSReady=true;Advance(1);return Shown(),hid",True),
 ('BAR-08','Native tie shows its real 20-second timer',
  "State({phase='TIE',left=20,finalists={reader=true},tieGeneration=1});return Strip().timer:IsShown(),Strip().time:GetText()",True),
 ('BAR-09','Expired legacy auction clearly presents expiry or hides',
  "Legacy('EN');A.legacy.round.counting=true;A.legacy.round.ends=Now+1;A.Refresh();Advance(2);return not Shown() or Strip().time:GetText():find('lejárt',1,true)~=nil,Strip().time:GetText()",True),
 ('BAR-10','Late GLS result cannot first reveal an already expired auction',
  "GLSReady=false;Legacy('HU');A.legacy.round.counting=true;A.legacy.round.ends=Now+1;Advance(2);GLSReady=true;Advance(1);return not Shown(),A.legacy.round.phase",True),
 ('BAR-11','Winner state does not mislabel completed round as waiting for LM',
  "State({phase='AWARD',winner={character='Chatbidder',amount=40}});return not Shown() or Strip().time:GetText()~='LM-re vár',Strip() and Strip().time:GetText()",True),
 ('BAR-12','Final pass has visible status feedback',
  "State();Receive(A.serializer:Serialize('ACK',{round='round1',revision=2,ok=true,passed=true}),'WHISPER','Writer');A.Refresh();return Strip().status:IsShown() and Strip().status:GetText():lower():find('passz',1,true)~=nil,Strip().status:GetText()",True),
 ('BAR-13','Accepted own bid has visible status feedback',
  "State();Receive(A.serializer:Serialize('ACK',{round='round1',revision=2,ok=true,own=20}),'WHISPER','Writer');A.Refresh();return Strip().status:IsShown() and Strip().status:GetText():find('20',1,true)~=nil,Strip().status:GetText()",True),
 ('BAR-14','A normal delta packet without drop data requests missing context',
  "State({noDrop=true});return SentKind('FIND')>0 or Shown(),SentKind('MY')",True),
 ('BAR-15','Regular partial heartbeats eventually recover missing drop',
  "for i=1,4 do State({noDrop=true,revision=i});Advance(12) end;return Shown() or SentKind('FIND')>0,SentKind('FIND')",True),
 ('BAR-16','Explicit state request plus full snapshot restores missing bar',
  "State({noDrop=true});A.RequestState();State({revision=2});return Shown() and SentKind('FIND')>0",True),
 ('BAR-17','Manual hide remains respected on same-round refresh',
  "State();Strip():Hide();State({revision=2});Advance(1);return not Shown()",True),
 ('BAR-18','A distinct new round opens after previous manual hide',
  "State();Strip():Hide();State({id='round2',revision=2});return Shown()",True),
 ('BAR-19','Legacy cancel announcement hides automatically opened bar',
  "Legacy('EN');Event('CHAT_MSG_RAID_WARNING','[GuildDKP] The auction was cancelled.','Writer');return not Shown()",True),
 ('BAR-20','Native cleared round hides automatically opened bar',
  "State();Receive(A.serializer:Serialize('STATE',{id='session1',name='ICC',difficulty='25',active=true,revision=2,round=false}),'RAID','Writer');return not Shown()",True),
 ('BAR-21','Native no-countdown auction waits without fake timer',
  "State({counting=false});return not Strip().timer:IsShown() and Strip().time:GetText()=='LM-re vár'",True),
 ('BAR-22','Native active countdown is drawn',
  "State({left=17});return Strip().timer:IsShown() and Strip().timer.value==17",True),
 ('BAR-23','Manual ROLL button rolls only once',
  "local rolls=0;RandomRoll=function() rolls=rolls+1 end;State({mode='ROLL'});Strip().bid:Click();Strip().bid:Click();return rolls==1 and Strip().bid.disabled",True),
 ('BAR-24','ROLL has no DKP fields or balance request',
  "A.BidderBalance=function() error('ROLL balance query') end;State({mode='ROLL'});return not Strip().quick:IsShown() and not Strip().more:IsShown() and Strip().bid:IsShown()",True),
 ('BAR-25','Data-dependent relevance loss hides current frame',
  "State();GLSReady=false;A.Refresh();return not Shown()",True),
 ('BAR-26','Inactive session cannot reveal a new live auction bar',
  "State({active=false});return not Shown()",True),
 ('BAR-27','Host authority loss disables controls until resynchronization',
  "State();GetLootMethod=function() return 'master',nil,3 end;A.Refresh();return not Shown() or Strip().auto.disabled and Strip().quick.disabled",True),
 ('BAR-28','Default-position warning width remains inside screen',
  "A.ShowBidBarTest();local f=Strip();local overshoot=-22-f.width+34+f.status.width;return overshoot<=0,overshoot",True),
]

def main():
    before=source_hashes();results=[]
    for ident,title,code,expected in CASES:
        try:
            lua=client();observed=lua.execute('return (function() '+code+' end)()')
            values=list(observed) if isinstance(observed,tuple) else [observed]
            accepted=values[0] is expected
            results.append(dict(id=ident,title=title,acceptance_met=accepted,observed=values,
                                status='PASS' if accepted else 'REPRODUCED_GAP'))
        except Exception:
            results.append(dict(id=ident,title=title,acceptance_met=False,status='HARNESS_ERROR',error=traceback.format_exc()))
    baselines=[]
    for script in ['test_bar_loot.py','test_icon_roll.py','test_bidder.py','test_win_cleanup.py','run_regression.py']:
        r=subprocess.run([sys.executable,str(REPO/'Development'/script),str(SOURCE)],cwd=REPO,capture_output=True,text=True,encoding='utf-8',errors='replace',timeout=120)
        baselines.append(dict(script=script,passed=r.returncode==0,stdout=r.stdout,stderr=r.stderr))
    report=dict(date='2026-11-28',runtime='Lupa Lua 5.1',version='0.7.1-beta1',
                wow_launched=False,desktop_control_used=False,live_render_tested=False,
                scope='Actual TOC, Runtime/UI/Legacy, actual AceSerializer; WoW API/frame mock; controlled GLS availability',
                scenarios=results,baselines=baselines,source_unchanged=before==source_hashes(),source_sha256=before)
    report['summary']={status:sum(r['status']==status for r in results) for status in ['PASS','REPRODUCED_GAP','HARNESS_ERROR']}
    (OUT/'BIDBAR_SCENARIO_RESULTS.json').write_text(json.dumps(report,ensure_ascii=False,indent=2),encoding='utf-8')
    print(json.dumps({'summary':report['summary'],'baselines':[{k:r[k] for k in ['script','passed']} for r in baselines],'source_unchanged':report['source_unchanged']},ensure_ascii=False))
    for r in results:
        if r['status']!='PASS':print(r['id'],r['status'],json.dumps(r.get('observed',r.get('error')),ensure_ascii=False))
    return 1 if report['summary']['HARNESS_ERROR'] or not report['source_unchanged'] or any(not r['passed'] for r in baselines) else 0

if __name__=='__main__':sys.exit(main())
