import os,unittest
from pathlib import Path
from profile_fixture import client
from test_group_loot_runtime import SETUP

BRIDGE=Path(os.environ.get('MRC_LOOT_BRIDGE_SOURCE',str(Path(__file__).parent/'IntegrationFixtures/mrc_dkp_loot_bridge.lua')))

class RaidLootContractTests(unittest.TestCase):
 def setUp(self):
  self.vm=client('Writer');self.vm.execute(SETUP)

 def test_public_context_and_real_premade_bridge_keep_dkp_as_native_writer(self):
  self.vm.execute("MortoizesRaidCooldowns={Copy=function(_,x)return A.Copy(x)end,ManagementGuildKey=function()return GetRealmName()..':'..GetGuildInfo('player')end,InviteNameKey=function(_,n)return A.Name(n)end};M=MortoizesRaidCooldowns")
  self.vm.execute(BRIDGE.read_text('utf-8-sig'))
  self.vm.execute("local c=MortoizeGuildDKPRaidLootAPI.GetContext();assert(c.source=='ACTIVE'and c.status=='READY'and c.sessionID==s.id and c.lm=='Writer'and c.desiredMethod=='group'and c.groupDistribution=='COLLECT_LM');local p={guild=c.guild,raid=c.raid,size=c.size};local run={plan=p};assert(M:RefreshPremadeLoot(run).lm=='Writer');assert(run.effectiveLM=='Writer');c.lm='Other';assert(MortoizeGuildDKPRaidLootAPI.GetContext().lm=='Writer');local n=#Rolls;s.rewardsClosed=true;M:RefreshPremadeLoot(run);assert(not run.effectiveLM and #Rolls==n)")

 def test_master_routes_de_before_boe_and_epic_boe_before_auction(self):
  self.vm.execute("s.lm.nativeMethod='master';s.lm.groupDistribution=nil;s.lm.boeMode='GUILD_BANK';s.lm.matrix[3]={NM='ROLL',HC='ROLL'};A.RaidItemIsBoE=function()return true end;assert(A.ProfileLootAction(s,{item=2,quality=3})=='DE');assert(A.ProfileLootAction(s,{item=50363,quality=4})=='GUILD_BANK');A.RaidItemIsBoE=function()return false end;assert(A.ProfileLootAction(s,{item=50363,quality=4,lootMode='NM'})=='ROLL');s.lm.matrix[4].HC='DKP';assert(A.ProfileLootAction(s,{item=50363,quality=4,lootMode='HC'})=='DKP');assert(A.ProfileLootAction(s,{item=34057,quality=4})=='IGNORE')")

 def test_local_expiry_cache_and_ineligible_need_never_fall_back_to_need(self):
  self.vm.execute("CanNeed=false;Event('START_LOOT_ROLL',1,60000);A.GroupLootTick();assert(#Rolls==0);Event('CANCEL_LOOT_ROLL',1);CanNeed=true;GetLootRollTimeLeft=function()return 1 end;Event('START_LOOT_ROLL',2,1);Now=Now+1;A.GroupLootTick();assert(#Rolls==0 and #Confirms==0)")

 def test_native_ingress_accepts_feature_and_blocks_legacy_downgrade(self):
  self.vm.execute("desc=A.RaidSessionDescriptor(s);assert(desc.lootPolicyABI==1 and desc.configVersion==4)")
  desc=self.vm.eval("A.serializer:Serialize('LOOT_POLICY_SESSION',desc)")
  peer=client('Reader');peer.globals().packet=desc
  peer.execute("NativeReceive(packet,'RAID','Writer');Advance(.2);local r=assert(A.Active(),'native ingress');assert(r.id and r.lootPolicyABI==1 and r.rolesAccepted and r.policy.loot.groupDistribution=='COLLECT_LM','feature context');local id=r.id;local d=A.Copy(r);d.id='downgrade';d.lootPolicyABI=nil;A.HandleRoleProtocol('RAID_SESSION',d,'RAID','Writer');assert(A.Active().id==id,'downgrade rejected')")

 def test_private_roll_ids_do_not_cross_public_drop_boundary(self):
  self.vm.execute("Event('START_LOOT_ROLL',1,60000);local d=s.drops[1];assert(d.localRollID==1);local p=A.PublicEpicDrop(d);assert(not p.localRollID and not p.localRollActor and p.nativeBOP==true and p.id==d.id)")

 def test_group_collection_boe_is_roll_even_when_legacy_profile_says_bank_or_dkp(self):
  self.vm.execute("A.RaidItemIsBoE=function()return true end;s.lm.boeMode='GUILD_BANK';s.lm.matrix[4]={NM='DKP',HC='DKP'};assert(A.ProfileLootAction(s,{item=50363,quality=4,lootMode='HC'})=='ROLL');A.RaidItemIsBoE=function()return false end;assert(A.ProfileLootAction(s,{item=50363,quality=4,nativeBOP=true,lootMode='HC'})=='DKP');local p=A.Copy(s.policy.loot);p.nativeMethod='KEEP';assert(not A.ValidateComponentProfile('loot',p));p.nativeMethod='group';p.lootPolicyABI=nil;assert(not A.ValidateComponentProfile('loot',p))")

 def test_mode_picker_exposes_three_modes_and_fixes_effective_threshold_without_rewriting_session(self):
  self.vm.execute("local p=A.ProfileEditor('loot');local pages=A.LootMasterRoleOptions().args.auction.args;local c=pages.collection.args;assert(c.distribution.values.NATIVE_NEED and c.distribution.values.COLLECT_LM and c.distribution.values.MASTER);c.distribution.set(nil,'NATIVE_NEED');assert(p.nativeMethod=='group'and p.groupDistribution=='NATIVE_NEED'and p.threshold==2 and p.matrix[3].NM=='DE');assert(c.threshold.disabled()and c.method.hidden()and pages.routing.args.quality4.disabled());c.distribution.set(nil,'MASTER');assert(p.nativeMethod=='master'and not p.groupDistribution and p.boeMode=='GUILD_BANK');c.distribution.set(nil,'COLLECT_LM');assert(p.nativeMethod=='group'and p.groupDistribution=='COLLECT_LM'and p.boeMode=='AUCTION');assert(s.lm.groupDistribution=='COLLECT_LM'and s.lm.nativeMethod=='group')")

if __name__=='__main__':unittest.main()
