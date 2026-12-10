import sys,json,hashlib,os
from pathlib import Path
ROOT=Path(__file__).resolve().parents[1]
sys.path.insert(0,str(ROOT/'DeathRollMate/Development/python_deps'))
from lupa.lua51 import LuaRuntime
SOURCE=Path(os.environ.get('GDKP_TEST_SOURCE',str(ROOT/'Source/ElvUI_GuildDKP')))
if len(sys.argv)>1: SOURCE=Path(sys.argv[1])
l=LuaRuntime(unpack_returned_tuples=True)
load=l.eval('function(s,n,a) return assert(loadstring(s,"@"..n))("ElvUI_GuildDKP",a) end')
for file in SOURCE.glob('*.lua'):
 l.eval('function(s,n) local f,e=loadstring(s,n);assert(f,e) end')(file.read_text(encoding='utf-8-sig'),file.name)
fixture=(ROOT/'Development/tests/wow335.lua').read_text(encoding='utf-8-sig')
l.execute(fixture)
l.execute('''
local base=CreateFrame
function CreateFrame(...)
 local f=base(...)
 f.SetStatusBarTexture=function() end;f.SetStatusBarColor=function() end
 f.SetMinMaxValues=function(self,a,b) self.low=a;self.high=b end
 f.SetValue=function(self,n) self.value=n end
 return f
end
GetInventoryItemLink=function() return nil end
GetItemCount=function() return 0 end
GetContainerNumSlots=function() return 0 end
GetContainerItemLink=function() return nil end
UnitClass=function() return 'Paladin','PALADIN' end
UnitFactionGroup=function() return 'Alliance' end
''')
a=l.table();l.globals().A=a
for name in (SOURCE/'ElvUI_GuildDKP.toc').read_text().splitlines():
 if name.endswith('.lua'):load((SOURCE/name.replace('\\','/')).read_text(encoding='utf-8-sig'),name,a)
l.execute('''
checks=0
function check(value,message) checks=checks+1;assert(value,message or ('check '..checks)) end
A.settings=A.Settings();A.InitializeBidderSettings(A.settings)
NativeBidUpgrade=A.BidUpgrade
A.Prefs=function() return A.settings end
A.Viewer=function() return 'Reader' end
local rule=A.BidRule(123,'MS')
check(rule.min==10 and rule.max==100 and rule.step==10 and not rule.auto,'unconfigured defaults')
local r={id='r1',item=123,mode='DKP',spec='MS',phase='OPEN',opening=10,step=10,unit=1}
local n,why=A.BidDecision(rule,r,nil,nil,1000);check(n==10,'start at minimum')
n,why=A.BidDecision(rule,r,{character='Reader',amount=10},10,1000);check(not n and why=='LEADING','self bid')
n=A.BidDecision(rule,r,{character='Other',amount=20},10,1000);check(n==30,'outbid + step')
n=A.BidDecision(rule,r,{character='Other',amount=90},80,1000);check(n==100,'inclusive maximum')
n,why=A.BidDecision(rule,r,{character='Other',amount=100},90,1000);check(not n and why=='LIMIT','over cap')
n,why=A.BidDecision(rule,r,{character='Other',amount=90},80,95);check(not n and why=='LIMIT','balance cap')
n,why=A.BidDecision(rule,r,{character='Other',amount=10},20,1000);check(not n and why=='WAIT','no stale rebid')
r.unit=25;n=A.BidDecision(rule,r,{character='Other',amount=25},10,1000);check(n==50,'host unit')
r.unit=1;r.opening=50;n=A.BidDecision(rule,r,nil,nil,1000);check(n==50,'host minimum')
r.mode='ROLL';n=A.BidDecision(rule,r,nil,nil,1000);check(not n,'never DKP in roll');r.mode='DKP'
r.passed=true;n=A.BidDecision(rule,r,nil,nil,1000);check(not n,'pass irreversible');r.passed=nil
for _,bad in ipairs({{min=20,max=10,step=10},{min=10,max=100,step=0},{min=1.5,max=100,step=10}}) do check(not A.ValidBidRule(bad),'validation') end
A.settings.wishlist[123]={MS={min=20,max=70,step=15,auto=true},OS={min=10,max=30,step=10,auto=false}}
check(A.BidRule(123,'MS').max==70 and A.BidRule(123,'MS').auto,'item MS rule')
check(A.BidRule(123,'OS').max==30 and not A.BidRule(123,'OS').auto,'separate OS rule')

-- Real legacy grammar was read from GuildDKP 1.7.78 Auction.lua.
A.GetRoster=function() return {writer={rank=2,name='Writer'},reader={rank=0,name='Reader'},other={rank=0,name='Other'}} end
A.RevealRound=function() end;A.Refresh=function() end
A.OfficerBalance=function(name) if A.Name(name)~='reader' then return 1000,A.Name(name) end end
A.IsHost=function() return false end
A.Bank=function(n) return A.Name(n) end
A.MyBalance=function() return nil,'reader',0 end
A.OpenPlayer=function() opened=(opened or 0)+1 end
local item='|cffa335ee|Hitem:123:0:0:0:0:0:0:0:80|h[Test]|h|r'
local text='[GuildDKP] Az '..item..' item MS licitálása megkezdődött. Minimum ár: 10 DKP. Licitlépcső: 10 DKP.'
check(not A.ObserveLegacy(text,'Other') and not A.legacy,'member cannot start')
check(A.ObserveLegacy(text,'Writer') and A.legacy,'leader starts')
local first=A.legacy.round.id
A.ObserveLegacy(text,'Writer');check(A.legacy.round.id==first,'duplicate RW/raid start')
local r=A.legacy.round
check(not r.ends,'no fabricated countdown')
A.ObserveLegacy('[GuildDKP] A MS licit lezárása megkezdődött: 20 másodperc.','Other');check(not r.ends,'nonhost countdown ignored')
A.ObserveLegacy('[GuildDKP] A MS licit lezárása megkezdődött: 20 másodperc.','Writer');check(r.ends==Now+20 and r.seconds==20,'HU countdown')
Now=Now+2;A.ObserveLegacy('20','Other');check(r.leader.amount==20 and r.ends==Now+20,'numeric outbid and silent timer reset')
A.ObserveLegacy('15','Reader');check(r.leader.amount==20,'invalid lower bid ignored')
A.ObserveLegacy('[GuildDKP] 5 seconds until the auction closes.','Writer');check(r.ends==Now+5,'EN countdown')
check(A.LegacySubmit(A.legacy,'BID',30),'legacy submit')
check(r.leader.character=='Reader' and r.sent==30,'local self reservation')
A.ObserveLegacy('30','Reader');check(r.sent==30,'self chat echo')
A.ObserveLegacy('40','Other');check(r.leader.amount==40,'observed competitor')
check(A.LegacySubmit(A.legacy,'PASS'),'pass')
check(not A.LegacySubmit(A.legacy,'BID',50),'no reentry after pass')
A.ObserveLegacy('[GuildDKP] The MS auction is closing in 12 seconds.','Writer');check(r.ends==Now+12,'EN closing')
A.ObserveLegacy('[GuildDKP] The auction was cancelled.','Other');check(A.legacy,'nonhost cancel ignored')
A.ObserveLegacy('[GuildDKP] The auction was cancelled.','Writer');check(not A.legacy,'cancel')
Now=Now+3
A.ObserveLegacy('[GuildDKP] The OS roll for '..item..' has started.','Writer')
check(A.legacy.round.mode=='ROLL' and A.legacy.round.spec=='OS','EN OS roll')
A.ObserveLegacy('[GuildDKP] Tie at 99 roll. Tie-break /roll: Reader, Other.','Writer')
check(A.legacy.round.phase=='TIE' and A.legacy.round.finalists.reader and not A.legacy.round.finalists.writer,'tie eligibility')

-- Native Merfin returns THREE values, never a fourth difficulty record.
MerfinAtlasLoot={Loader={IsModuleLoaded=function() return true end},ItemDB={}}
local db={IcecrownCitadel={items={{name='Marrowgar',[1]={{1,123},{2,124}}}}}}
function db:GetDifficultyByName(name) return name=='r25h' and 1 end
function MerfinAtlasLoot.ItemDB:Get() return db end
function MerfinAtlasLoot.ItemDB:GetItemTable() return {{1,123},{2,124}},'Item',{uniqueName='r25h'} end
local rows=A.Catalog('Merfin','ICC','25 HC');check(#rows==2 and rows[1].item==123,'three-return Merfin adapter')
check(#A.Catalog('Merfin','ICC','10 NM')==0,'no incorrect difficulty fallback')
check(A.RaidItemAllowed(123),'tier allowed')
A.settings.tiers[10]=false;check(not A.RaidItemAllowed(123),'disabled tier');A.settings.tiers[10]=true
check(not A.RaidItemAllowed(999),'unknown source not raid loot')
AtlasLoot=true;AtlasLoot_Data={Naxx80Boss={{1,201}},Naxx80Boss25Man={{1,202}},UtgardeBoss={{1,999}},TrialoftheCrusaderBoss_A={{1,301}},TrialoftheCrusaderBoss_H={{1,302}},UlduarBoss={{1,401}}}
check(#A.Catalog('Atlas','NAXX','10 NM')==1 and A.ItemFromRaid(201,'NAXX'),'T7')
check(A.Catalog('Atlas','NAXX','25 NM')[1].item==202,'25 player filter')
check(A.Catalog('Atlas','TOC','10 NM')[1].item==301,'faction filter')
check(A.Catalog('Atlas','ULDUAR','10 NM')[1].tier==8,'T8')

-- Default prompt never bids; manual Start arms it, then caps without irreversible pass.
A.legacy=nil;Now=Now+3;A.ObserveLegacy(text,'Writer')
A.settings.wishlist={}
A.BidUpgrade=function() return {good=true} end
local sent={};A.SubmitPlayer=function(kind,n) sent[#sent+1]={kind,n};return A.LegacySubmit(A.legacy,kind,n) end
A.BidderTick();check(#sent==0,'no rule no automatic bid')
check(A.ArmBidder(10,100,10),'explicit Start')
Now=Now+1;A.BidderTick();check(#sent==0,'unknown balance prevents automatic bid')
check(not A.ObserveBidderBalance('Main/DKP bank: Reader, Net: 1000, Gross: 1500','Other'),'foreign balance ignored')
check(A.ObserveBidderBalance('Main/DKP bank: Reader, Net: 1000, Gross: 1500','Writer'),'host balance reply')
Now=Now+1;A.BidderTick();check(#sent==1 and sent[1][2]==10,'first automatic minimum')
Now=Now+1;A.BidderTick();check(#sent==1,'never raises itself')
A.ObserveLegacy('20','Other');Now=Now+1;A.BidderTick();check(#sent==2 and sent[2][2]==30,'counterbid')
A.ObserveLegacy('100','Other');Now=Now+1;A.BidderTick();check(#sent==2 and A.roundAuto.stopped and not A.legacy.round.passed,'cap stops without pass')
check(A.ArmBidder(10,150,10),'raise maximum and restart');Now=Now+1;A.BidderTick();check(sent[3][2]==110,'resume at actual price')
A.LegacySubmit(A.legacy,'PASS');check(not A.ArmBidder(10,200,10),'explicit pass irreversible')

-- A raw number without funds must not cause an unnecessary higher bid.
Now=Now+3;A.legacy=nil;A.ObserveLegacy(text,'Writer')
A.OfficerBalance=function() return nil end
check(A.ArmBidder(10,100,10),'new auction Start')
Now=Now+1;A.BidderTick()
check(A.ObserveBidderBalance('Main/DKP bank: Reader, Net: 200, Gross: 400','Writer'),'fresh own funds')
Now=Now+1;A.BidderTick();local before=#sent
A.ObserveLegacy('1000','Other');Now=Now+1;A.BidderTick()
check(#sent==before and A.balanceQuery.kind=='PEER','unverified numeric bid waits for funds')
check(A.ObserveBidderBalance('Main/DKP bank: Other, Net: 50, Gross: 400','Writer'),'peer funds')
Now=Now+1;A.BidderTick();check(#sent==before and A.legacy.round.leader.amount==10,'unfunded rival bid ignored')
A.ObserveLegacy('20','Other');Now=Now+1;A.BidderTick()
check(#sent==before+1 and sent[#sent][2]==30,'valid rival bid checked against cached funds')
A.ObserveLegacy('allin','Other');Now=Now+1;A.BidderTick()
check(sent[#sent][2]==60,'all-in uses verified net, not invented amount')
Grouped=false;before=#sent;Now=Now+1;A.BidderTick();check(#sent==before,'raid exit disables engine');Grouped=true

-- Raid-local warning: once per entry, silent to all raid chat channels.
A.legacy=nil
GetInstanceInfo=function() return 'Icecrown Citadel','raid',4,'25 HC',25,nil,nil,631 end
A.settings.wishlist={};local warnings=0
RaidWarningFrame={};RaidNotice_AddMessage=function() warnings=warnings+1 end
A.CheckRaidConfiguration();A.CheckRaidConfiguration();check(warnings==1,'once per raid entry')
GetInstanceInfo=function() return 'Dalaran','none' end;A.CheckRaidConfiguration()
GetInstanceInfo=function() return 'ICC','raid',4,'25 HC',25,nil,nil,631 end
A.settings.wishlist[123]={MS={min=10,max=100,step=10,auto=false}}
A.CheckRaidConfiguration();check(warnings==1,'existing manual configuration suppresses warning')

-- GLS consumer: MS worn baseline, OS owned pair, bag blocker, owned/bank,
-- no profile, missing data, stale cooperative work and uncertainty.
A.BidUpgrade=NativeBidUpgrade;A.settings=A.Settings()
local worn={[11]='item:1001',[12]='item:1002',[16]='item:2001'}
local bag={};local counts={};local items={}
local function item(id,value,inv)
 items[id]={id=id,link='item:'..id,enchant=0,meta={inv=inv,v=value,s={},sockets={},bonus={}}}
end
item(1001,10,11);item(1002,20,11);item(1003,30,11);item(123,25,11)
item(2001,10,17);item(201,30,17);item(202,5,17)
GetInventoryItemLink=function(_,slot) return worn[slot] end
GetContainerNumSlots=function(b) return b==0 and #bag or 0 end
GetContainerItemLink=function(_,slot) return bag[slot] end
GetItemCount=function(id) return counts[id] or 0 end
local gl={context={class='PALADIN',activeProfile='RET',revision=1,equipped=worn},byID={RET={id='RET',class='PALADIN',short='Ret'}}}
ElvUI[1].GearLens=gl
function gl:Item(link) return link and items[A.ItemID(link)] end
function gl:Eligible() return true end
function gl:ProfileContext(_,c) return c end
function gl:CandidateSlots(it) return it.meta.inv==11 and {11,12} or {16} end
function gl:ReadGearContext() end
function gl:Compare(candidate,baseline)
 local delta=candidate.meta.v-(baseline.id==0 and 0 or baseline.meta.v)
 return {delta=delta,pct=delta,status=delta>0 and 'upgrade' or delta==0 and 'equal' or 'downgrade',uncertain=self.uncertain}
end
local function upgrade(id,spec)
 local r,why=A.BidUpgrade(id,spec)
 for i=1,200 do if why~='PENDING' then return r,why end;A.PumpBidderJobs();r,why=A.BidUpgrade(id,spec) end
 error('job did not complete')
end
A.InvalidateBidder()
check(upgrade(123,'MS').good,'MS upgrade')
check(not upgrade(123,'OS'),'OS profile required')
A.settings.osProfile='RET';A.InvalidateBidder()
bag={'item:1003'};A.InvalidateBidder()
check(upgrade(123,'OS').good,'25 upgrades second-best owned ring (20,30)')
item(1004,40,11);bag={'item:1003','item:1004'};A.InvalidateBidder()
check(not upgrade(123,'OS'),'two stronger owned rings block OS')
bag={'item:123'};A.InvalidateBidder();check(not upgrade(123,'MS'),'already in bag excluded')
bag={};counts[123]=1;A.InvalidateBidder();check(not upgrade(123,'MS'),'bank ownership excluded')
counts={};gl.uncertain=true;gl.context.uncertain=true;A.InvalidateBidder();local rated=upgrade(123,'MS');check(rated and rated.good and rated.partial,'computed GLS delta used; advisory metadata retained')
gl.uncertain=false;gl.context.uncertain=false;worn[16]=nil;A.InvalidateBidder();check(upgrade(201,'MS').good,'known empty slot')
bag={'item:99999'};A.InvalidateBidder();check(not upgrade(123,'OS'),'uncached bag item blocks unproven OS recommendation')
bag={};A.InvalidateBidder()
local _,why=A.BidUpgrade(123,'MS');check(why==nil or why=='PENDING','cache reuse or cooperative comparison')
gl.context.revision=2;A.PumpBidderJobs();check(upgrade(123,'MS').good,'stale work discarded')
check(not A.bidderError,'worker clean')
''')
print('PASS',l.globals().checks,'bidder checks; all Lua compiled')
