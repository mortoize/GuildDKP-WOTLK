"""Current TOC, native note gates, lazy blocker discovery and lifecycle mutations."""
import unittest
from profile_fixture import client

SETUP=r'''
UnitIsInMyGuild=function(name)local k=A.Name(name);return(k=='writer'or k=='reader'or k=='chatbidder')and 1 or nil end
function History(n)
 local s=A.Session('history','Writer','ICC','25',A.GetRoster());s.active=false
 for i=1,n or 1 do s.drops[i]={id='d'..i,item=50363,status='WAIT'}end
 A.book.raids={history=s};return s
end
function Note(bank)return {bank=bank or 'reader',character='Reader',note={before=Notes.Reader,after='N:213 B:400',sent=time()}}end
function Probe(bank)
 return A.OfficerCredit(bank or 'reader',1,{character='Reader',note={before='N:219 B:399',after=Notes.Reader,sent=time()}})
end
function Warm()local n,e=Probe();assert(n==220,e)end
function Blocked()local n,e=Probe();assert(n==nil and e==A.Text('Átadás könyvelésére vár.','Waiting for delivery accounting.'),tostring(n)..':'..tostring(e))end
function Queue(amount)
 return assert(A.QueueMoney('MANUAL','Reader',amount or 5,amount or 5,'blocker chain',{manualFinance=true}))
end
Watch={};Visits=0;local nativeIpairs=ipairs
ipairs=function(t)
 local iter,state,key=nativeIpairs(t)
 if Watch[t]then return function(s,k)local i,v=iter(s,k);if i then Visits=Visits+1 end;return i,v end,state,key end
 return iter,state,key
end
'''

class FinanceBlockerTests(unittest.TestCase):
    def setUp(self):
        self.l=client('Writer');self.l.execute(SETUP)

    def test_quiet_history_rows_are_discovered_only_once(self):
        self.l.execute('''local s=History(1000);Watch[s.drops]=true
          Warm();assert(Visits==1000);for i=1,20 do Warm()end
          assert(Visits==1000 and not NoteWrites and #A.book.events==0)''')

    def test_first_blocker_stops_before_cold_tail_and_is_reused(self):
        self.l.execute('''local s=History(1000);s.drops[1].pending=Note();Watch[s.drops]=true
          Blocked();assert(Visits==1);for i=1,20 do Blocked()end
          assert(Visits==1 and not NoteWrites)''')

    def test_partial_discovery_continues_for_other_bank_and_rechecks_positive(self):
        self.l.execute('''local s=History(100);s.drops[1].pending=Note();s.drops[90].pending=Note('writer');Watch[s.drops]=true
          Blocked();assert(Visits==1)
          local n=Probe('writer');assert(n==nil and Visits==90)
          s.drops[1].pending=nil;Warm();assert(Visits==100)
          local before=Visits;Warm();assert(Visits==before)''')

    def test_new_native_note_after_warm_negative_blocks_finance_until_release(self):
        self.l.execute('''local s=History();Warm();local d=s.drops[1]
          d.pending={bank='reader',character='Reader',target='Reader'};DeferNote=true
          local n=A.OfficerDebit('reader',7,d.pending);assert(n==nil and d.pending.note and PendingNote)
          Blocked();local op=Queue();A.FinanceTick()
          assert(op.state=='QUEUED' and #A.book.events==0 and NoteWrites==1)
          Notes[PendingNote[1]]=PendingNote[2];PendingNote=nil;DeferNote=false
          A.FinanceTick();assert(op.state=='QUEUED' and NoteWrites==1)
          d.pending=nil;A.FinanceTick()
          assert(op.state=='DONE' and #A.book.events==1 and NoteWrites==2 and Notes.Reader=='N:218 B:405')
          A.FinanceTick();assert(#A.book.events==1 and NoteWrites==2)''')

    def test_legacy_archived_blocker_is_not_limited_to_active_raid(self):
        self.l.execute('''local old=History();old.drops[1].pending=Note('ReAdEr')
          A.session=A.Session('active','Writer','ICC','25',A.GetRoster())
          assert(not A.FinancialBusy('Reader'));Blocked()
          local op=Queue();A.FinanceTick();assert(op.state=='QUEUED' and not NoteWrites)
          old.drops[1].pending=nil;A.FinanceTick();assert(op.state=='DONE' and NoteWrites==1)''')

    def test_active_only_busy_keeps_winner_fallback_and_reward_row_exception(self):
        self.l.execute('''local old=History();old.drops=nil
          local s=A.Session('active','Writer','ICC','25',A.GetRoster());A.session=s
          local d={pending={note={}},winner={bank='reader'}};s.drops={d}
          local ok,busy=pcall(A.FinancialBusy,'Reader');assert(ok and busy);d.pending=nil
          local row={bank='reader',note={}};s.rewardState={batches={b={rows={row}}}}
          assert(A.FinancialBusy('Reader') and not A.FinancialBusy('Reader',row))
          row.done=true;assert(not A.FinancialBusy('Reader'))''')

    def test_reward_rows_are_indexed_and_native_note_creation_invalidates_empty(self):
        self.l.execute('''History();local s=A.Session('active','Writer','ICC','25',A.GetRoster());A.session=s
          local rows={};for i=1,500 do rows[i]={bank='reader',character='Reader',done=i~=500}end
          s.rewardState={batches={b={rows=rows}}};Watch[rows]=true
          assert(not A.FinancialBusy('Reader'));assert(Visits==500)
          for i=1,20 do assert(not A.FinancialBusy('Reader'))end;assert(Visits==500)
          DeferNote=true;local n=A.OfficerCredit('reader',1,rows[500]);assert(n==nil and rows[500].note)
          assert(A.FinancialBusy('Reader') and not A.FinancialBusy('Reader',rows[500]))
          rows[500].done=true;assert(not A.FinancialBusy('Reader'))''')

    def test_queue_reward_touch_introduces_legacy_note_after_warm_empty(self):
        self.l.execute('''local s=A.Session('active','Writer','ICC','25',A.GetRoster());A.session=s
          s.rewardState={batches={}};assert(not A.FinancialBusy('Reader'))
          assert(A.QueueRaidReward(s,'legacy',1,'legacy',{{bank='reader',note={before=Notes.Reader}}},false))
          assert(A.FinancialBusy('Reader'))''')

    def test_reward_container_and_session_replacement_are_fresh(self):
        self.l.execute('''local s=A.Session('active','Writer','ICC','25',A.GetRoster());A.session=s
          s.rewardState={batches={}};assert(not A.FinancialBusy('Reader'))
          s.rewardState={batches={b={rows={{bank='reader',note={}}}}}};assert(A.FinancialBusy('Reader'))
          s.rewardState.batches={};assert(not A.FinancialBusy('Reader'))
          local next=A.Session('next','Writer','ICC','25',A.GetRoster());A.session=next
          next.rewardState={batches={b={rows={{bank='reader',note={}}}}}};assert(A.FinancialBusy('Reader'))''')

    def test_touch_rebuilds_empty_index_for_own_drop_mutation(self):
        self.l.execute('''local s=History();Warm();s.drops[1].pending=Note();A.Touch(s);Blocked()
          s.drops[1].pending=nil;A.Touch(s);Warm()''')

    def test_accepted_state_full_and_single_drop_refresh_blockers(self):
        for field in ('drops','drop'):
            with self.subTest(field=field):
                v=client('Reader');v.execute(SETUP);v.globals().Field=field
                v.execute('''local s=History();A.session=s
                  Probe();local d={id='d1',item=50363,pending=Note()}
                  local data={id=s.id,name=s.name,difficulty=s.difficulty,revision=1,active=true}
                  data[Field]=Field=='drops'and {d}or d
                  Receive(A.serializer:Serialize('STATE',data),'RAID','Writer')
                  assert(A.session.drops[1].pending and A.session.drops[1].pending.note)
                  Blocked();assert(not NoteWrites)''')

    def test_projected_raid_insertion_invalidates_warm_empty_history(self):
        self.l.execute('''History();Warm();local other=A.Session('other','Writer','ICC','25',A.GetRoster())
          other.drops={{id='other1',item=50363,pending=Note()}}
          A.ReconcileProjectedLoot(other);Blocked();assert(A.book.raids.other==other)''')

    def test_accepted_ledger_inplace_and_appended_rows_refresh_blockers(self):
        for append in (False,True):
            with self.subTest(append=append):
                v=client('Writer');v.execute(SETUP);v.globals().Append=append
                v.execute('''local s=History();A.session=s;s.active=true;s.protocol=3;s.rolesAccepted=true
                  s.roles={rl='Writer',lm='Reader',epoch='e'};Warm()
                  local d={id=Append and 'new' or 'd1',item=50363,quality=4,pending=Note()}
                  Receive(A.serializer:Serialize('LEDGER_PAGE',{session=s.id,epoch='e',revision=1,rows={d}}),'WHISPER','Reader')
                  assert(A.FindDrop(s,d.id).pending.note);Blocked();assert(not NoteWrites)''')

    def test_failed_map_build_never_publishes_negative_or_skips_bad_row(self):
        self.l.execute('''local s=History(2);s.drops[2]=42
          for i=1,2 do local ok=pcall(Probe);assert(not ok and not NoteWrites)end
          s.drops[2]={pending=Note()};Blocked();assert(not NoteWrites)''')

    def test_book_and_raids_root_replacement_do_not_reuse_old_negative(self):
        self.l.execute('''local s=History();Warm();local old=A.book
          A.book=A.Copy(old);A.book.raids.history.drops[1].pending=Note();Blocked()
          A.book=old;Warm();A.book.raids={new={drops={{pending=Note()}}}};Blocked()
          A.book.raids={};Warm()''')

    def test_name_override_uses_fresh_fallback_instead_of_cached_classification(self):
        self.l.execute('''local s=History();Warm();local original=A.Name
          A.Name=function(v)return original(v)end
          s.drops[1].pending=Note();Blocked();s.drops[1].pending=nil;Warm()
          s.drops[1].pending=Note();A.Name=original;Blocked()
          s.drops[1].pending=nil;Warm()''')

    def test_first_bank_order_and_conflict_do_not_skip_blocked_operation(self):
        self.l.execute('''local s=History();s.drops[1].pending=Note();local first=Queue(5);local second=Queue(7)
          A.FinanceTick();assert(first.state=='QUEUED' and second.state=='QUEUED' and not NoteWrites)
          first.state='CONFLICT';A.FinanceTick();assert(second.state=='QUEUED' and not NoteWrites)
          first.state='CANCELLED';s.drops[1].pending=nil;A.FinanceTick()
          assert(second.state=='DONE' and #A.book.events==1 and NoteWrites==1 and Notes.Reader=='N:227 B:407')''')

    def test_expected_note_and_native_permission_still_gate_after_cache_hit(self):
        self.l.execute('''History();Warm();local op=Queue();op.expected=Notes.Reader;Notes.Reader='N:900 B:900'
          A.FinanceTick();assert(op.state=='CONFLICT' and not NoteWrites and #A.book.events==0)
          Notes.Reader='N:220 B:400';op.state='CANCELLED';local next=Queue();CanEditOfficerNote=function()return false end
          A.FinanceTick();assert(next.state=='QUEUED' and not NoteWrites and #A.book.events==0)''')

    def test_finance_tick_blocked_reward_is_live_but_done_or_except_rows_are_not(self):
        self.l.execute('''History();local s=A.Session('active','Writer','ICC','25',A.GetRoster());A.session=s
          local row={bank='reader',note={}};s.rewardState={batches={b={rows={row},done=true,deferred=true}}}
          local op=Queue();A.FinanceTick();assert(op.state=='QUEUED' and not NoteWrites)
          row.done=true;A.FinanceTick();assert(op.state=='DONE' and NoteWrites==1)
          assert(not A.FinancialBusy('Reader'))''')

    def test_bank_identity_change_rejects_warm_index_operation_before_native_write(self):
        for required in (False,True):
            with self.subTest(required_bank=required):
                v=client('Writer');v.execute(SETUP);v.globals().Required=required
                v.execute('''History();Warm();local op=Queue();if Required then op.requiredBank='reader'end
                  Notes.Reader='Writer';A.ResetIdentityCache();A.FinanceTick()
                  assert(op.state=='CONFLICT' and op.error=='IDENTITY_CHANGED' and not NoteWrites and #A.book.events==0)''')

    def test_failed_group_scan_retries_same_group_and_recovers_without_clean_negative(self):
        self.l.execute('''local s=History();s.drops=nil
          for i=1,2 do local ok=pcall(Probe);assert(not ok and not NoteWrites)end
          s.drops={{pending=Note()}};Blocked();assert(not NoteWrites)''')

    def test_simulation_and_native_reward_scopes_keep_their_own_blockers(self):
        self.l.execute('''local s=A.Session('native','Writer','ICC','25',A.GetRoster());A.session=s
          s.rewardState={batches={}};assert(not A.FinancialBusy('Reader'))
          local sim=A.Session('sim','Writer','ICC','25',A.GetRoster())
          sim.rewardState={batches={b={rows={{bank='reader',note={}}}}}}
          A.sim={viewer='Writer',session=sim,book={raids={},finance={operations={},order={}}}}
          assert(A.FinancialBusy('Reader'));A.sim=nil;assert(not A.FinancialBusy('Reader'))
          assert(not NoteWrites and #A.book.events==0)''')

    def test_existing_legacy_note_gains_delivery_bank_before_wait_ack_without_touch(self):
        self.l.execute('''local s=History();s.active=true;A.session=s;local d=s.drops[1]
          d.status='RESERVED';d.reserve={character='Reader',cost=7};d.pending=Note();d.pending.bank=nil
          Warm();A.Commit(d,true);assert(d.pending.bank=='reader' and d.pending.note and not NoteWrites)
          Blocked()''')

    def test_begin_raid_archives_old_pending_note_after_warm_negative(self):
        self.l.execute('''local old=History();A.session=old;A.book.raids={};old.drops[1].pending=Note();Warm()
          local t=A.SelectedProfile('raid');t.common.enabled=true;t.modes.HC.enabled=true
          local s,e=A.BeginRaidTemplate(t.id,{rl='Writer',lm='Writer'});assert(s,e)
          assert(A.book.raids.history==old and A.session==s);Blocked();assert(not NoteWrites)''')

    def test_cross_vm_saved_book_restores_pending_note_and_releases_without_duplicate(self):
        from lupa.lua51 import lua_type
        def plain(v):return {k:plain(x)for k,x in v.items()}if lua_type(v)=='table'else v
        def table(vm,v):return vm.table_from({k:table(vm,x)for k,x in v.items()})if isinstance(v,dict)else v
        self.l.execute('local s=History();s.drops[1].pending=Note();Blocked();Queue()')
        book=plain(self.l.eval('A.book'))
        vm=client('Writer');vm.execute(SETUP);vm.globals().Restored=table(vm,book)
        vm.execute('''History();Warm();A.book=Restored;Blocked();A.FinanceTick()
          local f=A.FinanceState();local op=f.operations[f.order[1]]
          assert(op.state=='QUEUED' and not NoteWrites and #A.book.events==0)
          A.book.raids.history.drops[1].pending=nil;A.FinanceTick();A.FinanceTick()
          assert(op.state=='DONE' and #A.book.events==1 and NoteWrites==1 and Notes.Reader=='N:225 B:405')''')

    def test_role_session_archives_old_pending_note_after_warm_negative(self):
        v=client('Reader');v.execute(SETUP)
        v.execute('''local s=History();A.session=s;A.book.raids={};s.drops[1].pending=Note();Probe()
          Receive(A.serializer:Serialize('RAID_SESSION',{id='new',protocol=3,host='Writer',name='ICC',difficulty='25',
           roles={rl='Writer',lm='Writer',epoch='e'},drops={},revision=1,active=true}),'RAID','Writer')
          assert(A.session.id=='new' and A.book.raids.history==s);Blocked();assert(not NoteWrites)''')

    def test_raid_finalization_registers_current_pending_raid_after_warm_negative(self):
        self.l.execute('''local s=History();A.session=s;A.book.raids={};s.active=true;s.protocol=3;s.rolesAccepted=true
          s.roles={rl='Writer',lm='Writer',epoch='e'};s.rewardState={batches={},deferred={}}
          s.rewardPolicy={enabled=false};s.rewardPolicies={};s.drops[1].pending=Note();Warm()
          assert(A.FinalizeRaidRewards(s) and A.book.raids.history==s);Blocked();assert(not NoteWrites)''')

    def test_recovery_failure_preserves_prior_drops_and_keeps_retry_safe(self):
        v=client('Reader');v.execute(SETUP)
        v.execute('''local s=History();A.session=s;s.active=true;s.protocol=3;s.rolesAccepted=true
          s.roles={rl='Writer',lm='Reader',epoch='e'};s.recoveryRequired=true;Probe()
          local d={session=s.id,epoch='e',revision=2,serial=1,reason='native recovery',drops={{id='new',pending=Note()},42}}
          local ok=pcall(function()Receive(A.serializer:Serialize('LM_RECOVERY',d),'WHISPER','Writer')end)
          assert(not ok and s.drops[1].id=='d1' and not s.drops[1].pending and s.recoveryRequired)
          assert(not NoteWrites);d.drops={d.drops[1]};d.drops[1].item=50363;d.drops[1].quality=4;d.drops[1].status='WAIT'
          Receive(A.serializer:Serialize('LM_RECOVERY',d),'WHISPER','Writer')
          assert(s.drops[1].id=='new' and not s.recoveryRequired);Blocked();assert(not NoteWrites)''')

    def test_retained_legacy_note_writers_invalidate_the_modern_index(self):
        import profile_fixture
        for module,method,args in [('OfficerNotes.lua','OfficerDebit',"'reader',7,pending,true"),
                                   ('RaidRewards.lua','OfficerCredit',"'reader',1,pending")]:
            with self.subTest(module=module):
                v=client('Writer');v.execute(SETUP)
                v.execute('s=History();Warm();pending={bank="reader",character="Reader"};s.drops[1].pending=pending;DeferNote=true')
                modern=v.globals().A[method]
                v.eval('function(source)assert(loadstring(source))("ElvUI_GuildDKP",A)end')((profile_fixture.h.SOURCE/module).read_text('utf-8-sig'))
                legacy=v.globals().A[method];v.globals().A[method]=modern;v.globals().Legacy=legacy
                v.execute('local n=Legacy('+args+');assert(n==nil and pending.note);Blocked();assert(NoteWrites==1)')

if __name__=='__main__':unittest.main(verbosity=2)
