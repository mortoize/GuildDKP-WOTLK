"""Original-equipment Loot log; archived financial data and custody stay distinct."""
import json
from pathlib import Path
import unittest
from lupa.lua51 import LuaRuntime

ROOT=Path(__file__).resolve().parents[1]
CONFIG=json.loads((ROOT/'release-manifest.json').read_text('utf-8'))
SOURCE=(ROOT/CONFIG['files'][CONFIG['main_toc']]).parent

def fixture():
    v=LuaRuntime(unpack_returned_tuples=True)
    v.execute('''
      A={};ElvUI={{}};frames={};now=100
      function CreateFrame()local f={};function f:RegisterEvent()end;function f:SetScript(k,fn)self[k]=fn end;frames[#frames+1]=f;return f end
      function GetTime()return now end;function time()return 1000 end
      function GetNumRaidMembers()return 2 end;function GetNumPartyMembers()return 0 end
      function GetLootMethod()return 'group'end
      function GetItemInfo(value)local id=tonumber(tostring(value):match('(%d+)'));return 'Item '..id,'item:'..id,4,80,80,id==34057 and'Trade Goods'or'Miscellaneous',id==34057 and'Enchanting'or'Junk',1,''end
      function GetLootSlotLink(i)return slots[i]end;function GetNumLootItems()return #slots end
      function GetLootSlotInfo()return nil,nil,2 end
      function A.Text(hu,en)return hu end
    ''')
    load=v.eval('function(s,n)return assert(loadstring(s,n))("ElvUI_GuildDKP",A)end')
    load((SOURCE/'State.lua').read_text('utf-8'),'State.lua')
    load((SOURCE/'Integrations.lua').read_text('utf-8'),'Integrations.lua')
    v.execute('''
      book=A.Book();book.heldLoot={};book.raids={};book.fundReservations={}
      s=A.Session('RAID','Writer','ICC','10 NM',{writer={name='Writer'},reader={name='Reader'}})
      A.book=book;s.protocol=3;s.roles={lm='Writer',rl='Writer'};s.rolesAccepted=true;s.policy={schema=4};s.lm={matrix={[4]={NM='DKP',HC='DKP'}}}
      book.raids[s.id]=s;A.Active=function()return s end;A.ActiveBook=function()return book end
      A.IsHost=function()return true end;A.Viewer=function()return 'Writer'end
      A.GetRoster=function()return s.roster end;prefs=A.Settings();prefs.lootRecordMinimum=2;A.Prefs=function()return prefs end
      A.LMContextValid=function()return true end
      A.ObserveResultAuthorization=function()end;A.Publish=function()end;A.Transfer=function()error('unexpected transfer')end
      A.UpdateProvisionalWins=function()end
      A.LMDisenchantable=function(id)return id==50363 end
      A.NewDrop=function(value,boss,slot,window,source)return A.Drop(s,A.ItemID(value),value,boss,nil,slot,window,source)end
      slots={};A.lootWindow={id='WINDOW',boss='Boss',slots={}}
    ''')
    for name in ['GroupLootPolicy.lua','EpicLedger.lua','ProfileLoot.lua','History.lua','HistoryCanonical.lua']:
        load((SOURCE/name).read_text('utf-8'),name)
    runtime=(SOURCE/'Runtime.lua').read_text('utf-8')
    parser=runtime[runtime.index('local function escapePattern('):runtime.index('A.ParseLocalizedMessage=localized')+len('A.ParseLocalizedMessage=localized')]
    load(parser,'native-loot-parser')
    v.execute('''
      observed={id='OBS',name='ICC'}
      A.ObserveRaidHistory=function()return observed end
      LOOT_ITEM_MULTIPLE='%s receives loot: %sx%d.'
      LOOT_ITEM='%s receives loot: %s.'
    ''')
    return v

class CurrencyLootTests(unittest.TestCase):
    def test_currency_never_enters_manual_corpse_receipt_or_roll_processing(self):
        v=fixture()
        for item in [49426,47241,45624,40752,40753,29434,43228,44990,41596]:
            with self.subTest(item=item):
                v.globals().item=item
                v.execute('''
                  assert(A.IsCurrencyItem('item:'..item))
                  assert(not A.NewDrop('item:'..item))
                  slots={'item:'..item};A.CaptureEpicLoot()
                  assert(not A.ObserveEpicReceipt(item,'Writer','receipt',2))
                  GetLootRollItemLink=function()return 'item:'..item end
                  GetLootRollItemInfo=function()return 'tex','Currency',1,4,false,true,true,false end
                  RollOnLoot=function()error('currency roll was automated')end
                  s.lm.autoCollect=true;prefs.autoPassToLM=true
                  for _,f in ipairs(frames)do if f.OnEvent then f:OnEvent('START_LOOT_ROLL',1)end end
                  A.IsHost=function()return false end;A.Viewer=function()return 'Reader'end
                  for _,f in ipairs(frames)do if f.OnEvent then f:OnEvent('START_LOOT_ROLL',1)end end
                  A.IsHost=function()return true end;A.Viewer=function()return 'Writer'end
                  assert(#s.drops==0 and not next(book.heldLoot) and not next(book.loot))
                ''')

    def test_currency_receipt_is_excluded_from_optional_loot_log_without_deleting_archive(self):
        v=fixture()
        v.execute("local db=A.ObservedHistory();db.loot[1]={id='OLD',item=49426,quantity=2,character='Writer',stamp=1000,received=true};receipt=A.ObserveLootHistory('Writer receives loot: item:49426x2.')")
        self.assertIsNone(v.eval('receipt'))
        self.assertEqual(0,v.eval('#A.HistoryLootRows()'))
        self.assertEqual((49426,2,True),v.eval('A.ObservedHistory().loot[1].item,A.ObservedHistory().loot[1].quantity,A.ObservedHistory().loot[1].received'))
        self.assertEqual(0,v.eval('#s.drops'))
        self.assertEqual(0,v.eval('#book.loot'))

    def test_legacy_currency_is_retained_but_not_actionable_and_raid_tokens_still_work(self):
        v=fixture()
        v.execute('''
          legacy=A.Drop(s,49426,'Emblem');legacy.quality=4;legacy.custody='LM';legacy.reserve={character='Writer',cost=25}
          book.heldLoot[legacy.id]=A.Copy(legacy)
          assert(not A.FindHeldLoot(49426));assert(A.ProfileLootAction(s,legacy)=='IGNORE')
          assert(not A.RouteModernDrop(s,legacy))
          assert(not A.Transfer(legacy));assert(not A.Commit(legacy))
          assert(not A.StartRound(s,legacy,'DKP','MS',{opening=10,step=10,seconds=25},now))
          assert(#A.EpicRows(s.id)==0 and #A.LMProcessingRows(s)==0)
          assert(#s.drops==1 and book.heldLoot[legacy.id].item==49426 and legacy.reserve.cost==25)
          for _,id in ipairs({50363,52025,52026,49908,50226,50231})do
            assert(not A.IsCurrencyItem(id));assert(A.NewDrop('item:'..id))
          end
          assert(#A.EpicRows(s.id)==6 and #A.LMProcessingRows(s)==6)
        ''')

    def test_receipt_allocation_and_finance_progress_do_not_conflate_custody_with_award(self):
        v=fixture()
        v.execute("d={id='gear',status='WAIT',item=50363,custodian='Writer',receivedAt=1000}")
        self.assertEqual('UNCONFIRMED',v.eval('A.LootProgress(d).receipt'))
        v.execute("d.deliveryProof='annotation';d.pending={received=false}")
        self.assertEqual('UNCONFIRMED',v.eval('A.LootProgress(d).receipt'))
        v.execute("d.deliveryProof='NATIVE_TRADE_COMPLETE'")
        self.assertEqual('CONFIRMED',v.eval('A.LootProgress(d).receipt'))
        v.execute("d.receiptProof='CHAT_MSG_LOOT'")
        self.assertEqual('CONFIRMED',v.eval('A.LootProgress(d).receipt'))
        self.assertEqual('PENDING',v.eval('A.LootProgress(d).allocation'))
        self.assertEqual('UNPOSTED',v.eval('A.LootProgress(d).finance'))
        v.execute("d.reserve={character='Reader'};book.fundReservations.gear={state='HELD',cost=25}")
        self.assertEqual('SELECTED',v.eval('A.LootProgress(d).allocation'))
        self.assertEqual('HELD',v.eval('A.LootProgress(d).finance'))
        self.assertEqual(25,v.eval('A.LootProgress(d).cost'))
        v.execute("d.status='AWARDED';d.cost=25")
        self.assertEqual('DELIVERED',v.eval('A.LootProgress(d).allocation'))
        self.assertEqual('POSTED',v.eval('A.LootProgress(d).finance'))
        v.execute('d.cost=0')
        self.assertEqual(0,v.eval('A.LootProgress(d).cost'))
        self.assertEqual(0,v.eval('#book.loot'))

if __name__=='__main__':unittest.main(verbosity=2)
