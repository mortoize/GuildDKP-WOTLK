"""B11: one fresh roster per context, preserving the public context contract."""
import unittest

from profile_fixture import client
from test_group_loot_runtime import SETUP


class LootContextWorkTests(unittest.TestCase):
    def vm(self):
        vm = client("Writer")
        vm.execute(SETUP)
        vm.execute('''RosterReads=0;ContextCopies=0
          NativeRoster={writer={guid='GUID-WRITER'},reader={unit='party1'}}
          A.GetRoster=function()RosterReads=RosterReads+1;return NativeRoster end
          local unitGUID=UnitGUID
          UnitGUID=function(unit)if unit=='party1'then return 'GUID-READER'end
            if unitGUID then return unitGUID(unit)end end
          local copy=A.Copy;A.Copy=function(value,...)
            if type(value)=='table'and value.api==1 and value.source then ContextCopies=ContextCopies+1 end
            return copy(value,...)
          end
          s.roles.rl='Writer';s.roles.lm='Reader'
          GetLootThreshold=function()return 2 end''')
        return vm

    def test_context_reads_roster_once_for_both_guids(self):
        vm = self.vm()
        vm.execute('''local c=MortoizeGuildDKPRaidLootAPI.GetContext()
          assert(c.api==1 and c.source=='ACTIVE'and c.status=='READY')
          assert(c.lm=='Reader'and c.rl=='Writer'and c.lmGUID=='GUID-READER'and c.nativeWriterGUID=='GUID-WRITER')
          assert(c.desiredMethod=='group'and c.actualMethod=='group'and c.desiredThreshold==2 and c.actualThreshold==2)
          assert(c.groupDistribution=='COLLECT_LM'and c.collectionActive and not c.settlementOnly)
          assert(c.sessionID==s.id and c.rolesEpoch==s.roles.epoch and c.policyRevision==s.lm.revision)
          assert(c.guild==GetRealmName()..':'..GetGuildInfo('player')and c.realm==GetRealmName())''')
        self.assertEqual((1, 1), (vm.globals().RosterReads, vm.globals().ContextCopies))

    def test_next_query_sees_changed_guids_and_missing_member(self):
        vm = self.vm()
        vm.execute('''local first=A.GetRaidLootContext();assert(first.lmGUID=='GUID-READER')
          NativeRoster={writer={guid='GUID-NEW-WRITER'}}
          local second=A.GetRaidLootContext()
          assert(second.nativeWriterGUID=='GUID-NEW-WRITER'and second.lmGUID==nil)
          assert(first.nativeWriterGUID=='GUID-WRITER'and first.lmGUID=='GUID-READER')''')
        self.assertEqual(2, vm.globals().RosterReads)

    def test_not_ready_and_rejected_plans_never_read_roster(self):
        for label, setup, status in [
            ("not_ready", "A.book=nil", "NOT_READY"),
            ("missing", "A.Active=function()end;A.SelectedProfile=function()end", "MISSING"),
            ("unsaved", "A.Active=function()end;A.ProfileDirty=function()return true end", "UNSAVED_PROFILE"),
            ("invalid", "A.Active=function()end;A.ValidateComponentProfile=function()end", "INVALID_PROFILE"),
        ]:
            with self.subTest(case=label):
                vm = self.vm()
                vm.execute(setup)
                result = vm.eval("A.GetRaidLootContext()")
                self.assertEqual((status, False, 0),
                                 (result.status, result.collectionActive, vm.globals().RosterReads))

    def test_public_copy_and_settlement_keep_native_fields_fresh(self):
        vm = self.vm()
        vm.execute('''local c=MortoizeGuildDKPRaidLootAPI.GetContext();c.lm='mutated'
          s.rewardsClosed=true;GetLootMethod=function()return 'master'end
          local next=MortoizeGuildDKPRaidLootAPI.GetContext()
          assert(next.lm=='Reader'and s.roles.lm=='Reader')
          assert(next.source=='ACTIVE'and next.settlementOnly and not next.collectionActive)
          assert(next.actualMethod=='master'and next.desiredMethod=='group')''')
        self.assertEqual((2, 2), (vm.globals().RosterReads, vm.globals().ContextCopies))

    def test_planned_context_has_no_session_and_uses_current_roles(self):
        vm = self.vm()
        vm.execute('''A.Active=function()end;A.Prefs().roles={rl='Writer',lm='Reader'}
          local c=A.GetRaidLootContext()
          assert(c.source=='PLANNED'and c.status=='READY'and not c.collectionActive and not c.settlementOnly)
          assert(c.sessionID==nil and c.rolesEpoch==nil and c.nativeState=='PLANNED')
          assert(c.lm=='Reader'and c.lmGUID=='GUID-READER'and c.nativeWriterGUID=='GUID-WRITER')''')
        self.assertEqual(1, vm.globals().RosterReads)


if __name__ == "__main__":
    unittest.main(verbosity=2)
