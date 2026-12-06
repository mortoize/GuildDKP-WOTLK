local _,A=...
local PREFIX='MORTGDKPCFG1'
local function count(t)local n=0;for _ in pairs(t)do n=n+1 end;return n end
local function changed()
 A.profileOptionsDirty=true;if A.NotifyBidderConfiguration then A.NotifyBidderConfiguration(false)end
end
local function guildKey()local g=GetGuildInfo('player');return g and(GetRealmName()or '')..'/'..g or ''end
local function state()
 local key=guildKey();local s=A.configTransfer
 if not s or s.guild~=key then s={guild=key,offers={},own={},incoming={},outgoing={},rates={},serial=0};A.configTransfer=s end
 return s
end
local function member(sender)
 if not IsInGuild()or not A.CharacterName(sender)then return false end
 local key=A.Name(sender)
 for i=1,GetNumGuildMembers(true)do local name=GetGuildRosterInfo(i);if name and A.Name(name)==key then return true end end
 return false
end
local function validKey(v)return type(v)=='string'and #v>0 and #v<=100 and v:match('^[%w:_%.%-]+$')end
local function send(data,target)
 if A.sim or not A.comm or not A.serializer or not IsInGuild()then return false end
 A.comm:SendCommMessage(PREFIX,A.serializer:Serialize(A.ConfigEncodeTree(data)),target and 'WHISPER'or 'GUILD',target,'BULK');return true
end
local function packet(text)
 if type(text)~='string'or #text>8192 then return end
 local depth,tokens=0,0
 for token in text:gmatch('%^(.)')do tokens=tokens+1;if token=='T'then depth=depth+1 elseif token=='t'then depth=depth-1 end;if depth<0 or depth>3 or tokens>100 then return end end
 if depth~=0 then return end
 local ok,valid,d,extra=pcall(A.serializer.Deserialize,A.serializer,text)
 if ok and valid and extra==nil and type(d)=='table'and A.ConfigSafeTree(d)then
  local decoded,e=A.ConfigDecodeTree(d);if not e and A.ConfigSafeTree(decoded)then return decoded end
 end
end
local function rate(s,key,seconds)
 local now=GetTime();if now-(s.rates[key]or -1000)<seconds then return false end;s.rates[key]=now;return true
end
function A.ConfigTransferState()return state()end
function A.OfferConfig(code,title)
 local s=state();if A.sim or not A.comm or s.guild==''then return nil,'CONFIG_NO_GUILD'end
 local b,e=A.ConfigUnpack(code);if not b then return nil,e end;local valid,err=A.ValidateConfigBundle(b);if not valid then return nil,err end
 if type(title)~='string'or #title<1 or #title>80 or title:find('[%z\1-\31\127|]')then return nil,'INVALID_NAME'end
 if not rate(s,'SELF_OFFER',10)then return nil,'CONFIG_RATE'end
 if count(s.own)>=2 then return nil,'BUSY'end
 s.serial=s.serial+1;local id='CFG:'..time()..':'..math.floor(GetTime()*1000)..':'..s.serial
 local own={id=id,code=code,title=title,count=#b.profiles,bytes=#code,hash=A.ConfigChecksum(code),expires=GetTime()+300};s.own[id]=own
 send({op='OFFER',schema=1,id=id,title=title,count=own.count,bytes=own.bytes,hash=own.hash});return own
end
function A.WithdrawConfigOffer(id)
 local s=state();if not s.own[id]then return false end
 s.own[id]=nil;for key,r in pairs(s.outgoing)do if r.id==id then s.outgoing[key]=nil end end
 send({op='WITHDRAW',schema=1,id=id});return true
end
function A.RequestConfigOffer(key)
 local s=state();local offer=s.offers[key]
 if not offer or offer.expires<GetTime()or not member(offer.sender)then return nil,'CONFIG_EXPIRED'end
 if offer.code then return offer end
 if count(s.incoming)+count(s.outgoing)>=A.ConfigLimits.processes then return nil,'BUSY'end
 for _,r in pairs(s.incoming)do if r.offer==offer then return nil,'BUSY'end end
 s.serial=s.serial+1;local nonce='REQ:'..time()..':'..math.floor(GetTime()*1000)..':'..s.serial
 local r={id=offer.id,nonce=nonce,sender=offer.sender,offer=offer,at=GetTime(),parts={},received=0}
 s.incoming[nonce]=r;offer.status='RECEIVING';offer.error=nil
 changed()
 send({op='REQUEST',schema=1,id=r.id,nonce=nonce},r.sender);return r
end
function A.CancelConfigRequest(key)
 local s=state();local offer=s.offers[key];if not offer then return false end
 for nonce,r in pairs(s.incoming)do if r.offer==offer then send({op='CANCEL',schema=1,id=r.id,nonce=nonce},r.sender);s.incoming[nonce]=nil end end
 offer.status=offer.code and 'READY'or 'OFFERED';offer.error=nil;return true
end
local function incoming(s,d,sender)
 local r=s.incoming[d.nonce];return r and r.id==d.id and A.Name(r.sender)==A.Name(sender)and r
end
local function fail(s,r,error)
 r.offer.status='FAILED';r.offer.error=error;s.incoming[r.nonce]=nil
 changed()
 send({op='CANCEL',schema=1,id=r.id,nonce=r.nonce},r.sender)
end
function A.ReceiveConfigComm(_,payload,channel,sender)
 if A.sim or not A.serializer or A.Name(sender)==A.Name(UnitName('player'))or not member(sender)then return end
 local s=state();local d=packet(payload)
 if not d or d.schema~=1 or not validKey(d.id)then return end
 if d.op=='OFFER'and channel=='GUILD'then
  if type(d.title)~='string'or #d.title<1 or #d.title>80 or d.title:find('[%z\1-\31\127|]')or not A.Number(d.count,1,A.ConfigLimits.profiles)or not A.Number(d.bytes,1,A.ConfigLimits.encoded)or type(d.hash)~='string'or not d.hash:match('^%x%x%x%x%x%x%x%x$')or not rate(s,'OFFER/'..A.Name(sender),10)then return end
  local key=A.Name(sender)..'/'..d.id
  if s.offers[key]then return end
  if count(s.offers)>=A.ConfigLimits.offers then
   local oldest;for k,o in pairs(s.offers)do if o.status~='RECEIVING'and(not oldest or o.expires<s.offers[oldest].expires)then oldest=k end end
   if not oldest then return end;s.offers[oldest]=nil
  end
  s.offers[key]={key=key,id=d.id,sender=sender,title=d.title,count=d.count,bytes=d.bytes,hash=d.hash,expires=GetTime()+300,status='OFFERED'}
  changed()
 elseif d.op=='WITHDRAW'and channel=='GUILD'then
  local key=A.Name(sender)..'/'..d.id;if s.offers[key]then A.CancelConfigRequest(key);s.offers[key]=nil end
 elseif channel=='WHISPER'and validKey(d.nonce)then
  local key=A.Name(sender)..'/'..d.nonce
  if d.op=='REQUEST'then
   local own=s.own[d.id]
   if not own or own.expires<GetTime()or s.outgoing[key]or count(s.outgoing)+count(s.incoming)>=A.ConfigLimits.processes or not rate(s,'REQUEST/'..A.Name(sender),2)then return end
   s.outgoing[key]={id=d.id,nonce=d.nonce,sender=sender,own=own,at=GetTime(),next=1,begin=true}
  elseif d.op=='BEGIN'then
   local r=incoming(s,d,sender);if not r or r.begun then return end
   if d.bytes~=r.offer.bytes or d.hash~=r.offer.hash or d.blocks~=math.ceil(r.offer.bytes/A.ConfigLimits.block)then fail(s,r,'INVALID_CONFIG');return end
   r.begun=true;r.at=GetTime();send({op='PULL',schema=1,id=r.id,nonce=r.nonce,index=1},r.sender)
  elseif d.op=='PULL'then
   local r=s.outgoing[key];if r and r.id==d.id and d.index==r.next and r.next<=math.ceil(r.own.bytes/A.ConfigLimits.block)then r.ready=true;r.at=GetTime()end
  elseif d.op=='DATA'then
   local r=incoming(s,d,sender);if not r or not r.begun or type(d.text)~='string'or #d.text>A.ConfigLimits.block or not A.Number(d.index,1,math.ceil(r.offer.bytes/A.ConfigLimits.block))then return end
   if d.index<=#r.parts then
    if r.parts[d.index]~=d.text then fail(s,r,'CONFIG_CHECKSUM')end;return
   end
   if d.index~=#r.parts+1 then return end
   local expected=math.min(A.ConfigLimits.block,r.offer.bytes-r.received)
   if #d.text~=expected then fail(s,r,'CONFIG_SIZE');return end
   r.parts[d.index]=d.text;r.received=r.received+#d.text;r.at=GetTime()
   if r.received==r.offer.bytes then
    local code=table.concat(r.parts)
    if A.ConfigChecksum(code)~=r.offer.hash then fail(s,r,'CONFIG_CHECKSUM');return end
    local value,e=A.ConfigUnpack(code);local valid,err;if value then valid,err=A.ValidateConfigBundle(value)end
    if not valid or #valid.profiles~=r.offer.count then fail(s,r,e or err or 'INVALID_CONFIG');return end
    -- Downloading never opens a panel, changes focus, stages over another
    -- import, or applies a profile. The user chooses Preview in the inbox.
    r.offer.code=code;r.offer.status='READY';s.incoming[r.nonce]=nil;changed()
    send({op='DONE',schema=1,id=r.id,nonce=r.nonce},r.sender)
   else send({op='PULL',schema=1,id=r.id,nonce=r.nonce,index=#r.parts+1},r.sender)end
  elseif d.op=='DONE'or d.op=='CANCEL'then
   local out=s.outgoing[key];if out and out.id==d.id then s.outgoing[key]=nil end
   if d.op=='CANCEL'then local r=incoming(s,d,sender);if r then r.offer.status='FAILED';r.offer.error='CONFIG_CANCELLED';s.incoming[r.nonce]=nil end end
  end
 end
end
local last=0
function A.ConfigTransferTick()
 if GetTime()-last<.2 then return end;last=GetTime();local s=state();local now=GetTime()
 for nonce,r in pairs(s.incoming)do if now-r.at>A.ConfigLimits.timeout or not member(r.sender)then fail(s,r,'CONFIG_TIMEOUT')end end
 for key,r in pairs(s.outgoing)do if now-r.at>A.ConfigLimits.timeout or not member(r.sender)then s.outgoing[key]=nil
  elseif r.begin then
   r.begin=nil;send({op='BEGIN',schema=1,id=r.id,nonce=r.nonce,bytes=r.own.bytes,hash=r.own.hash,blocks=math.ceil(r.own.bytes/A.ConfigLimits.block)},r.sender);return
  elseif r.ready then
   r.ready=nil;local first=(r.next-1)*A.ConfigLimits.block+1
   send({op='DATA',schema=1,id=r.id,nonce=r.nonce,index=r.next,text=r.own.code:sub(first,first+A.ConfigLimits.block-1)},r.sender);r.next=r.next+1;return
  end
 end
 for id,o in pairs(s.own)do if now>o.expires then s.own[id]=nil end end
 for key,o in pairs(s.offers)do if now>o.expires and o.status~='RECEIVING'then s.offers[key]=nil end end
end
function A.InitializeConfigTransfer()
 if A.comm and A.serializer then A.RegisterBoundedPrefix(PREFIX,A.ReceiveConfigComm,8192)end
end
