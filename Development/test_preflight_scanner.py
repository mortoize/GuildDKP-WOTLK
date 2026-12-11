"""Exact frozen own receiver oracle, binary corpus and actual native ingress."""
import hashlib,re,unittest
from pathlib import Path
from profile_fixture import client
BEFORE=Path(__file__).parent/'tests/preflight_before.lua'
BEFORE_SHA='f69ce4da65bd0471801f9a1f8b89e8105180f446963cc91b62c5455d04843217'

class PreflightScannerTests(unittest.TestCase):
    def setUp(self):
        self.assertEqual(hashlib.sha256(BEFORE.read_bytes()).hexdigest(),BEFORE_SHA)
        self.l=client('Reader')
        self.l.eval('function(source)local old={};assert(loadstring(source))("ElvUI_GuildDKP",old);Original=old.CommPreflight end')(BEFORE.read_text('utf-8-sig'))
        self.l.execute('''function Equal(text)
          local a,b=A.CommPreflight(text);local x,y=Original(text)
          assert(a==x and b==y,'preflight result differs')
          assert(select('#',A.CommPreflight(text))==select('#',Original(text)),'return arity differs')
        end
        function Rejected(text,reason)local a,b=A.CommPreflight(text);assert(a==false and b==reason);Equal(text)end
        function Accepted(text)local a,b=A.CommPreflight(text);assert(a==true and b==nil);Equal(text)end
        Prefix='^1^SFIND'
        ''')

    def test_nonstring_inputs_and_failure_return_arity_match_original(self):
        self.l.execute("for _,v in ipairs({false,true,0,1,{},function()end})do Rejected(v,'size')end;Rejected(nil,'size')")

    def test_all_original_whitelisted_kinds_including_longest_remain_accepted(self):
        source=BEFORE.read_text('utf-8-sig');fragment=source[source.index('for name in'):source.index('local stats')]
        names=' '.join(re.findall(r'"([^"\n]*)"',fragment)[:-1]).split()
        self.assertIn('SESSION_SNAPSHOT_REQUEST',names)
        for kind in names:
            with self.subTest(kind=kind):
                self.l.globals().Kind=kind;self.l.execute("Accepted('^1^S'..Kind..'^B^^')")

    def test_unknown_empty_lowercase_and_truncated_kind_are_rejected(self):
        self.l.execute("for _,s in ipairs({'','^','^1','^1^S','^1^SFIND','^1^Sfind^B^^','^1^SUNLISTED^B^^','x^1^SFIND^B^^'})do Rejected(s,'kind')end")

    def test_exact_byte_limit_and_immediately_larger_payload(self):
        self.l.execute("local text=Prefix..'^S'..string.rep('x',A.CommLimits.bytes-#Prefix-4)..'^^';assert(#text==524288);Accepted(text);Rejected(text..'x','size')")

    def test_exact_token_limit_and_immediately_larger_payload(self):
        self.l.execute("for _,pad in ipairs({'',string.rep('p',1024)})do local text=Prefix..'^S'..pad..string.rep('^B',A.CommLimits.tokens-4)..'^^';Accepted(text);Accepted(text..'^');Rejected(text..'^B','structure')end")

    def test_depth_limit_and_negative_or_unclosed_depth(self):
        self.l.execute("Accepted(Prefix..string.rep('^T',32)..string.rep('^t',32)..'^^');Rejected(Prefix..string.rep('^T',33)..string.rep('^t',33)..'^^','structure');Rejected(Prefix..'^t^T^^','structure');Rejected(Prefix..'^T^^','structure')")

    def test_adjacent_carets_consume_nonoverlapping_pairs_and_ignore_lone_tail(self):
        self.l.execute("for _,tail in ipairs({'^^','^^T','^^t','^^^T^t','^^^^','^B^^^','^T^t^^^'})do Accepted(Prefix..tail)end;Rejected(Prefix..'^^^^T^t','structure')")

    def test_all_256_next_bytes_and_lone_tail_match_exact_original(self):
        self.l.execute("for i=0,255 do Equal(Prefix..'^'..string.char(i)..'^T^t^^');Equal(Prefix..'^'..string.char(i)..'^')end")

    def test_serialized_strings_preserve_supported_control_and_escape_bytes(self):
        self.l.execute("local bytes={};for i=0,127 do bytes[#bytes+1]=string.char(i)end;Accepted(A.serializer:Serialize('STATE',{text=table.concat(bytes),nested={true,false,123.5}}))")

    def test_deterministic_raw_byte_corpus_matches_original(self):
        self.l.execute('''local seed=73027;local count=0
          local function next(n)seed=(seed*1664525+1013904223)%4294967296;return seed%n end
          for case=1,10000 do
           local parts={Prefix};local n=next(120)
           for i=1,n do local mode=next(5)
            parts[#parts+1]=mode==0 and '^' or mode==1 and 'T' or mode==2 and 't' or string.char(next(256))
           end
           local text=table.concat(parts);local a,b=A.CommPreflight(text);local x,y=Original(text)
           assert(a==x and b==y,'raw corpus case '..case);count=count+1
          end;assert(count==10000)''')

    def test_deterministic_actual_serializer_corpus_remains_valid(self):
        self.l.execute('''local seed=27973
          for case=1,500 do local bytes={}
           for i=1,case%137 do seed=(seed*1664525+1013904223)%4294967296;bytes[i]=string.char(seed%128)end
           Accepted(A.serializer:Serialize('STATE',{text=table.concat(bytes),number=case/7,flag=case%2==0,nested={case}}))
          end''')

    def test_long_sparse_payload_avoids_raw_token_pattern_scan(self):
        self.l.execute('''local text=A.serializer:Serialize('STATE',{text=string.rep('x',480000)})
          local old=string.gmatch;string.gmatch=function(s,p)
           if s==text and p=='%^(.)'then error('full raw token pattern scan')end;return old(s,p)
          end
          local ok,value=pcall(A.CommPreflight,text);string.gmatch=old;assert(ok and value)''')

    def test_long_unknown_kind_does_not_run_pattern_on_entire_payload(self):
        self.l.execute('''local text='^1^S'..string.rep('A',480000)..'^B^^';local old=string.match
          string.match=function(s,p)if p=='^%^1%^S([A-Z_]+)%^'then assert(#s<=64,'unbounded kind pattern')end;return old(s,p)end
          local ok,value,reason=pcall(A.CommPreflight,text);string.match=old
          assert(ok and value==false and reason=='kind')''')

    def test_dense_payload_preserves_old_iterator_at_probe_boundary(self):
        self.l.execute('''for _,total in ipairs({63,64,65,24000,24001})do
          local text=Prefix..string.rep('^B',total-3)..'^^'..string.rep('x',5000)
          local calls=0;local old=string.gmatch
          string.gmatch=function(s,p)if s==text and p=='%^(.)'then calls=calls+1 end;return old(s,p)end
          local ok,value,reason=pcall(A.CommPreflight,text);string.gmatch=old
          assert(ok and calls==(total>=64 and 1 or 0))
          assert(value==(total<=24000));if total>24000 then assert(reason=='structure')end;Equal(text)
         end''')

    def test_preflight_stays_a_guard_and_runtime_still_rejects_bad_grammar(self):
        self.l.execute('''local text=Prefix..'^Qinvalid^^';Accepted(text)
          local original=A.serializer.Deserialize;local calls=0
          A.serializer.Deserialize=function(...)calls=calls+1;return original(...)end
          A.BoundedReceive('MORTGDKP2',text,'WHISPER','Writer')
          assert(calls==1 and #A.book.events==0 and #A.book.loot==0)
          A.BoundedReceive('MORTGDKP2','^1^SUNKNOWN^B^^','WHISPER','Writer')
          assert(calls==1 and A.CommDiagnostics.lastRejected=='kind')''')

    def test_large_over_token_cap_rejects_before_deserialize_after_real_fragments(self):
        self.l.execute(r'''local text=Prefix..string.rep('^B',A.CommLimits.tokens-2)..'^^'
          local calls=0;A.serializer.Deserialize=function()calls=calls+1;error('must not deserialize')end
          local size=243;A.BoundedReceive('MORTGDKP2\1',text:sub(1,size),'WHISPER','Writer');local pos=size+1
          while pos+size<=#text do Now=Now+.03;A.BoundedReceive('MORTGDKP2\2',text:sub(pos,pos+size-1),'WHISPER','Writer');pos=pos+size end
          Now=Now+.03;A.BoundedReceive('MORTGDKP2\3',text:sub(pos),'WHISPER','Writer')
          local f=A.commGuardFrame;assert(f.scripts.OnUpdate);f.scripts.OnUpdate(f,.016)
          assert(calls==0 and A.CommDiagnostics.lastRejected=='structure' and #A.book.events==0)''')

if __name__=='__main__':unittest.main(verbosity=2)
