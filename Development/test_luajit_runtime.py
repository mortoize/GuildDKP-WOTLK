"""Changed kernel against frozen previous behavior, real Lua5.1/LuaJIT.
Host API fixtures are not a native WoW/FPS acceptance claim.
"""
from pathlib import Path
import importlib,os,unittest,zipfile,json
ROOT=Path(__file__).resolve().parents[1]
RUNTIME='Source/ElvUI_GuildDKP/ConfigCodec.lua'
REFERENCE='Development/luajit_reference/ConfigCodec.lua'
def raw(old=False):
 if old:return (ROOT/REFERENCE).read_text(encoding='utf-8-sig')
 archive=os.environ.get('LUAJIT_KERNEL_ARCHIVE')
 if archive:
  mapping=json.loads((ROOT/'release-manifest.json').read_text(encoding='utf-8-sig'))['files']
  key=next(k for k,v in mapping.items()if v==RUNTIME)
  with zipfile.ZipFile(archive)as z:return z.read(key).decode('utf-8-sig')
 source=os.environ.get('REALMTOOLS_TEST_SOURCE')
 if source:return (Path(source)/RUNTIME.split('Source/Mortoizes_RealmTools/',1)[1]).read_text(encoding='utf-8-sig')
 return (ROOT/RUNTIME).read_text(encoding='utf-8-sig')
def vm(engine,mode='native'):
 v=importlib.import_module('lupa.'+engine).LuaRuntime(unpack_returned_tuples=True)
 if mode=='missing':v.execute('jit=nil;require=nil')
 if mode=='denied':v.execute('require=function()error("module denied")end')
 v.execute(r"""
 function Up(fn,key)for i=1,100 do local n,x=debug.getupvalue(fn,i);if not n then break end;if n==key then return x end end;error('Missing boundary '..key)end
 function Sorted(t)local k={};for x in pairs(t)do k[#k+1]=x end
  table.sort(k,function(a,b)if type(a)==type(b)and(type(a)=='number'or type(a)=='string')then return a<b end;return type(a)..tostring(a)<type(b)..tostring(b)end);return k end
 function Canon(t)if type(t)~='table'then return type(t)..':'..tostring(t)end
  local out={};for _,k in ipairs(Sorted(t))do out[#out+1]=Canon(k)..'='..Canon(t[k])end;return '{'..table.concat(out,';')..'}'end
 """)
 return v

BOOT='A={}'
ARG='A'
AFTER="Pack64=Up(A.ConfigPack,'encode64');Unpack64=Up(A.ConfigUnpack,'decode64')"
PROGRAM="\n local book={}\n for _,text in ipairs({'','a','ab','abc','árvíz\\0x',string.rep('x',131072)})do\n  local encoded=Pack64(text);assert(Unpack64(encoded)==text);book[#book+1]=encoded\n end\n assert(not Unpack64('AB=='));assert(not Unpack64('AAA=AAAA'))\n local x={enabled=false,zero=0,text=''};local y=A.ConfigDecodeTree(A.ConfigEncodeTree(x));assert(y.enabled==false and y.zero==0 and y.text=='')\n return table.concat(book,'\\n')\n"
def game(engine,old=False,mode='native'):
 v=vm(engine,mode);v.execute(BOOT);s=raw(old)
 if RUNTIME.endswith('DataStore_Inventory.lua'):
  a=s.index('local itemIDs,')if 'local itemIDs,'in s else s.index('local function _GetInventoryItemCount(')
  s=s[a:s.index('local function _GetAverageItemLevel(',a)]+'\nCountItems=_GetInventoryItemCount'
 if ARG:v.eval('function(s,n)assert(loadstring(s))("kernel-test",n)end')(s,v.globals()[ARG])
 else:v.execute(s)
 if AFTER:v.execute(AFTER)
 return v
class KernelTests(unittest.TestCase):
 def test_original_results_native_and_missing_modules_on_both_engines(self):
  for engine in ('lua51','luajit21'):
   for mode in ('native','missing','denied'):
    with self.subTest(engine=engine,mode=mode):
     old,new=game(engine,True,mode),game(engine,False,mode)
     self.assertEqual(old.execute(PROGRAM),new.execute(PROGRAM))

if __name__=="__main__":unittest.main(verbosity=2)
