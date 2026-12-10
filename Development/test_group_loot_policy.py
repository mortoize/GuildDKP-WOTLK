import unittest
from pathlib import Path
from lupa.lua51 import LuaRuntime

SOURCE = Path(__file__).resolve().parents[1] / 'Source/ElvUI_GuildDKP'


class GroupLootPolicyTests(unittest.TestCase):
    def setUp(self):
        self.l = LuaRuntime(unpack_returned_tuples=True)
        self.l.execute('A={}; GetItemInfo=function()end')
        self.l.execute('assert(loadstring(...))("ElvUI_GuildDKP",A)', (SOURCE / 'GroupLootPolicy.lua').read_text('utf-8-sig'))

    def choice(self, **values):
        defaults = dict(method='group', valid=True, mode='NATIVE_NEED', quality=4,
                        bop=True, boe=False, equipment=True, lm=False, optIn=True,
                        collect=True, canNeed=True, canGreed=True, canDE=True)
        defaults.update(values)
        result = self.l.globals().A.DecideNativeLoot(self.l.table_from(defaults))
        return result['state'], result['rollType']

    def test_free_bop_never_passes_even_with_personal_opt_in(self):
        self.assertEqual(self.choice(), ('MANUAL', None))
        self.assertEqual(self.choice(lm=True), ('DKP', 3))
        self.assertEqual(self.choice(lm=True, canDE=False), ('DKP', 2))

    def test_epic_boe_and_collection_use_local_need_and_pass(self):
        for mode in ['NATIVE_NEED', 'COLLECT_LM']:
            with self.subTest(mode=mode):
                self.assertEqual(self.choice(mode=mode, bop=False, boe=True), ('DKP', 0))
                self.assertEqual(self.choice(mode=mode, bop=False, boe=True, lm=True), ('DKP', 1))
        self.assertEqual(self.choice(mode='COLLECT_LM'), ('DKP', 0))
        self.assertEqual(self.choice(mode='COLLECT_LM', lm=True, canNeed=False), ('MANUAL', None))

    def test_non_epic_equipment_de_precedes_binding_in_both_modes(self):
        for mode in ['NATIVE_NEED', 'COLLECT_LM']:
            for quality in [2, 3]:
                for boe in [True, False]:
                    with self.subTest(mode=mode, quality=quality, boe=boe):
                        self.assertEqual(self.choice(mode=mode, quality=quality, boe=boe, lm=True), ('DKP', 3))
                        self.assertEqual(self.choice(mode=mode, quality=quality, boe=boe, lm=True, canDE=False), ('DKP', 2))
                        self.assertEqual(self.choice(mode=mode, quality=quality, boe=boe), ('DKP', 0))

    def test_unknown_opt_out_simulation_and_master_never_guess(self):
        self.assertEqual(self.choice(optIn=False), ('NONE', None))
        self.assertEqual(self.choice(simulation=True), ('MANUAL', None))
        self.assertEqual(self.choice(valid=False), ('MANUAL', None))
        self.assertEqual(self.choice(mode='LEGACY'), ('MANUAL', None))
        self.assertEqual(self.choice(method='master'), ('NONE', None))
        self.assertEqual(self.choice(bop=False, boe=None), ('DKP', None))
        self.assertEqual(self.choice(material=True), ('NONE', None))
        self.assertEqual(self.choice(currency=True), ('NONE', None))
        self.assertEqual(self.choice(quality=3, equipment=False), ('NONE', None))

if __name__ == '__main__':
    unittest.main()
