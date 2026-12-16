"""Bounded private byte buffers, independent Base64 oracle and actual envelopes."""
from pathlib import Path
import base64,importlib,os,random,unittest,zipfile
ROOT=Path(__file__).resolve().parents[1]
ENGINES=('lua51','luajit21')
def source(old=False):
 if old:return (ROOT/'Development/luajit_reference/ConfigCodec_v0164.lua').read_bytes()
 archive=os.environ.get('LUAJIT_KERNEL_ARCHIVE')
 if archive:
  with zipfile.ZipFile(archive)as z:return z.read('ElvUI_GuildDKP/ConfigCodec.lua')
 return (ROOT/'Source/ElvUI_GuildDKP/ConfigCodec.lua').read_bytes()
def vm(engine,old=False,mode='native'):
 v=importlib.import_module('lupa.'+engine).LuaRuntime(encoding=None,unpack_returned_tuples=True)
 v.execute(b'''strmatch=string.match;A={};function Up(fn,key)for i=1,100 do local n,x=debug.getupvalue(fn,i);if not n then break end;if n==key then return x end end end
 function LoadCodec(s,a)return assert(loadstring(s))('ElvUI_GuildDKP',a)end''')
 if mode=='missing':v.execute(b'jit=nil;require=nil')
 elif mode=='denied':v.execute(b'require=function()error("denied")end')
 elif mode=='ffi_denied':v.execute(b"local real=require;require=function(n)if n=='ffi'then error('denied')end;return real(n)end")
 elif mode in ('no_reserve','reserve_failure','wrong_roundtrip','guarded')and engine=='luajit21':
  v.globals().Mode=mode.encode();v.execute(b'''local real=require;local native=require('string.buffer');local ffi=require('ffi')
   ReserveCalls=0;GuardChecks=0;FreeCalls=0;MaxReserve=0
   require=function(name)if name~='string.buffer'then return real(name)end
    return {new=function()local b=native.new();local api={}
     function api:put(s)b:put(s);return self end
     function api:get()local s=b:get();return Mode=='wrong_roundtrip'and 'wrong'or s end
     function api:free()FreeCalls=FreeCalls+1;b:free()end
     if Mode~='no_reserve'then function api:reserve(size)
       if Mode=='reserve_failure'then error('synthetic unavailable reserve')end
       ReserveCalls=ReserveCalls+1;MaxReserve=math.max(MaxReserve,size)
       local p,n=b:reserve(size+16);ffi.fill(p,size+16,207)
       self.start,self.size=p,size;return p+8,size
     end end
     function api:commit(used)
       collectgarbage('collect');assert(used>=0 and used<=self.size)
       for i=0,7 do assert(self.start[i]==207 and self.start[8+self.size+i]==207)end
       GuardChecks=GuardChecks+1;b:commit(used+8);b:skip(8);self.start=nil;return self
     end
     return api end}
   end''')
 v.globals().LoadCodec(source(old),v.globals().A)
 v.execute(b'E=Up(A.ConfigPack,"encode64");D=Up(A.ConfigUnpack,"decode64")')
 return v
def canonical_decode(text):
 try:raw=base64.b64decode(text,validate=True)
 except (ValueError,TypeError):return None
 return raw if base64.b64encode(raw)==text else None
class ByteBufferTests(unittest.TestCase):
 def test_all_byte_values_and_boundaries_match_accepted_and_independent_oracle(self):
  for engine in ENGINES:
   old,new=vm(engine,True),vm(engine)
   for n in list(range(67))+[255,256,257,1023,1024,1025,131071,131072,131073]:
    raw=bytes((i*37+19)%256 for i in range(n));expected=base64.b64encode(raw)
    with self.subTest(engine=engine,n=n):
     self.assertEqual(expected,old.globals().E(raw));self.assertEqual(expected,new.globals().E(raw))
     self.assertEqual(raw,old.globals().D(expected));self.assertEqual(raw,new.globals().D(expected))

 def test_malformed_padding_tail_bits_and_binary_input_remain_rejected(self):
  cases={b'',b'=',b'AA=',b'A===',b'AB==',b'AAB=',b'AAAA====',b'AA==AAAA',b'AAA=AAAA',b'\0AAA',b'AAAA\n'}
  for c in range(256):
   for i in range(4):cases.add(b'AAAA'[:i]+bytes([c])+b'AAAA'[i+1:])
  rng=random.Random(137)
  for _ in range(1500):cases.add(bytes(rng.choice(b'ABCDxyz012+/= \0\n')for _ in range(rng.randrange(25))))
  for engine in ENGINES:
   old,new=vm(engine,True),vm(engine)
   for text in cases:
    expected=canonical_decode(text)
    self.assertEqual(expected,old.globals().D(text),(engine,text));self.assertEqual(expected,new.globals().D(text),(engine,text))

 def test_optional_modules_or_partial_reserve_use_original_path(self):
  for engine in ENGINES:
   modes=('missing','denied')if engine=='lua51'else('missing','denied','ffi_denied','no_reserve','reserve_failure')
   for mode in modes:
    with self.subTest(engine=engine,mode=mode):
     old,new=vm(engine,True,mode),vm(engine,mode=mode);raw=b'\0\xffUTF-8\xc3\xa1'
     self.assertIsNone(new.eval('Up(E,"newByteBuffer")'))
     self.assertEqual(old.globals().E(raw),new.globals().E(raw));self.assertEqual(raw,new.globals().D(new.globals().E(raw)))
  rejected=vm('luajit21',mode='wrong_roundtrip');self.assertIsNone(rejected.eval('Up(E,"newByteBuffer")'))

 def test_reserved_region_guards_live_through_GC_and_rejection_frees_storage(self):
  v=vm('luajit21',mode='guarded');self.assertTrue(v.eval('Up(E,"newByteBuffer")~=nil'))
  for n in [0,1,2,3,1024,131072]:
   raw=bytes(i%256 for i in range(n));encoded=v.globals().E(raw);self.assertEqual(base64.b64encode(raw),encoded);self.assertEqual(raw,v.globals().D(encoded))
  count=v.globals().FreeCalls;self.assertIsNone(v.globals().D(b'AA==AAAA'));self.assertEqual(count+1,v.globals().FreeCalls)
  self.assertGreater(v.globals().GuardChecks,8);self.assertLessEqual(v.globals().MaxReserve,196608)

 def test_native_dispatch_caps_preserve_larger_private_inputs(self):
  v=vm('luajit21',mode='guarded');before=v.globals().ReserveCalls
  raw=b'x'*196611;encoded=base64.b64encode(raw)
  self.assertEqual(encoded,v.globals().E(raw));self.assertEqual(raw,v.globals().D(encoded));self.assertEqual(before,v.globals().ReserveCalls)

 def test_actual_serializer_envelope_utf8_values_and_error_categories(self):
  ace=ROOT.parent/'_ElvUI_WotLK/ElvUI/Libraries/Ace3';assert ace.is_dir(),'Pinned real serializer dependency required'
  for engine in ENGINES:
   v=vm(engine);v.execute((ace/'LibStub/LibStub.lua').read_bytes());v.execute((ace/'AceSerializer-3.0/AceSerializer-3.0.lua').read_bytes())
   v.execute(b'Old={};New=A;A.serializer=LibStub("AceSerializer-3.0")');v.globals().LoadCodec(source(True),v.globals().Old)
   v.execute(b'''Old.serializer=New.serializer
    local originalLoad=loadstring;loadstring=function()error('Imported code evaluated')end
    local value={enabled=false,zero=0,text='',utf8='\xc3\xa1rv\xc3\xadz',list={1,2,3},literal='return evil()'}
    local a,b=Old.ConfigPack(value),New.ConfigPack(value);assert(a==b and a:find('MGDKP%-CONFIG:1:'))
    local decoded=assert(New.ConfigUnpack(a));assert(decoded.enabled==false and decoded.zero==0 and decoded.text==''and decoded.utf8==value.utf8)
    local spaced=(a:gsub(':',': ',1));assert(New.ConfigUnpack(spaced))
    for _,bad in ipairs({'return evil()',a:sub(1,-2)..'!',string.rep('x',New.ConfigLimits.encoded+1)})do
      local x,e=Old.ConfigUnpack(bad);local y,f=New.ConfigUnpack(bad);assert(x==nil and y==nil and e==f)
    end
    local bad={};bad.self=bad;local x,e=Old.ConfigPack(bad);local y,f=New.ConfigPack(bad);assert(x==nil and y==nil and e==f)
    assert(New.ConfigPack({nul='\0'})==nil);assert(New.ConfigPack({nan=0/0})==nil)
    loadstring=originalLoad''')

 def test_public_size_checks_still_precede_serializer_or_decode(self):
  for engine in ENGINES:
   v=vm(engine);v.execute(b'''local calls=0;A.serializer={Serialize=function()calls=calls+1;return string.rep('x',131073)end}
    local x,e=A.ConfigPack({good=true});assert(x==nil and e=='CONFIG_SIZE'and calls==1)
    A.serializer.Deserialize=function()error('Oversized import reached parser')end
    local x,e=A.ConfigUnpack(string.rep('x',262145));assert(x==nil and e=='CONFIG_SIZE')
    A.serializer.Serialize=function()error('Unsafe tree reached serializer')end
    local x,e=A.ConfigPack({bad=function()end});assert(x==nil and e=='INVALID_CONFIG')''')

 def test_ownership_parser_checksum_limits_and_classic_loops_are_unchanged(self):
  old,new=source(True).replace(b'\r\n',b'\n'),source().replace(b'\r\n',b'\n')
  self.assertEqual(old.split(b'local function encode64(text)')[0],new.split(b'-- Only our own buffer storage;')[0])
  marker=b'function A.ConfigSafeTree';self.assertEqual(old[old.index(marker):],new[new.index(marker):])
  for function,next_marker in [(b'encode64',b'local function decode64'),(b'decode64',b'function A.ConfigSafeTree')]:
   a=old.split(b'local function '+function+b'(text)\n',1)[1].split(next_marker,1)[0]
   b=new.split(b'local function '+function+b'(text)\n',1)[1].split(next_marker,1)[0].split(b'\n',1)[1]
   self.assertEqual(a,b)

if __name__=='__main__':unittest.main(verbosity=2)
