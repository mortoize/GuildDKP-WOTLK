from profile_fixture import client

SETUP=r'''
local t=A.SelectedProfile('raid');local p=A.ProfileEditor('loot',t.defaults.loot)
p.matrix[4]={NM='ROLL',HC='DKP'};p.auctionStart='QUEUE';p.initialDelay=0;p.autoAward=false;p.autoCollect=false;assert(A.SaveProfile('loot',p.id))
local d=A.ProfileEditor('dkp',t.defaults.dkp);d.opening=25;d.step=7;assert(A.SaveProfile('dkp',d.id))
s=assert(A.BeginRaidTemplate(t.id,{rl='Writer',lm='Writer'}))
function held(item,mode)
 local d=A.Drop(s,item,'Item '..item);d.quality=4;d.raidSession=s.id;d.quantity=1;d.lootMode=mode
 d.custody='LM';d.custodian='Writer';d.confirmedCustodian='Writer';d.heldId=d.id;d.receiptProof='GROUP_RECEIPT';d.inspectionComplete=true;return d
end
'''
l=client();l.execute(SETUP)
l.execute(r'''
local normal,heroic,unknown=held(50363,'NM'),held(50364,'HC'),held(50365)
A.ProfileLootQueueTick(s);check(not s.round,'manual queue stays stopped until explicitly started')
assert(A.ControlLootQueue('START'));A.ProfileLootQueueTick(s)
check(s.round and s.round.drop==normal.id and s.round.mode=='ROLL'and s.round.opening==0,'Normal item starts a price-free ROLL auction')
assert(A.SubmitHost('Reader','ROLL',88,'WoW /roll'));A.Finish();check(s.round.winner.character=='Reader','roll result is retained before delivery')
A.ProfileLootQueueTick(s);check(s.round.drop==normal.id,'queue waits for physical delivery')
normal.pending={target='Reader',received=true};normal.deliveryProof='CHAT_MSG_LOOT';assert(A.Commit(normal))
A.ProfileLootQueueTick(s)
check(s.round.drop==heroic.id and s.round.mode=='DKP'and s.round.opening==25 and s.round.step==7,'next Heroic item uses its DKP profile values')
check(not A.SubmitHost('Reader','BID',24,'chat')and A.SubmitHost('Reader','BID',25,'chat'),'configured minimum is enforced')
check(not A.SubmitHost('Writer','BID',31,'chat')and A.SubmitHost('Writer','BID',32,'chat'),'STEP is a minimum raise')
A.Finish();DeferNote=true;heroic.pending={target='Writer',received=true};heroic.deliveryProof='CHAT_MSG_LOOT';A.Commit(heroic)
A.ProfileLootQueueTick(s);check(s.round and s.round.drop==heroic.id and not unknown.started,'unacknowledged note write blocks the next auction')
check(PendingNote~=nil,'actual deferred note operation exists')
Notes[PendingNote[1]]=PendingNote[2];PendingNote=nil;DeferNote=false;Now=Now+2;A.FinanceTick();A.RoleProtocolTick();A.ProfileLootQueueTick(s)
check(heroic.status=='AWARDED'and s.auctionQueue.paused and not s.round and not unknown.started,'unknown Normal/Heroic item waits for manual classification')
assert(A.ClassifyLoot(unknown,'NM','Original Normal drop'));assert(A.ControlLootQueue('RESUME'));A.ProfileLootQueueTick(s)
check(s.round and s.round.drop==unknown.id and s.round.mode=='ROLL','classified item can continue the same queue')
local round=s.round.id;assert(A.CancelLMAuction());check(s.auctionQueue.paused and unknown.queueBlocked=='CANCELLED','cancel pauses queue and blocks silent restart')
assert(A.ControlLootQueue('RESUME'));A.ProfileLootQueueTick(s);check(not s.round and s.auctionQueue.paused,'resume cannot silently re-auction a cancelled copy')
assert(A.Start(unknown));check(s.round.id~=round and not next(s.round.bids),'explicit manual start creates a fresh empty round')
print('PASS '..checks..' serial queue, minimum/STEP, receipt/ack, unknown-mode and cancel checks')
''')

l=client();l.execute(SETUP)
l.execute(r'''
local first,second=held(50363,'NM'),held(50364,'HC');assert(A.ControlLootQueue('START'));A.ProfileLootQueueTick(s);A.Finish();A.ProfileLootQueueTick(s)
check(first.noWinner and s.auctionQueue.paused and not second.started,'no-winner manual policy stops the queue without silent DE or skip')
for q=0,5 do local d={item=50000+q,quality=q,lootMode='NM'};s.lm.matrix[q]={NM='ROLL',HC='DKP'}
 check(A.ProfileLootAction(s,d)=='ROLL','Normal route uses configured quality cell')
 d.lootMode='HC';check(A.ProfileLootAction(s,d)=='DKP','Heroic route uses configured quality cell')
end
s.lm.boeMode='GUILD_BANK';A.RaidItemIsBoE=function()return true end
local d={item=50363,quality=4,lootMode='NM',reserve={character='Reader',cost=0}}
check(A.ProfileLootAction(s,d)=='RESERVE','specific reservation precedes generic BoE exception')
d.reserve=nil;check(A.ProfileLootAction(s,d)=='GUILD_BANK','configured guild-bank exception precedes matrix')
print('PASS '..checks..' no-winner, quality/mode matrix and reservation precedence checks')
''')

l=client();l.execute(SETUP)
l.execute(r'''
s.lm.auctionStart='AFTER_BOSS';s.auctionQueue.mode='AFTER_BOSS';s.auctionQueue.running=true
LootSlots={'item:50363'};A.lootWindow={id='bossloot',guid='boss-guid',boss='Lord Marrowgar',slots={}}
A.OnLMBossDefeated('Lord Marrowgar','DBM_Kill');A.CaptureEpicLoot()
local d=s.drops[1];d.lootMode='NM';check(d.bossBatch=='Lord Marrowgar','boss loot is associated with the identified encounter batch')
A.ProfileLootQueueTick(s);check(not s.round,'inspection quiet time is respected')
local combat=true;InCombatLockdown=function()return combat end;Now=Now+1;A.ProfileLootQueueTick(s);check(not s.round and s.auctionQueue.reason=='COMBAT','boss auto queue cannot start in combat')
combat=false;A.ProfileLootQueueTick(s);check(s.round and s.round.drop==d.id,'known complete boss batch starts after combat')
local count=#s.drops;A.CaptureEpicLoot();check(#s.drops==count,'repeated capture cannot duplicate the batch copy')
print('PASS '..checks..' boss batch, inspection, combat and capture dedup checks')
''')

l=client();l.execute(SETUP)
l.execute(r'''
s.lm.autoCollect=true;LootSlots={'item:50363'};A.lootWindow={id='collect',boss='Lord Marrowgar',guid='collection-guid',slots={}}
GetMasterLootCandidate=function(i)if i==1 then return 'Writer'elseif i==2 then return 'Reader'end end
UnitIsUnit=function(a,b)return UnitName(a)==UnitName(b)end
A.CaptureEpicLoot();local d=s.drops[1];d.lootMode='NM';local notes=NoteWrites or 0
A.ProfileCollectionTick(s);check(d.custodyPending and not d.custody,'native collection request is not receipt proof')
check(not A.ConfirmLMCustody(d.item,'Writer',d.id,'CHAT_MSG_LOOT'),'receipt before slot clearance cannot confirm custody')
d.custodyPending.slotCleared=true;check(A.ConfirmLMCustody(d.item,'Writer',d.id,'CHAT_MSG_LOOT')and d.custody=='LM','receipt and slot clearance confirm the exact held copy')
check((NoteWrites or 0)==notes and #A.EpicRows(s.id)==1,'collection never charges DKP and epic remains in shared ledger')
local info=GetItemInfo;GetItemInfo=function(id)if id==2 then return 'Rare item','item:2',3,200,80,'Armor',nil,nil,'INVTYPE_TRINKET'end;return info(id)end
LootSlots={'item:2'};A.lootWindow={id='greenblue',guid='blue-guid',boss='Rotface',slots={}};s.lm.disenchanter='Reader'
A.CaptureEpicLoot();local blue=s.drops[2];A.ProfileCollectionTick(s)
check(blue and blue.quality==3 and blue.custodyPending.route=='DE','Rare quality matrix routes a native copy to disenchanter')
blue.custodyPending.slotCleared=true;assert(A.ConfirmLMCustody(2,'Reader',blue.id,'CHAT_MSG_LOOT'))
check(blue.status=='AWARDED'and #A.EpicRows(s.id)==1 and (NoteWrites or 0)==notes,'Rare operation settles without entering epic log or charging DKP')
check(#A.LMProcessingRows(s)==2 and #A.EpicRows(s.id)==1,'LM manages all processed copies while shared raid ledger remains epic-only')
print('PASS '..checks..' native collection, receipt proof, Rare DE and epic-only ledger checks')
''')

l=client();l.execute(SETUP)
l.execute(r'''
s.lm.autoCollect=true;s.auctionQueue.mode='AFTER_BOSS';s.auctionQueue.running=true
GetLootMethod=function()return 'group'end
A.RaidCatalog=function()return {{item=50363,boss='Lord Marrowgar',modes={['25 NM']=true}}}end
A.RecordProfileLootBoss(s,'Lord Marrowgar')
check(A.ObserveEpicReceipt(50363,'Writer','Received',1),'Group Loot receipt records actual custody')
local d=s.drops[1];check(d.bossBatch=='Lord Marrowgar'and d.inspectionComplete,'Group Loot receipt joins only its identified boss batch')
Now=Now+1;A.ProfileLootQueueTick(s);check(s.round and s.round.mode=='ROLL','post-boss queue supports collected Group Loot too')
A.CancelLMAuction()
s.lm.groupDistribution='COLLECT_LM';s.lm.lootPolicyABI=1;s.lm.nativeMethod='group'
GetLootRollTimeLeft=function()return 60000 end
local canNeed=false;local chosen
GetLootRollItemLink=function()return 'item:50363'end
GetLootRollItemInfo=function()return 'tex','Item',1,4,false,canNeed,true,false end
RollOnLoot=function(id,kind)chosen=kind end
Event('START_LOOT_ROLL',7,60000);A.GroupLootTick();check(chosen==nil,'LM cannot auto-Need an ineligible item')
canNeed=true;Event('START_LOOT_ROLL',8,60000);A.GroupLootTick();check(chosen==1,'eligible collector auto-Needs only with opt-in')
Me='Reader';A.Prefs().autoPassToLM=false;chosen=nil;Event('START_LOOT_ROLL',9,60000);A.GroupLootTick();check(chosen==nil,'other clients never pass without their own opt-in')
A.Prefs().autoPassToLM=true;Event('START_LOOT_ROLL',9,60000);A.GroupLootTick();check(chosen==0,'opted-in member controls only its own Pass')
print('PASS '..checks..' Group Loot batch and own Need/Pass checks')
''')

l=client();l.execute(SETUP)
l.execute(r'''
local d=held(50363,'NM');d.queueReadyAt=10000;assert(A.ControlLootQueue('START'));A.session=nil;Now=10
A.RestoreModernSession();check(A.Active()==s and s.auctionQueue.paused and s.auctionQueue.reason=='RECOVERY_REVIEW','reload restores policy but pauses automatic progression for review')
A.ProfileLootQueueTick(s);check(not s.round,'restored queue never restarts itself')
assert(A.ControlLootQueue('RESUME'));A.ProfileLootQueueTick(s);check(s.round and s.round.drop==d.id,'reviewed resume is not stuck on a previous-client uptime clock')
print('PASS '..checks..' restored queue and monotonic-clock checks')
''')
