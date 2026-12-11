"""Actual TOC and money journal; native chat/time are controlled host boundaries."""
import unittest
from profile_fixture import client

SETUP = r'''
Grouped=false;ChatOut={};local book=A.ActiveBook()
UnitIsInMyGuild=function(name)
 local key=A.Name(name);return (key=='writer'or key=='reader'or key=='chatbidder')and 1 or nil
end
function Post(id,reason)
 return assert(A.Adjust(book,id,'reader',7,reason or id,'Writer',time(),
  {kind='MANUAL',grossDelta=7,beforeN=220,beforeB=400,afterN=227,afterB=407},227))
end
function DB()return A.ActiveBook().financeAnnouncements end
function Group(n)local db=DB();return db.groups[db.order[n]] end
function Tick(n)for i=1,n or 1 do Now=Now+1;A.FinanceAnnouncementTick()end end
function Mature()Now=Now+3 end
function Count(channel,text)
 local n=0;for _,p in ipairs(ChatOut)do
  if p[2]==channel and(not text or p[1]:find(text,1,true))then n=n+1 end
 end;return n
end
'''

class AnnouncementProgressTests(unittest.TestCase):
    def setUp(self):
        self.l=client('Writer');self.l.execute(SETUP)

    def test_absent_raid_does_not_block_later_guild_groups(self):
        self.l.execute('''A.FinanceAnnouncementSettings().channels.RAID=true
          Post('first');Post('second');Post('third');Mature();Tick(10)
          assert(Count('GUILD')==3 and Count('RAID')==0)
          assert(not Group(1).completed and not Group(3).completed and DB().head==1)
          Grouped=true;Tick(10)
          assert(Count('GUILD')==3 and Count('RAID')==3 and DB().head==4)''')

    def test_unpaid_batch_does_not_freeze_ready_group_or_totals(self):
        self.l.execute('''Post('waiting');Group(1).batch='pending-batch';Group(1).memberIDs={'waiting','later'}
          local f=A.FinanceState();f.operations.waiting={id='waiting',bank='reader',state='DONE'}
          f.operations.later={id='later',bank='writer',state='SENT'}
          Post('ready');Mature();Tick(5)
          assert(Count('GUILD','ready')==1 and Count('GUILD','waiting')==0)
          assert(Group(1).messages==nil and Group(2).completed and DB().head==1)
          f.operations.later.state='CONFLICT';Tick(8)
          assert(Count('GUILD','waiting')==1 and Group(1).completed and DB().head==3)
          assert(Group(1).messages[1]:find('1 / 2',1,true))''')

    def test_channel_error_backoff_does_not_block_other_channel_or_group(self):
        self.l.execute('''Grouped=true;A.FinanceAnnouncementSettings().channels.RAID=true
          Post('one');Post('two');Mature();Attempts={}
          local native=SendChatMessage
          SendChatMessage=function(text,ch)
           Attempts[#Attempts+1]={GetTime(),ch,text}
           if ch=='GUILD'then error('guild failed')end;return native(text,ch)
          end
          Tick(12);assert(Count('RAID')==2 and Count('GUILD')==0)
          assert(not Group(1).sent.GUILD and Group(1).sent.RAID==#Group(1).messages)
          for i=2,#Attempts do assert(Attempts[i][1]-Attempts[i-1][1]>=1)end
          assert(Group(1).channelRetries.GUILD.failures>=2)
          SendChatMessage=native;Tick(40)
          assert(Count('RAID')==2 and Count('GUILD')==2 and DB().head==3)''')

    def test_both_channels_make_progress_before_long_group_finishes(self):
        self.l.execute('''Grouped=true;A.FinanceAnnouncementSettings().channels.RAID=true
          Post('long');Group(1).messages={'a','b','c','d'};Mature();Tick(2)
          assert(Count('GUILD')==1 and Count('RAID')==1)
          assert(Group(1).sent.GUILD==1 and Group(1).sent.RAID==1)
          Tick(12);assert(Count('GUILD')==4 and Count('RAID')==4 and Group(1).completed)''')

    def test_one_native_attempt_per_second_and_recursive_tick_is_inert(self):
        self.l.execute('''Post('one');Post('two');Mature();local native=SendChatMessage
          SendChatMessage=function(...)A.FinanceAnnouncementTick();return native(...)end
          A.FinanceAnnouncementTick();A.FinanceAnnouncementTick()
          assert(#ChatOut==1);Now=Now+.999;A.FinanceAnnouncementTick();assert(#ChatOut==1)
          Now=Now+.001;A.FinanceAnnouncementTick();assert(#ChatOut==2)''')

    def test_cold_waiting_groups_have_bounded_visits_and_eventual_progress(self):
        self.l.execute('''for i=1,65 do Post('n'..i);Group(i).updated=time()+100 end
          Mature();local original=A.FinanceAnnouncementProgress;local visits=0
          A.FinanceAnnouncementProgress=function(...)visits=visits+1;return original(...)end
          Tick();assert(visits>0 and visits<=16 and #ChatOut==0)
          Group(65).updated=time()-3
          for i=1,5 do local before=visits;Tick();assert(visits-before<=16)end
          assert(Count('GUILD','n65')==1 and DB().head==1)''')

    def test_completed_history_advances_in_bounded_steps_without_replay(self):
        self.l.execute('''for i=1,80 do Post('old'..i);Group(i).completed=time()end
          Post('current');Mature();Tick();assert(DB().head<=17 and #ChatOut==0)
          Tick(8);assert(Count('GUILD','current')==1 and #ChatOut==1 and DB().head==82)''')

    def test_settings_change_resumes_unsent_destination_without_duplicate(self):
        self.l.execute('''A.FinanceAnnouncementSettings().channels.RAID=true
          Post('one');Post('two');Mature();Tick(8);assert(Count('GUILD')==2)
          local c=A.FinanceAnnouncementSettings().channels;c.GUILD=false;Grouped=true
          Tick(8);assert(Count('GUILD')==2 and Count('RAID')==2 and DB().head==3)
          Post('third');Mature();Tick(8)
          assert(Count('GUILD')==2 and Count('RAID')==3 and Group(3).completed and DB().head==4)
          c.GUILD=true;Tick(8);assert(#ChatOut==5)''')

    def test_disabled_missing_destination_completes_existing_sent_groups(self):
        self.l.execute('''local c=A.FinanceAnnouncementSettings().channels;c.RAID=true
          Post('one');Post('two');Mature();Tick(8);c.RAID=false;Tick(8)
          assert(DB().head==3 and Group(1).completed and Group(2).completed and #ChatOut==2)
          c.RAID=true;Grouped=true;Tick(8);assert(#ChatOut==2)''')

    def test_restored_queue_keeps_partial_sent_indices(self):
        self.l.execute('''Grouped=true;A.FinanceAnnouncementSettings().channels.RAID=true
          Post('one');Post('two');Mature();Tick(2)
          Saved=A.Copy(DB());ChatOut={};A.ActiveBook().financeAnnouncements=Saved;Tick(12)
          assert(Count('GUILD')==0 and Count('RAID')==2 and Saved.head==3)
          assert(Saved.groups[Saved.order[1]].completed)''')

    def test_cross_vm_reload_keeps_retry_and_sent_indices_without_reposting_money(self):
        from lupa.lua51 import lua_type
        def plain(v):
            return {k:plain(x) for k,x in v.items()} if lua_type(v)=='table' else v
        def table(vm,v):
            return vm.table_from({k:table(vm,x) for k,x in v.items()}) if isinstance(v,dict) else v
        self.l.execute('''Grouped=true;A.FinanceAnnouncementSettings().channels.RAID=true
          Post('one');Mature();local native=SendChatMessage
          SendChatMessage=function(text,ch)if ch=='GUILD'then return false end;return native(text,ch)end
          Tick(2);assert(Count('RAID')==1 and not Group(1).sent.GUILD)
          assert(Group(1).channelRetries.GUILD.retryAt==Now+1)''')
        saved=plain(self.l.eval('DB()'));stamp=self.l.eval('Now')
        vm=client('Writer');vm.execute(SETUP);vm.globals().Restored=table(vm,saved)
        vm.globals().Now=stamp
        vm.execute('''Grouped=true;A.FinanceAnnouncementSettings().channels.RAID=true
          A.ActiveBook().financeAnnouncements=Restored
          A.FinanceAnnouncementTick();assert(#ChatOut==0)
          Tick(8);assert(Count('GUILD')==1 and Count('RAID')==0 and DB().head==2)
          assert(#A.ActiveBook().events==0 and Notes.Reader=='N:220 B:400')''')

    def test_native_false_and_error_never_advance_sent_index(self):
        self.l.execute('''Post('one');Mature();local native=SendChatMessage
          SendChatMessage=function()return false end;Tick()
          assert(not Group(1).sent.GUILD and Group(1).error and Group(1).channelRetries.GUILD.retryAt==Now+2)
          Tick();assert(not Group(1).sent.GUILD)
          SendChatMessage=function()error('native reject')end;Tick()
          assert(not Group(1).sent.GUILD and Group(1).channelRetries.GUILD.failures==2)
          SendChatMessage=native;Tick(8);assert(#ChatOut==1 and Group(1).completed)
          assert(not Group(1).channelRetries.GUILD and not Group(1).error)''')

    def test_legacy_retry_deadline_and_completed_groups_are_respected(self):
        self.l.execute('''Post('old');Post('new');Mature();Group(1).retryAt=Now+3
          Tick();assert(Count('GUILD','old')==0 and Count('GUILD','new')==1)
          Tick();assert(Count('GUILD','old')==0)
          Tick(5);assert(Count('GUILD','old')==1 and #ChatOut==2 and DB().head==3)''')

    def test_book_replacement_resets_cursor_without_cross_book_publication(self):
        self.l.execute('''A.FinanceAnnouncementSettings().channels.RAID=true
          Post('old');Post('other');Mature();Tick(8);local old=DB()
          A.ActiveBook().financeAnnouncements=nil;Post('fresh');Mature();Tick(4)
          assert(Count('GUILD','fresh')==1 and DB()~=old and not Group(1).sent.RAID)
          assert(old.groups[old.order[1]].sent.GUILD==1)''')

    def test_same_batch_still_merges_until_message_freezes_and_seen_dedups(self):
        self.l.execute('''local f=A.FinanceState();f.batches.b={rows={'a','b'},expectedCount=2}
          f.operations.a={id='a',batch='b',kind='MANUAL',bank='reader',state='DONE'}
          f.operations.b={id='b',batch='b',kind='MANUAL',bank='writer',state='SENT'}
          local b=A.ActiveBook();local extra={kind='MANUAL',batch='b',grossDelta=3}
          assert(A.Adjust(b,'a','reader',3,'batch','Writer',time(),extra,223));Mature();Tick(3)
          assert(#ChatOut==0 and Group(1).messages==nil)
          f.operations.b.state='DONE';assert(A.Adjust(b,'b','writer',3,'batch','Writer',time(),extra,303))
          assert(not A.Adjust(b,'a','reader',3,'duplicate','Writer',time(),extra,226))
          Mature();Tick(8);assert(#DB().order==1 and #Group(1).rows==2 and #ChatOut==1)
          assert(ChatOut[1][1]:find('+6',1,true) and #b.events==2)''')

    def test_exact_maturity_boundary_and_simulation_never_send_early(self):
        self.l.execute('''Post('age');A.FinanceAnnouncementTick();assert(#ChatOut==0)
          Now=Now+1;A.FinanceAnnouncementTick();assert(#ChatOut==0 and Group(1).messages==nil)
          Now=Now+1;A.FinanceAnnouncementTick();assert(#ChatOut==1)
          Post('simulated');Mature();A.sim={};Tick(4);assert(#ChatOut==1 and Group(2).messages==nil)
          A.sim=nil;Tick(4);assert(#ChatOut==2 and Group(2).completed)''')

    def test_missing_guild_and_native_api_recover_without_claiming_delivery(self):
        self.l.execute('''Grouped=true;A.FinanceAnnouncementSettings().channels.RAID=true
          IsInGuild=function()return false end;Post('one');Post('two');Mature();Tick(8)
          assert(Count('RAID')==2 and Count('GUILD')==0 and DB().head==1)
          IsInGuild=function()return true end;local native=SendChatMessage;SendChatMessage=nil;Tick(2)
          assert(Count('GUILD')==0 and not Group(1).sent.GUILD and not Group(2).sent.GUILD)
          SendChatMessage=native;Tick(12);assert(Count('GUILD')==2 and Count('RAID')==2 and DB().head==3)''')

    def test_legacy_failure_backoff_migrates_without_shortening_retry(self):
        self.l.execute('''Post('legacy');Mature();Group(1).failures=9;Group(1).retryAt=Now+2
          local native=SendChatMessage;SendChatMessage=function()return false end
          Tick();assert(not Group(1).channelRetries)
          Tick();assert(Group(1).channelRetries.GUILD.failures==10)
          assert(Group(1).channelRetries.GUILD.retryAt==Now+20)
          SendChatMessage=native;Tick(19);assert(#ChatOut==0)
          Tick(2);assert(#ChatOut==1)''')

    def test_actual_finance_wait_ack_conflict_and_repeated_apply_do_not_duplicate(self):
        self.l.execute('''local p=assert(A.PrepareManualAdjustment({'Reader'},7,'ACK chain'))
          local batch=assert(A.ApplyFinancePreview(p.id,'ACK chain'));DeferNote=true;A.FinanceTick()
          assert(PendingNote and #A.ActiveBook().events==0);Mature();Tick(3);assert(#ChatOut==0)
          local pending=PendingNote;Notes[pending[1]]=pending[2];PendingNote=nil;DeferNote=false
          A.FinanceTick();assert(#A.ActiveBook().events==1 and Notes.Reader=='N:227 B:407')
          Mature();Tick(8);assert(#ChatOut==1)
          assert(A.ApplyFinancePreview(p.id,'repeat')==batch);A.FinanceTick();Tick(8)
          assert(#ChatOut==1 and #A.ActiveBook().events==1)
          local q=assert(A.PrepareManualAdjustment({'Reader'},5,'CONFLICT chain'))
          assert(A.ApplyFinancePreview(q.id,'CONFLICT chain'));Notes.Reader='N:900 B:900'
          A.FinanceTick();Mature();Tick(8)
          assert(#ChatOut==1 and #A.ActiveBook().events==1 and Notes.Reader=='N:900 B:900')''')

if __name__=='__main__':unittest.main(verbosity=2)
