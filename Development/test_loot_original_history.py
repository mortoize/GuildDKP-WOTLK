import unittest
from profile_fixture import client
from test_group_loot_runtime import SETUP

class OriginalLootHistoryTests(unittest.TestCase):
 def setUp(self):
  self.vm=client('Writer');self.vm.execute(SETUP)
  self.vm.execute("A.Prefs().lootRecordMinimum=2;A.LMDisenchantable=function(id)return id==50363 or id==2 end")

 def test_original_survives_receipt_and_winner_updates_same_row(self):
  self.vm.execute("Event('START_LOOT_ROLL',1,60000);assert(#s.drops==1);local d=s.drops[1];local db=A.ObservedHistory();assert(#db.loot==1 and db.loot[1].originDrop==d.id and not db.loot[1].character);assert(A.ObserveEpicReceipt(50363,'Writer','receipt',1));assert(#A.HistoryLootRows()==1 and not db.loot[1].character);d.status='AWARDED';d.winner='Reader';d.cost=0;A.ActiveBook().loot={{id=d.id..':AWARD',item=d.item,quality=4,character='Reader',mode='ROLL',roll=96,stamp=time()}};A.ActiveBook().lootSerial=1;A.Touch(s);A.UpdateProvisionalWins(s);local rows=A.HistoryLootRows();assert(#rows==1 and rows[1].originDrop==d.id and rows[1].character=='Reader'and rows[1].mode=='ROLL'and rows[1].roll==96);assert(#db.loot==1)")

 def test_quality_choice_freezes_at_observation_and_material_never_logs(self):
  self.vm.execute("A.Prefs().lootRecordMinimum=4;RollItem=2;Quality=3;Event('START_LOOT_ROLL',1,60000);assert(#A.ObservedHistory().loot==0);A.Prefs().lootRecordMinimum=2;A.RecordCanonicalLoot(s,s.drops[1]);assert(#A.ObservedHistory().loot==0);Event('START_LOOT_ROLL',2,60000);assert(#A.ObservedHistory().loot==1 and A.ObservedHistory().loot[1].item==2);RollItem=34057;Quality=4;Event('START_LOOT_ROLL',3,60000);assert(#s.drops==2 and #A.HistoryLootRows()==1)")

 def test_same_item_copies_are_distinct_and_ambiguous_receipt_is_not_custody(self):
  self.vm.execute("Event('START_LOOT_ROLL',1,60000);Event('START_LOOT_ROLL',2,60000);local db=A.ObservedHistory();assert(#db.loot==2 and db.loot[1].originDrop~=db.loot[2].originDrop);assert(not A.ObserveEpicReceipt(50363,'Writer','receipt',1));assert(not s.drops[1].custody and not s.drops[2].custody and not next(A.ActiveBook().heldLoot or{}));assert(s.receiptAmbiguity.item==50363)")

 def test_non_disenchantable_is_actionable_but_not_visible_in_log(self):
  self.vm.execute("A.LMDisenchantable=function()return false end;Event('START_LOOT_ROLL',1,60000);assert(#s.drops==1 and #A.ObservedHistory().loot==0);assert(A.ProfileLootAction(s,s.drops[1])=='ROLL');assert(#A.HistoryLootRows()==0)")

 def test_item_cache_receipt_recovery_preserves_original(self):
  self.vm.execute("local gi=GetItemInfo;local cached=false;GetItemInfo=function(id)if id==50363 and not cached then return end;return gi(id)end;Event('START_LOOT_ROLL',1,60000);assert(#s.drops==1 and #A.ObservedHistory().loot==0);assert(not A.ObserveEpicReceipt(50363,'Writer','receipt',1));assert(not s.drops[1].custody);cached=true;Event('GET_ITEM_INFO_RECEIVED',50363,true);assert(s.drops[1].custody=='LM'and s.drops[1].receiptProof=='CHAT_MSG_LOOT');assert(#A.HistoryLootRows()==1)")

if __name__=='__main__':unittest.main()
