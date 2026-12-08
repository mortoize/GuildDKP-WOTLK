"""Whole actual State/Runtime/ConfigTransfer, membership through public entry points."""
import json
import os
from pathlib import Path
import unittest
import zipfile
from lupa.lua51 import LuaRuntime
REPO=Path(__file__).resolve().parents[1]
def source(name):
    member='ElvUI_GuildDKP/'+name;archive=os.environ.get('GUILD_QUERY_TEST_ARCHIVE')
    if archive:
        with zipfile.ZipFile(archive)as z:return z.read(member).decode('utf-8-sig')
    return(REPO/'Source'/member).read_text(encoding='utf-8-sig')
def fixture():
    v=LuaRuntime(unpack_returned_tuples=True)
    v.execute('''A={};Now=100;Members={writer=true};Calls={};Decoded=0
      local M={GetName=function()return 'GuildDKP'end}
      ElvUI={{NewModule=function()return M end,RegisterModule=function()end}}
      function UnitIsInMyGuild(name)Calls[#Calls+1]=name;return Members[name:lower()]and 1 or nil end
      function GetNumGuildMembers()error('point membership enumerated guild')end
      function GetGuildRosterInfo()error('point membership read detailed rows')end
      function GetRealmName()return 'Realm'end;function GetGuildInfo()return 'Guild'end
      function IsInGuild()return true end;function GetTime()return Now end
      function UnitName()return 'Self'end
    ''')
    for name in ('State.lua','Runtime.lua','ConfigTransfer.lua'):v.execute(source(name),'GuildDKP',v.globals().A)
    v.execute('''A.CharacterName=function(n)return type(n)=='string'and n:match('^%a+$')and n end
      A.ConfigLimits={profiles=10,encoded=10000,offers=10}
      A.ConfigSafeTree=function()return true end
      A.ConfigDecodeTree=function(d)return d end
      A.serializer={Deserialize=function()Decoded=Decoded+1;return true,{op='OFFER',schema=1,id='id',title='Title',count=1,bytes=100,hash='1234abcd'}end}
    ''')
    return v
class NativeMembershipTests(unittest.TestCase):
    def test_member_query_preserves_true_nil_contract_and_normalization(self):
        v=fixture();self.assertTrue(v.eval("A.IsGuildMember('WRITER-Realm')"))
        self.assertIsNone(v.eval("A.IsGuildMember('Unknown')"))
        self.assertEqual(['writer','unknown'],list(v.globals().Calls.values()))
        for invalid in (None,42,''):
            self.assertIsNone(v.globals().A.IsGuildMember(invalid))
        self.assertEqual(2,len(v.globals().Calls))

    def test_config_sender_gate_uses_native_membership_before_deserialization(self):
        v=fixture();v.execute("A.ReceiveConfigComm('x','^1^T^t^^','GUILD','Outsider')")
        self.assertEqual(0,v.globals().Decoded)
        v.execute("A.ReceiveConfigComm('x','^1^T^t^^','GUILD','Writer')")
        self.assertEqual(1,v.globals().Decoded)
        state=v.globals().A.ConfigTransferState()
        self.assertEqual('Writer',state.offers['writer/id'].sender)
        self.assertEqual('OFFERED',state.offers['writer/id'].status)
        self.assertEqual(['outsider','writer'],list(v.globals().Calls.values()))

    def test_member_removal_and_missing_native_api_do_not_authorize_sender(self):
        v=fixture();v.execute("Members={};A.ReceiveConfigComm('x','^1^T^t^^','GUILD','Writer')")
        self.assertEqual(0,v.globals().Decoded)
        v.execute('UnitIsInMyGuild=nil')
        self.assertIsNone(v.eval("A.IsGuildMember('Writer')"))
        self.assertEqual(1,len(v.globals().Calls))

if __name__=='__main__':unittest.main(verbosity=2)
