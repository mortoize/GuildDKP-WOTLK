"""Default API parity and real coroutine entry over actual reviewed Ace bytes."""
import tempfile,unittest
from serializer_iterator_fixture import peer_file,original_path,client
import profile_fixture
from lupa.lua51 import LuaRuntime

class SerializerIteratorTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.temp=tempfile.TemporaryDirectory(prefix='gdkp-serializer-api-')
        cls.peer,cls.mode=peer_file(cls.temp.name)
    @classmethod
    def tearDownClass(cls):cls.temp.cleanup()
    def setUp(self):
        self.v=LuaRuntime(unpack_returned_tuples=True);self.v.execute('strmatch=string.match')
        self.v.execute((profile_fixture.h.ACE/'LibStub/LibStub.lua').read_text('utf-8-sig'))
        self.v.execute(original_path().read_text('utf-8-sig'))
        self.v.execute("Ser=LibStub('AceSerializer-3.0');OldDecode=Ser.Deserialize;OldSerialize=Ser.Serialize;Embedded={};Ser:Embed(Embedded);OldEmbedded=Embedded.Deserialize")
        self.v.execute(self.peer.read_text('utf-8-sig'))
        self.v.execute(r'''
function Pack(...)return {n=select('#',...),...}end
function Canon(x)
 if type(x)=='number'and x~=x then return 'number:nan'end
 if type(x)=='table'then local rows={};for k,v in pairs(x)do rows[#rows+1]=Canon(k)..'='..Canon(v)end;table.sort(rows);return '{'..table.concat(rows,';')..'}'end
 return type(x)..':'..tostring(x)
end
function ErrorText(x)return tostring(x):gsub('^.-:%d+: ','')end
function Equal(text)
 local old=Pack(OldDecode(Ser,text));local new=Pack(Ser:Deserialize(text))
 assert(old.n==new.n and old[1]==new[1],'default result/arity changed')
 if old[1]then for i=2,old.n do assert(Canon(old[i])==Canon(new[i]),'default value changed')end
 else assert(ErrorText(old[2])==ErrorText(new[2]),'default error changed')end
end
''')
    def test_default_protected_api_keeps_values_arity_and_error_semantics(self):
        self.v.execute(r'''for _,text in ipairs({'','x','^1^^','^1^Z^^','^1^SSTATE^Z^^','^1^SSTATE^Nbad^^',
         '^1^T^Z^B^t^^','^1^T^B^Z^t^^','^1^F3^Q4^^','^1^S~!^^','^1^B^^junk^T','^1^S~^^'})do Equal(text)end
         for i=0,255 do Equal('^1^S~'..string.char(i)..'^^');Equal('^1^S'..string.char(i)..'^^')end
         for i=1,1000 do Equal(OldSerialize(Ser,'STATE',{n=i/17,text=string.rep('x',i%503),b=i%2==0,child={i}}))end
         Equal(OldSerialize(Ser,nil,true,false,0/0,1/0,-1/0,2^-1000))
         for _,n in ipairs({1,32,128,512,1024,2048,4096})do Equal('^1'..string.rep('^B',n)..'^^')end''')
    def test_iterator_can_yield_in_token_and_original_escape_processing(self):
        self.v.execute(r'''local text=OldSerialize(Ser,'STATE',{s=string.rep(' ^~',5000),n=123})
         local clean=string.gsub(text,'[%c ]','');local native=string.gmatch(clean,'(^.)([^^]*)')
         local tokens,strings=0,0
         local co=coroutine.create(function()
          return Pack(Ser:DeserializeIterator(function()tokens=tokens+1;coroutine.yield();return native()end,
           function(data,escape)strings=strings+1;coroutine.yield();return string.gsub(data,'~.',escape)end))
         end)
         local result;for i=1,1000 do local ok,v=coroutine.resume(co);assert(ok,v);if coroutine.status(co)=='dead'then result=v;break end end
         assert(result and result[1]and result[2]=='STATE'and result[3].s==string.rep(' ^~',5000))
         assert(tokens>5 and strings>=3)''')
    def test_minor_upgrade_preserves_default_embed_and_explicit_optional_owner(self):
        self.v.execute('''assert(Embedded.Deserialize==Ser.Deserialize and Embedded.Deserialize~=OldEmbedded)
          assert(Ser.iteratorDeserializeVersion==1 and Ser.iteratorDeserializeOwner==Ser.Deserialize)
          assert(Embedded.DeserializeIterator==nil)
          local text=Embedded:Serialize('STATE',{x=1});local ok,k,d=Embedded:Deserialize(text)
          assert(ok and k=='STATE'and d.x==1)''')

if __name__=='__main__':unittest.main(verbosity=2)
