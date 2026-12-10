import unittest
from profile_fixture import client


SETUP = r'''
local t=A.SelectedProfile('raid');local p=A.ProfileEditor('loot',t.defaults.loot)
p.nativeMethod='group';p.groupDistribution='COLLECT_LM';p.lootPolicyABI=1;p.threshold=2;p.autoCollect=true
p.matrix[4]={NM='ROLL',HC='ROLL'};p.boeMode='AUCTION';assert(A.SaveProfile('loot',p.id))
s=assert(A.BeginRaidTemplate(t.id,{rl='Writer',lm='Writer'}))
GetLootMethod=function()return 'group'end
Rolls={};Confirms={};Popups={};RollItem=50363;Quality=4;BOP=true;CanNeed=true;CanDE=true
local gi=GetItemInfo
GetItemInfo=function(id)if id==2 then return 'Rare equipment','item:2',3,80,0,'Armor','Plate',1,'INVTYPE_CHEST'end;return gi(id)end
GetLootRollItemLink=function()return 'item:'..RollItem end
GetLootRollTimeLeft=function()return 60000 end
GetLootRollItemInfo=function()return 'icon','Item',1,Quality,BOP,CanNeed,true,CanDE end
RollOnLoot=function(id,kind)Rolls[#Rolls+1]={id=id,kind=kind}end
ConfirmLootRoll=function(id,kind)Confirms[#Confirms+1]={id=id,kind=kind}end
StaticPopup_Hide=function(which,id)Popups[#Popups+1]={which=which,id=id}end
'''


class GroupLootRuntimeTests(unittest.TestCase):
    def setUp(self):
        self.l = client('Writer')
        self.l.execute(SETUP)

    def test_deferred_choice_and_exact_bop_confirmation(self):
        self.l.execute("Event('START_LOOT_ROLL',1,60000);assert(#Rolls==0);A.GroupLootTick();assert(#Rolls==1 and Rolls[1].kind==1)")
        self.l.execute("Event('CONFIRM_LOOT_ROLL',2,1);A.GroupLootTick();assert(#Confirms==0)")
        self.l.execute("Event('CONFIRM_LOOT_ROLL',1,1);A.GroupLootTick();assert(#Confirms==1 and Confirms[1].id==1 and Confirms[1].kind==1);assert(Popups[#Popups].id==1)")
        self.l.execute("Event('START_LOOT_ROLL',1,60000);Event('CONFIRM_LOOT_ROLL',1,1);A.GroupLootTick();assert(#Rolls==1 and #Confirms==1)")

    def test_free_bop_and_manual_choice_never_auto_pass_or_confirm(self):
        self.l.execute("Me='Reader';A.Prefs().autoPassToLM=true;s.lm.groupDistribution='NATIVE_NEED';Event('START_LOOT_ROLL',1,60000);A.GroupLootTick();assert(#Rolls==0)")
        self.l.execute("s.lm.groupDistribution='COLLECT_LM';Event('START_LOOT_ROLL',2,60000);assert(MortoizeGuildDKPRaidLootAPI.NotifyManualRoll(2,0));RollOnLoot(2,0);A.GroupLootTick();assert(#Rolls==1 and Rolls[1].kind==0)")
        self.l.execute("Event('CONFIRM_LOOT_ROLL',2,1);A.GroupLootTick();assert(#Confirms==0)")

    def test_simulation_and_changed_epoch_cancel_without_native_writes(self):
        self.l.execute("local demo=assert(A.StartModernSimulation(25,'SAME'));demo.session.lm.groupDistribution='COLLECT_LM';demo.session.lm.lootPolicyABI=1;demo.session.lm.autoCollect=true;Event('START_LOOT_ROLL',1,60000);A.GroupLootTick();assert(#Rolls==0 and #Confirms==0);A.sim=nil")
        self.l.execute("Event('START_LOOT_ROLL',2,60000);s.roles.epoch='different';A.GroupLootTick();assert(#Rolls==0)")

    def test_non_epic_native_de_and_material_receipt_guard(self):
        self.l.execute("RollItem=2;Quality=3;Event('START_LOOT_ROLL',1,60000);A.GroupLootTick();assert(#Rolls==1 and Rolls[1].kind==3)")
        self.l.execute("CanDE=false;Event('START_LOOT_ROLL',2,60000);A.GroupLootTick();assert(#Rolls==2 and Rolls[2].kind==2)")
        self.l.execute("local n=#s.drops;RollItem=34057;Quality=4;Event('START_LOOT_ROLL',3,60000);A.GroupLootTick();assert(#s.drops==n and #Rolls==2);assert(not A.ObserveEpicReceipt(34057,'Writer','Material',2));assert(A.ProfileLootAction(s,{item=34057,quality=4})=='IGNORE')")

    def test_member_pass_is_local_and_never_creates_custody(self):
        self.l.execute("Me='Reader';A.Prefs().autoPassToLM=true;Event('START_LOOT_ROLL',701,60000);Event('START_LOOT_ROLL',702,60000);A.GroupLootTick();assert(#Rolls==2 and Rolls[1].kind==0 and Rolls[2].kind==0);assert((Rolls[1].id==701 or Rolls[1].id==702) and Rolls[1].id~=Rolls[2].id);assert(#s.drops==0 and #A.ActiveBook().loot==0 and not next(A.ActiveBook().heldLoot or {}))")

    def test_profile_validation_preserves_explicit_mode_and_rejects_unknown(self):
        self.l.execute("local p=A.Copy(s.policy.loot);assert(A.ValidateComponentProfile('loot',p).groupDistribution=='COLLECT_LM');p.groupDistribution='FUTURE';assert(not A.ValidateComponentProfile('loot',p))")

    def test_cancel_before_start_and_expired_confirmation_are_terminal(self):
        self.l.execute("Event('CANCEL_LOOT_ROLL',1);Event('START_LOOT_ROLL',1,60000);A.GroupLootTick();assert(#Rolls==0 and #s.drops==0);Event('START_LOOT_ROLL',2,60000);A.GroupLootTick();assert(#Rolls==1);Event('CANCEL_LOOT_ROLL',2);Event('CONFIRM_LOOT_ROLL',2,1);Event('START_LOOT_ROLL',2,60000);A.GroupLootTick();assert(#Rolls==1 and #Confirms==0)")

    def test_receipt_outside_active_raid_cannot_create_or_confirm_custody(self):
        self.l.execute("Event('START_LOOT_ROLL',1,60000);local d=s.drops[1];A.LMContextValid=function()return false end;assert(not A.ObserveEpicReceipt(50363,'Writer','receipt in another raid',1));assert(not d.custody and not next(A.ActiveBook().heldLoot or{}));A.GroupLootTick();assert(#Rolls==0 and #A.ActiveBook().loot==0)")

    def test_native_only_roll_end_releases_observation_without_fabricating_receipt(self):
        self.l.execute("s.lm.groupDistribution='NATIVE_NEED';Event('START_LOOT_ROLL',1,60000);A.GroupLootTick();local d=s.drops[1];Event('CANCEL_LOOT_ROLL',1);assert(d.status=='CLOSED'and d.nativeOnly and not d.receiptProof and not d.custody);assert(not next(A.ActiveBook().heldLoot or{}));assert(A.ObserveEpicReceipt(50363,'Reader','actual native receipt',1));assert(#s.drops==1 and d.custodian=='Reader'and d.receiptProof=='CHAT_MSG_LOOT');local rows=A.HistoryLootRows();assert(#rows==1 and rows[1].character=='Reader'and rows[1].mode=='NATIVE');assert(#A.ActiveBook().loot==0)")
        self.l.execute("s.lm.groupDistribution='COLLECT_LM';RollItem=2;Quality=3;Event('START_LOOT_ROLL',2,60000);A.GroupLootTick();Event('CANCEL_LOOT_ROLL',2);local d=s.drops[2];assert(d.status=='CLOSED'and d.disposition=='DE_PENDING'and not d.receiptProof and not d.custody and #A.ActiveBook().loot==0)")

if __name__ == '__main__':
    unittest.main()
