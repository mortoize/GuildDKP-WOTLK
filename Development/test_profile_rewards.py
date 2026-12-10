from profile_fixture import client

SETUP=r'''
local t=A.SelectedProfile('raid');t.common.completionEnabled=true;t.common.completionModes={NM=false,HC=true};t.common.minHeroicBosses=8
t.common.enabled=false;t.modes.NM.enabled=false;t.modes.HC.enabled=false;t.modes.NM.finish=30;t.modes.HC.finish=50
local c=A.ProfileEditor('consumables');c.enabled=true
c.groups.POTION={items={[40211]=true,[40212]=true},stages={{count=0,dkp=0},{count=11,dkp=10},{count=21,dkp=20}}}
c.groups.FLASK_ELIXIR={items={[46376]=true,[39666]=true,[40072]=true},stages={{count=0,dkp=0},{count=1,dkp=5},{count=3,dkp=15}}}
assert(A.SaveProfile('consumables'));t.defaults.consumables=c.id
local r=A.ProfileEditor('roles');r.tankEnabled=true;r.healerEnabled=true;r.tank=12;r.healer=20;assert(A.SaveProfile('roles'));t.defaults.roles=r.id
s=assert(A.BeginRaidTemplate(t.id,{rl='Writer',lm='Writer'}))
function use(who,item,n)for i=1,n do Now=Now+3;assert(A.RecordConsumable(who,item,Now,'FIXTURE',who..':'..item..':'..i))end end
'''
l=client();l.execute(SETUP)
l.execute(r'''
use('Reader',40211,6);use('Reader',40212,5);use('Reader',46376,2);use('Reader',39666,3);use('Reader',40072,2)
check(not A.RecordConsumable('Reader',40072,Now,'FIXTURE','Reader:40072:2'),'duplicate observation cannot inflate a group')
local counts=A.ProfileConsumableCounts(s)
check(counts.reader.POTION==11 and counts.reader.FLASK_ELIXIR==4,'mixed potions pool and two flasks plus three battle plus two guardian produce four units')
assert(A.SetObservedRaidRole('Reader','TANK','Tank observed'));assert(A.SetObservedRaidRole('Reader','HEALER','Healer observed'))
for i=1,8 do local boss=A.EncounterDefs.ICC.bosses[i];s.rewardState.bosses[boss..'/25']={name=boss,difficulty='25 HC'}end
assert(A.MarkRaidSuccess('MANUAL','The Lich King','25 NM','Verified Normal kill'))
check(s.success and not s.rewardState.batches.RAID_END and not s.completionGate.modeMet,'wrong target mode blocks only completion DKP')
check(s.rewardState.batches['CONSUMABLE_GROUP/reader/POTION'].amount==10 and s.rewardState.batches['CONSUMABLE_GROUP/reader/FLASK_ELIXIR'].amount==15,'highest group stages pay once each despite disabled boss rewards')
check(s.rewardState.batches['ROLE/reader'].amount==20,'shared role bank receives higher eligible reward once')
for i=1,40 do Now=Now+.4;A.RewardTick();A.RaidLifecycleTick()end
check(Notes.Reader=='N:265 B:445'and s.rewardsClosed,'real finance/ack engine pays only the three success bonuses')
local events=#A.book.events;A.FinalizeRaidRewards(s);check(#A.book.events==events,'repeated finalization never duplicates group awards')
print('PASS '..checks..' combined groups, target gate, role and acknowledged finance checks')
''')

l=client();l.execute(SETUP)
l.execute(r'''
A.Person=function(name)if A.Name(name)=='chatbidder'then return {mainKey='reader'}end end
use('Reader',39666,1);use('Chatbidder',40072,1)
local b,chars=A.ProfileConsumableCounts(s)
check(b.reader.FLASK_ELIXIR==0 and chars.reader.BATTLE==1 and chars.chatbidder.GUARDIAN==1,'half pairs on two alts cannot form an elixir pair')
check(not A.ObserveRaidPotion('Reader',53908,true,Now,15),'preexisting aura is not a new observed use')
check(A.AbortRaid('No final boss')and not s.rewardState.batches['CONSUMABLE_GROUP/reader/FLASK_ELIXIR'],'abort never grants consumable or role success bonuses')
print('PASS '..checks..' cross-alt pairing, prebuff and abort checks')
''')

for kills,target,expected in [(7,'HC',None),(8,'HC',50),(8,'NM',None)]:
    l=client();l.execute(SETUP)
    l.globals().TestKills=kills;l.globals().TestTarget=target
    amount=l.execute(r'''
for i=1,TestKills do local boss=A.EncounterDefs.ICC.bosses[i];s.rewardState.bosses[boss..'/25']={name=boss,difficulty='25 HC'}end
assert(A.MarkRaidSuccess('MANUAL','The Lich King','25 '..TestTarget,'Confirmed'))
return s.rewardState.batches.RAID_END and s.rewardState.batches.RAID_END.amount
''')
    assert amount==expected,(kills,target,amount,expected)
print('PASS 3 independent completion mode/HC-count boundary cases')
