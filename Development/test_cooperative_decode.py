"""Real original/fork parser and actual staged native receiver; no game process."""
import tempfile,unittest
from pathlib import Path
from serializer_iterator_fixture import client,peer_file,original_path,candidate_text,NEXT_SHA,digest

SETUP=r'''
function Fragments(text,sender)
 sender=sender or 'Writer';local size=243
 if #text<=size then A.BoundedReceive('MORTGDKP2',text,'WHISPER',sender);return end
 A.BoundedReceive('MORTGDKP2\1',text:sub(1,size),'WHISPER',sender);local pos=size+1
 while pos+size<=#text do Now=Now+.03;A.BoundedReceive('MORTGDKP2\2',text:sub(pos,pos+size-1),'WHISPER',sender);pos=pos+size end
 Now=Now+.03;A.BoundedReceive('MORTGDKP2\3',text:sub(pos),'WHISPER',sender)
end
function Tick(n)
 for i=1,n or 1 do local f=A.commGuardFrame;if f.scripts.OnUpdate then Now=Now+.016;f.scripts.OnUpdate(f,.016)end end
end
function Drain()for i=1,1000 do local f=A.commGuardFrame;if not f.scripts.OnUpdate then return end;Tick()end;error('decoder did not finish')end
function Payload(text)
 return A.serializer:Serialize('HISTORY',{after=0,cursor=1,more=false,rows={{id='large',seq=1,item=50363,character='Reader',cost=10,reason=text}}})
end
function Work(text)
 local marker={};local make=A.NewCommDecodeFactory(A.serializer,marker);local w=assert(make(text))
 local state,value,m;for i=1,2000 do state,value,m=A.ResumeCommDecode(w);if state~='yield'then return state,value,m,w end end;error('worker stuck')
end
function Canon(v)
 if type(v)=='number'and v~=v then return 'number:nan'end
 if type(v)=='table'then local rows={};for k,x in pairs(v)do rows[#rows+1]=Canon(k)..'='..Canon(x)end;table.sort(rows);return '{'..table.concat(rows,';')..'}'end
 return type(v)..':'..tostring(v)
end
function Equivalent(text)
 local old,kind,data=A.serializer:Deserialize(text)
 local allowed,why=A.CommPreflight(text)
 local state,v=Work(text)
 if not allowed then assert(state=='reject'and v==why);return end
 if state=='fallback'then assert(A.CommDecodeDiagnostics.active==0);return end
 assert(state=='decoded'and v[1]==old,'decode success changed')
 if old then assert(Canon(v[2])==Canon(kind)and Canon(v[3])==Canon(data),'decoded data changed')end
 assert(A.CommDecodeDiagnostics.active==0)
end
'''

class CooperativeDecodeTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.temp=tempfile.TemporaryDirectory(prefix='gdkp-iterator-peer-')
        cls.peer,cls.peer_mode=peer_file(cls.temp.name)
    @classmethod
    def tearDownClass(cls):cls.temp.cleanup()
    def setUp(self):
        self.l=client('Reader',self.peer);self.l.execute(SETUP)

    def test_exact_reviewed_peer_extension_and_owner_capability(self):
        self.assertEqual(digest(candidate_text()),NEXT_SHA)
        self.assertEqual(digest(self.peer.read_text('utf-8-sig')),NEXT_SHA)
        self.l.execute("assert(A.serializer.iteratorDeserializeVersion==1 and A.serializer.iteratorDeserializeOwner==A.serializer.Deserialize)")

    def test_large_actual_history_remains_private_until_complete(self):
        self.l.execute('''local p=Payload(string.rep(' ',180000));Fragments(p);assert(#A.book.loot==0)
          Tick();assert(#A.book.loot==0 and A.CommDecodeDiagnostics.active==1 and A.CommDecodeDiagnostics.yields>0)
          Drain();assert(#A.book.loot==1 and #A.book.loot[1].reason==180000)
          assert(A.CommDiagnostics.parsed==1 and A.CommDiagnostics.completed==1 and A.CommDecodeDiagnostics.active==0)''')

    def test_canonical_large_string_does_not_invoke_default_deserialize(self):
        self.l.execute('''local p=Payload(string.rep('x',480000));local default=A.serializer.Deserialize;local calls=0
          debug.sethook(function(event)if event=='call'and debug.getinfo(2,'f').func==default then calls=calls+1 end end,'c')
          Fragments(p);Drain();debug.sethook()
          assert(calls==0 and #A.book.loot==1 and A.CommDecodeDiagnostics.decoded==1 and A.CommDecodeDiagnostics.fallback==0)''')

    def test_exact_byte_limit_and_next_byte_match_raw_admission(self):
        self.l.execute('''local header='^1^SSTATE^S';local p=header..string.rep('x',524288-#header-2)..'^^'
          assert(#p==524288);Equivalent(p);Equivalent(p..'x')
          assert(A.CommDecodeDiagnostics.active==0)''')

    def test_unknown_capability_and_changed_limits_keep_current_native_route(self):
        self.l.execute('''local version=A.serializer.iteratorDeserializeVersion
          A.serializer.iteratorDeserializeVersion=2
          Fragments(Payload(string.rep('x',20000)));Drain();assert(#A.book.loot==1 and A.CommDecodeDiagnostics.started==0)
          A.serializer.iteratorDeserializeVersion=version
          local w=assert(A.NewCommDecodeFactory(A.serializer,{})(Payload(string.rep(' ',20000))))
          assert(A.CommDecodeCurrent(w));local cap=A.CommLimits.bytes;A.CommLimits.bytes=cap-1
          assert(not A.CommDecodeCurrent(w));A.CommLimits.bytes=cap;assert(A.CommDecodeCurrent(w));A.CancelCommDecode(w)
          local iter=A.serializer.DeserializeIterator
          w=assert(A.NewCommDecodeFactory(A.serializer,{})(Payload(string.rep(' ',20000))))
          A.serializer.DeserializeIterator=function(...)return iter(...)end;assert(not A.CommDecodeCurrent(w))
          A.serializer.DeserializeIterator=iter;A.CancelCommDecode(w);assert(A.CommDecodeDiagnostics.active==0)''')

    def test_sanitization_and_escape_chunk_boundary_preserve_original(self):
        self.l.execute('''for _,n in ipairs({2046,2047,2048,2049,4095,8191,16384})do
          Equivalent(A.serializer:Serialize('STATE',{text=string.rep('x',n)..' ^~ '..string.char(0,30,127)}))
         end
         Equivalent('^1^SSTATE^T^Stext^S'..string.rep('x ',20000)..'^t^^')''')

    def test_all_raw_byte_and_escape_suffixes_match_original_decoder(self):
        self.l.execute('''for i=0,255 do
          Equivalent('^1^SSTATE^S'..string.char(i)..'^^')
          Equivalent('^1^SSTATE^S~'..string.char(i)..'^^')
         end''')

    def test_tilde_runs_at_chunk_edges_keep_original_pairing_and_errors(self):
        self.l.execute('''for n=2045,2050 do for _,tail in ipairs({'~','~~A','~~~A','~~~~A','~|~}~z','~A~B'})do
          Equivalent('^1^SSTATE^S'..string.rep('x',n)..tail..'^^')
         end end''')

    def test_numbers_float_nil_boolean_and_table_keys_match_original(self):
        self.l.execute('''for _,body in ipairs({'^Z','^B','^b','^N0','^N-123','^N1e200','^F4503599627370496^f-52',
          '^T^B^Syes^b^Sno^N2^N4^t','^T^Sx^N1^Sx^N2^t','^T^T^Skey^B^t^Svalue^t'})do Equivalent('^1^SSTATE'..body..'^^')end
          Equivalent(A.serializer:Serialize('STATE',{nan=0/0,positive=1/0,negative=-1/0,tiny=2^-1000}))''')

    def test_malformed_grammar_never_publishes_a_partial_result(self):
        self.l.execute('''for _,body in ipairs({'^Qbad^^','^Nbad^^','^F3^N2^^','^Fbad^f1^^','^T^Z^B^t^^',
          '^T^Skey^Z^t^^','^T^Skey^^','^T^Skey^B','^S~!^^','^S~z','^S~|','^S~','^T^Nnan^B^t^^'})do Equivalent('^1^SSTATE'..body)end
          assert(#A.book.events==0 and #A.book.loot==0)''')

    def test_extra_top_values_and_hidden_depth_use_exact_legacy_fallback(self):
        self.l.execute('''local s='^1^SSTATE^B^N99^^';local state=Work(s);assert(state=='fallback')
          local s='^1^SSTATE'..string.rep('^T^Sx',33)..'^B'..string.rep('^t',33)..'^^'
          s=s:gsub('%^T','^ T'):gsub('%^t','^ t');assert(A.CommPreflight(s));assert(Work(s)=='fallback')''')

    def test_small_and_custom_callbacks_keep_immediate_original_route(self):
        self.l.execute('''local n=0;A.RegisterBoundedComm(function(_,p,ch,s,checked,...)
          assert(select('#',...)==0 and checked and ch=='WHISPER'and s=='Writer');n=n+1 end)
          Fragments(A.serializer:Serialize('FIND',true));assert(n==1)
          Fragments(Payload(string.rep('x',20000)));assert(n==1);Tick();assert(n==2)
          assert(A.CommDecodeDiagnostics.started==0)''')

    def test_missing_capability_keeps_original_large_receiver(self):
        v=client('Reader',original_path());v.execute(SETUP)
        v.execute("Fragments(Payload(string.rep('x',20000)));Tick();assert(#A.book.loot==1 and A.CommDecodeDiagnostics.started==0)")

    def test_serializer_hook_after_registration_is_observed_by_legacy_fallback(self):
        self.l.execute('''local old=A.serializer.Deserialize;local calls=0
          A.serializer.Deserialize=function(...)calls=calls+1;return old(...)end
          Fragments(Payload(string.rep('x',20000)));Tick()
          assert(calls==1 and #A.book.loot==1 and A.CommDecodeDiagnostics.started==0)''')

    def test_reset_cancels_worker_and_releases_without_partial_history(self):
        self.l.execute('''local p=Payload(string.rep(' ',180000));Fragments(p);Tick();assert(A.CommDecodeDiagnostics.active==1)
          Event('PLAYER_ENTERING_WORLD');Tick(10)
          assert(#A.book.loot==0 and A.CommDecodeDiagnostics.active==0 and A.CommDecodeDiagnostics.cancelled==1)
          Fragments(p);Drain();assert(#A.book.loot==1)''')

    def test_book_change_while_yielded_cannot_publish_into_new_book(self):
        self.l.execute('''Fragments(Payload(string.rep(' ',180000)));Tick();assert(A.CommDecodeDiagnostics.active==1)
          A.book=A.Copy(A.book);Drain()
          assert(#A.book.loot==0 and A.CommDecodeDiagnostics.active==0 and A.CommDecodeDiagnostics.cancelled==1)''')

    def test_final_authority_is_rechecked_after_all_resumes(self):
        self.l.execute('''local p=Payload(string.rep(' ',180000));Fragments(p);Tick()
          local native=GetLootMethod;GetLootMethod=function()return 'master',nil,2 end;Drain();assert(#A.book.loot==0)
          GetLootMethod=native;Fragments(p);Drain();assert(#A.book.loot==1)''')

    def test_active_worker_remains_inside_total_queue_byte_limit(self):
        self.l.execute('''local p=Payload(string.rep(' ',200000));assert(#p>390000 and #p<410000)
          Fragments(p);Tick();assert(A.CommDecodeDiagnostics.active==1)
          for i=1,4 do Fragments(p)end
          local rejected=A.CommDiagnostics.rejected;Fragments(p)
          assert(A.CommDiagnostics.rejected==rejected+1 and A.CommDiagnostics.lastRejected=='queue')
          assert(A.CommDiagnostics.peakQueued==#p*5 and A.CommDiagnostics.peakQueued<=A.CommLimits.queued)
          Event('PLAYER_ENTERING_WORLD');assert(A.CommDecodeDiagnostics.active==0)''')

    def test_active_worker_remains_inside_32_job_admission_limit(self):
        self.l.execute('''local p=Payload(string.rep(' ',10000));Fragments(p);Tick();assert(A.CommDecodeDiagnostics.active==1)
          for i=1,31 do Fragments(p)end
          local rejected=A.CommDiagnostics.rejected;Fragments(p)
          assert(A.CommDiagnostics.rejected==rejected+1 and A.CommDiagnostics.lastRejected=='queue')
          local n=0;A.RegisterBoundedComm(function()n=n+1 end);Drain()
          assert(n==32 and A.CommDecodeDiagnostics.active==0 and #A.book.loot==0)''')

    def test_callback_replacement_uses_latest_original_five_argument_contract(self):
        self.l.execute('''local p=Payload(string.rep(' ',180000));Fragments(p);Tick()
          local n=0;A.RegisterBoundedComm(function(prefix,text,ch,s,checked,...)
           assert(prefix=='MORTGDKP2'and text==p and checked and select('#',...)==0);n=n+1 end)
          Drain();assert(n==1 and #A.book.loot==0 and A.CommDecodeDiagnostics.active==0)''')

    def test_serializer_change_after_yield_uses_current_hook_once(self):
        self.l.execute('''local p=Payload(string.rep(' ',180000));Fragments(p);Tick();local old=A.serializer.Deserialize;local calls=0
          A.serializer.Deserialize=function(...)calls=calls+1;return old(...)end
          Drain();assert(calls==1 and #A.book.loot==1 and A.CommDiagnostics.parsed==1 and A.CommDecodeDiagnostics.active==0)''')

    def test_reset_inside_resume_does_not_touch_replacement_queue(self):
        self.l.execute('''local p=Payload(string.rep(' ',180000));local n=0
          debugprofilestop=function()
           n=n+1;if n==2 then Event('PLAYER_ENTERING_WORLD');Fragments(A.serializer:Serialize('FIND',true))end
           return 0
          end
          Fragments(p);Tick();debugprofilestop=nil;Drain()
          assert(#A.book.loot==0 and A.CommDecodeDiagnostics.active==0 and A.CommDecodeDiagnostics.cancelled==1)
          assert(A.CommDiagnostics.parsed==1)''')

    def test_source_disappearance_cancels_before_final_publication_and_recovers(self):
        self.l.execute('''local p=Payload(string.rep(' ',180000));Fragments(p);Tick()
          local roster=A.GetRoster;local guild=GetNumGuildMembers
          A.GetRoster=function()return {}end;GetNumGuildMembers=function()return 0 end;Now=Now+2;Drain()
          assert(#A.book.loot==0 and A.CommDecodeDiagnostics.active==0 and A.CommDiagnostics.lastRejected=='source_changed')
          A.GetRoster=roster;GetNumGuildMembers=guild;Event('GUILD_ROSTER_UPDATE');Now=Now+2
          Fragments(p);Drain();assert(#A.book.loot==1)''')

    def test_cap_violations_do_not_enter_the_iterator_parser(self):
        self.l.execute('''local calls=0;local iter=A.serializer.DeserializeIterator
          A.serializer.DeserializeIterator=function(...)calls=calls+1;return iter(...)end
          for _,text in ipairs({'^1^SSTATE'..string.rep('^B',24000)..'^^','^1^SSTATE'..string.rep('^T',33)..string.rep('^t',33)..'^^'})do
           local state=Work(text);assert(state=='reject'and calls==0)
          end
          assert(A.CommDecodeDiagnostics.active==0)''')

    def test_cancelled_thread_and_partial_graph_are_collectable(self):
        self.l.execute('''local w=assert(A.NewCommDecodeFactory(A.serializer,{})(Payload(string.rep(' ',180000))))
          local weak=setmetatable({w,w.thread},{__mode='v'});assert(A.ResumeCommDecode(w)=='yield')
          A.CancelCommDecode(w);w=nil;collectgarbage('collect');collectgarbage('collect')
          assert(next(weak)==nil and A.CommDecodeDiagnostics.active==0)''')

    def test_deterministic_serializer_and_raw_grammar_corpus(self):
        self.l.execute('''local seed=28001
          for i=1,1000 do
           local bytes={};for j=1,i%73 do seed=(seed*1664525+1013904223)%4294967296;bytes[j]=string.char(seed%128)end
           Equivalent(A.serializer:Serialize('STATE',{s=table.concat(bytes),n=i/13,child={i%2==0,i}}))
          end
          for i=1,2000 do
           local parts={'^1^SSTATE'};for j=1,i%71 do seed=(seed*1664525+1013904223)%4294967296;parts[#parts+1]=string.char(seed%256)end
           parts[#parts+1]='^^';Equivalent(table.concat(parts))
          end''')

if __name__=='__main__':unittest.main(verbosity=2)
