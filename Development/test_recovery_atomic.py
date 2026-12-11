"""Actual recovery callback publishes only fully prepared owned state."""
import unittest
from profile_fixture import client

SETUP=r'''
s=A.Session('recover','Writer','ICC','25',A.GetRoster());s.protocol=3;s.active=true;s.rolesAccepted=true
s.roles={rl='Writer',lm='Reader',epoch='e'};s.recoveryRequired=true;s.serial=3;s.revision=7
s.drops={{id='old',item=50363,status='WAIT'}};s.round={id='old-round',drop='old',phase='OPEN'}
s.recoveryHistory={{actor='prior',reason='prior'}};A.session=s;A.book.live=s;A.book.raids={recover=s}
A.book.heldLoot={old={id='old',item=50363}};ChatOut={};NetOut={}
OldDrops=s.drops;OldRound=s.round;OldHeld=A.book.heldLoot;OldHistory=s.recoveryHistory
function Data()
 return {session=s.id,epoch='e',revision=9,serial=5,reason='reviewed recovery',
  drops={{id='new',item=50363,quality=4,status='WON',custody='LM'}},loot={}}
end
function ReceiveRecovery(d,sender)
 Receive(A.serializer:Serialize('LM_RECOVERY',d),'WHISPER',sender or 'Writer')
end
function Unchanged()
 assert(s.drops==OldDrops and s.round==OldRound and A.book.heldLoot==OldHeld and s.recoveryHistory==OldHistory)
 assert(s.drops[1].id=='old'and s.serial==3 and s.revision==7 and s.recoveryRequired)
 assert(not OldHeld.new and #OldHistory==1 and #A.book.events==0 and #A.book.loot==0 and not NoteWrites)
end
'''
class RecoveryAtomicTests(unittest.TestCase):
    def setUp(self):self.l=client('Reader');self.l.execute(SETUP)
    def test_bad_later_drop_preserves_all_prior_state_and_retry_succeeds(self):
        self.l.execute('''local d=Data();d.drops[2]=42
          local ok=pcall(ReceiveRecovery,d);assert(not ok);Unchanged()
          d.drops[2]=nil;ReceiveRecovery(d)
          assert(s.drops[1].id=='new'and A.book.heldLoot.new and not s.recoveryRequired)
          assert(s.serial==5 and s.revision==11 and #s.recoveryHistory==2 and #A.book.events==0 and not NoteWrites)''')
    def test_bad_held_id_does_not_install_first_valid_held_item(self):
        self.l.execute('''local d=Data();d.drops[2]={item=50363,status='WAIT',custody='LM'}
          local ok=pcall(ReceiveRecovery,d);assert(not ok);Unchanged()''')
    def test_bad_round_or_loot_cannot_publish_new_drops(self):
        for field in ('round','loot'):
            with self.subTest(field=field):
                v=client('Reader');v.execute(SETUP);v.globals().Field=field
                v.execute('local d=Data();d[Field]=42;local ok=pcall(ReceiveRecovery,d);assert(not ok);Unchanged()')
    def test_observers_see_completed_recovery_before_announcement_and_publish(self):
        self.l.execute('''local notices,publications=0,0
          A.AnnounceLM=function()
           assert(not s.recoveryRequired and s.drops[1].id=='new'and s.round==nil and #s.recoveryHistory==2)
           notices=notices+1
          end
          local publish=A.Publish;A.Publish=function(...)
           assert(not s.recoveryRequired and s.drops[1].id=='new'and s.round==nil and #s.recoveryHistory==2)
           publications=publications+1;return publish(...)
          end
          local d=Data();d.round={id='incoming',drop='new',phase='OPEN'};ReceiveRecovery(d)
          assert(notices==1 and publications==1 and s.recoveryHistory[2].round=='incoming')
          assert(s.drops[1].status=='WAIT'and s.drops[1].started==nil)''')
    def test_stale_epoch_and_wrong_authority_leave_state_unchanged(self):
        self.l.execute("local d=Data();d.epoch='old';ReceiveRecovery(d);Unchanged();d.epoch='e';ReceiveRecovery(d,'Chatbidder');Unchanged()")

if __name__=='__main__':unittest.main(verbosity=2)
