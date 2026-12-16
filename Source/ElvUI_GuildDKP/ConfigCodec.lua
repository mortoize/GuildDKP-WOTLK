local _,A=...
-- Printable, bounded configuration data. Never evaluates imported Lua.
A.ConfigLimits={profiles=200,raw=131072,encoded=262144,block=3072,processes=2,offers=10,timeout=60}
-- Optional built-in LuaJIT buffer; original data format and Lua 5.1 path.
local newTextBuffer
do
    if type(jit)=="table" and type(require)=="function" then
        local ok,module=pcall(require,"string.buffer")
        if ok and type(module)=="table" and type(module.new)=="function" then newTextBuffer=module.new end
    end
end
local alphabet='ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/'
local decode={};for i=1,#alphabet do decode[alphabet:sub(i,i)]=i-1 end
-- Some native AceSerializer revisions use locale-sensitive %c matching but
-- only escape ASCII controls. Keep UTF-8 bytes out of that code path without
-- patching the shared library or the existing raid communication.
local function ascii(text)
 return(text:gsub('[\1-\31\127-\255%%]',function(c)return string.format('%%%02X',c:byte())end))
end
local function utf8(text)
 local out,at={},1
 while true do
  local first=text:find('%',at,true);if not first then out[#out+1]=text:sub(at);break end
  local hex=text:sub(first+1,first+2);if not hex:match('^[0-9A-Fa-f][0-9A-Fa-f]$')then return nil,'INVALID_CONFIG'end
  out[#out+1]=text:sub(at,first-1);out[#out+1]=string.char(tonumber(hex,16));at=first+3
 end;return table.concat(out)
end
local function textTree(value,decodeText)
 if type(value)=='string'then return(decodeText and utf8 or ascii)(value)end
 if type(value)~='table'then return value end
 local out={};for k,v in pairs(value)do
  local key,e=textTree(k,decodeText);if e then return nil,e end
  local item,err=textTree(v,decodeText);if err then return nil,err end
  if out[key]~=nil then return nil,'INVALID_CONFIG'end;out[key]=item
 end;return out
end
function A.ConfigEncodeTree(value)return textTree(value,false)end
function A.ConfigDecodeTree(value)return textTree(value,true)end
function A.ConfigChecksum(text)
 local a,b=1,0;for i=1,#text do a=(a+text:byte(i))%65521;b=(b+a)%65521 end
 return string.format('%08x',b*65536+a)
end
-- Only our own buffer storage; no native DLL, file, callback or foreign address.
local newByteBuffer,byteAlphabet,byteDecode
do
 if newTextBuffer and type(require)=='function'then
  local ok,ffi=pcall(require,'ffi')
  if ok and type(ffi)=='table'and type(ffi.istype)=='function'then
   local buffer
   local ready=pcall(function()
    buffer=newTextBuffer();local p,n=buffer:reserve(4)
    assert(ffi.istype('uint8_t *',p)and p~=nil and type(n)=='number'and n>=4)
    p[0]=65;p[1]=0;p[2]=255;p[3]=90;buffer:commit(4)
    assert(buffer:get()=='A\0\255Z');buffer:free()
   end)
   if not ready and buffer then pcall(function()buffer:free()end)end
   if ready then
    newByteBuffer=newTextBuffer;byteAlphabet={};byteDecode={}
    for i=1,64 do local n=alphabet:byte(i);byteAlphabet[i]=n;byteDecode[n]=i-1 end
   end
  end
 end
end
local function encodeBytes(text)
 local size=math.floor((#text+2)/3)*4;if size==0 then return ''end
 local buffer=newByteBuffer();local p,capacity=buffer:reserve(size)
 assert(p~=nil and type(capacity)=='number'and capacity>=size,'Invalid own config buffer capacity')
 local at=0
 for i=1,#text,3 do
  local a,b,c=text:byte(i,i+2);local n=a*65536+(b or 0)*256+(c or 0)
  p[at]=byteAlphabet[math.floor(n/262144)%64+1];p[at+1]=byteAlphabet[math.floor(n/4096)%64+1]
  p[at+2]=b and byteAlphabet[math.floor(n/64)%64+1]or 61;p[at+3]=c and byteAlphabet[n%64+1]or 61;at=at+4
 end
 buffer:commit(size);local result=buffer:get();buffer:free();return result
end
local function decodeBytes(text)
 if #text%4~=0 then return end
 local size=#text/4*3;if size==0 then return ''end
 local buffer=newByteBuffer();local p,capacity=buffer:reserve(size)
 assert(p~=nil and type(capacity)=='number'and capacity>=size,'Invalid own config buffer capacity')
 local at=0
 for i=1,#text,4 do
  local x,y,z,w=text:byte(i,i+3);local a,b,c,d=byteDecode[x],byteDecode[y],byteDecode[z],byteDecode[w]
  if not a or not b or z~=61 and not c or w~=61 and not d or z==61 and w~=61 or (z==61 or w==61)and i+3~=#text
   or z==61 and b%16~=0 or w==61 and c and c%4~=0 then buffer:free();return end
  local n=a*262144+b*4096+(c or 0)*64+(d or 0)
  p[at]=math.floor(n/65536)%256;at=at+1
  if c then p[at]=math.floor(n/256)%256;at=at+1 end
  if d then p[at]=n%256;at=at+1 end
 end
 buffer:commit(at);local result=buffer:get();buffer:free();return result
end

local function encode64(text)
 if newByteBuffer and #text<=131072 then return encodeBytes(text)end
 local out={};local buffer=newTextBuffer and newTextBuffer();for i=1,#text,3 do
  local a,b,c=text:byte(i,i+2);local n=a*65536+(b or 0)*256+(c or 0)
  local chunk=alphabet:sub(math.floor(n/262144)%64+1,math.floor(n/262144)%64+1)..alphabet:sub(math.floor(n/4096)%64+1,math.floor(n/4096)%64+1)..(b and alphabet:sub(math.floor(n/64)%64+1,math.floor(n/64)%64+1)or '=')..(c and alphabet:sub(n%64+1,n%64+1)or '=')
  if buffer then buffer:put(chunk)else out[#out+1]=chunk end
 end;return buffer and buffer:get()or table.concat(out)
end
local function decode64(text)
 if newByteBuffer and #text<=262144 then return decodeBytes(text)end
 if #text%4~=0 then return end
 local out={};for i=1,#text,4 do
  local x,y,z,w=text:sub(i,i),text:sub(i+1,i+1),text:sub(i+2,i+2),text:sub(i+3,i+3)
  local a,b,c,d=decode[x],decode[y],decode[z],decode[w]
  if not a or not b or z~='='and not c or w~='='and not d or z=='='and w~='='or (z=='='or w=='=')and i+3~=#text then return end
  if z=='='and b%16~=0 or w=='='and c and c%4~=0 then return end
  local n=a*262144+b*4096+(c or 0)*64+(d or 0)
  out[#out+1]=string.char(math.floor(n/65536)%256)..(c and string.char(math.floor(n/256)%256)or '')..(d and string.char(n%256)or '')
 end;return table.concat(out)
end
function A.ConfigSafeTree(value,depth,state)
 depth=depth or 0;state=state or {nodes=0,seen={}};state.nodes=state.nodes+1
 if depth>16 or state.nodes>50000 then return false end
 local t=type(value)
 if t=='boolean'or t=='nil'then return true end
 if t=='number'then return value==value and value~=math.huge and value~=-math.huge end
 if t=='string'then return #value<=(state.stringMax or 4096)and not value:find('%z')end
 if t~='table'or state.seen[value]then return false end
 state.seen[value]=true
 for k,v in pairs(value)do if type(k)~='string'and type(k)~='number'or not A.ConfigSafeTree(k,depth+1,state)or not A.ConfigSafeTree(v,depth+1,state)then return false end end
 state.seen[value]=nil;return true
end
function A.ConfigPack(value)
 if not A.serializer or not A.ConfigSafeTree(value)then return nil,'INVALID_CONFIG'end
 local ok,text=pcall(A.serializer.Serialize,A.serializer,A.ConfigEncodeTree(value))
 if not ok or #text>A.ConfigLimits.raw then return nil,'CONFIG_SIZE'end
 return 'MGDKP-CONFIG:1:'..A.ConfigChecksum(text)..':'..encode64(text)
end
function A.ConfigUnpack(code)
 if type(code)~='string'or #code>A.ConfigLimits.encoded then return nil,'CONFIG_SIZE'end
 code=code:gsub('%s','');local hash,body=code:match('^MGDKP%-CONFIG:1:(%x%x%x%x%x%x%x%x):(.+)$')
 if not hash then return nil,'CONFIG_SCHEMA'end
 local text=decode64(body)
 if not text or #text>A.ConfigLimits.raw then return nil,'INVALID_CONFIG'end
 if hash:lower()~=A.ConfigChecksum(text)then return nil,'CONFIG_CHECKSUM'end
 -- Check table nesting before AceSerializer's recursive parser runs. Literal
 -- carets in strings are escaped by AceSerializer, so only tokens count.
 local depth,tokens=0,0
 for token in text:gmatch('%^(.)')do
  tokens=tokens+1;if token=='T'then depth=depth+1 elseif token=='t'then depth=depth-1 end
  if depth<0 or depth>16 or tokens>50000 then return nil,'INVALID_CONFIG'end
 end
 if depth~=0 or not A.serializer then return nil,'INVALID_CONFIG'end
 local ok,valid,value,extra=pcall(A.serializer.Deserialize,A.serializer,text)
 if not ok or not valid or extra~=nil or not A.ConfigSafeTree(value,0,{nodes=0,seen={},stringMax=12288})then return nil,'INVALID_CONFIG'end
 local decoded,e=A.ConfigDecodeTree(value)
 if e or type(decoded)~='table'or not A.ConfigSafeTree(decoded)then return nil,'INVALID_CONFIG'end
 return decoded
end
