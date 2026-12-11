local _,A=...
-- The optional managed-fork iterator reuses Ace's original value/escape parser.
-- All scheduling, resource limits and final publication remain owned here.
local find,sub,byte,gsub=string.find,string.sub,string.byte,string.gsub
local concat=table.concat
local FALLBACK={}
local strip={}
for i=0,255 do local c=string.char(i);if c:match("[%c ]")then strip[#strip+1]=c end end
local diag={started=0,resumes=0,yields=0,decoded=0,cancelled=0,fallback=0,active=0,maxResumeMS=0,totalResumeMS=0}
A.CommDecodeDiagnostics=diag
local function supported(s)
 return s and A.serializer==s and s.iteratorDeserializeVersion==1 and
  type(s.DeserializeIterator)=="function" and s.iteratorDeserializeOwner==s.Deserialize
end
function A.CommDecodeCurrent(w)
 return supported(w.serializer)and w.serializer.Deserialize==w.default and
  w.serializer.DeserializeIterator==w.iterator and A.CommLimits==w.limits and
  w.limits.bytes==w.bytes and w.limits.tokens==w.tokens and w.limits.depth==w.depth
end
local function close(w)
 if w.closed then return end
 w.closed=true;w.thread=nil;diag.active=diag.active-1
end
function A.CancelCommDecode(w)
 if w and not w.closed then close(w);diag.cancelled=diag.cancelled+1 end
end
function A.ResumeCommDecode(w)
 local timer=type(debugprofilestop)=="function"and debugprofilestop
 w.sliceStart=timer and timer()or 0;w.timer=timer;w.steps=0;w.textBytes=0
 local thread=w.thread
 local ok,value=coroutine.resume(thread);diag.resumes=diag.resumes+1
 if timer then local ms=math.max(0,timer()-w.sliceStart);diag.totalResumeMS=diag.totalResumeMS+ms;diag.maxResumeMS=math.max(diag.maxResumeMS,ms)end
 if w.closed then return "cancelled"end
 if ok and coroutine.status(thread)~="dead"then diag.yields=diag.yields+1;return "yield"end
 local marker=w.marker;close(w)
 if not ok then
  if value==FALLBACK or not w.preflight then diag.fallback=diag.fallback+1;return "fallback"end
  diag.decoded=diag.decoded+1;return "decoded",{false,value},marker
 end
 if value.reject then return "reject",value.reject end
 diag.decoded=diag.decoded+1;return "decoded",value.values,marker
end
function A.NewCommDecodeFactory(serializer,marker)
 return function(payload)
  if not supported(serializer)or A.sim or not A.book then return end
  local limits=A.CommLimits
  local w={serializer=serializer,default=serializer.Deserialize,iterator=serializer.DeserializeIterator,marker=marker,
   limits=limits,bytes=limits.bytes,tokens=limits.tokens,depth=limits.depth}
  local function checkpoint(bytes)
   if w.closed then error(FALLBACK,0)end
   w.steps=w.steps+1;w.textBytes=w.textBytes+(bytes or 0)
   if w.steps>=2048 or w.textBytes>=8192 or w.timer and w.timer()-w.sliceStart>=2 then
    coroutine.yield()
   end
  end
  local function sanitize(text)
   for _,c in ipairs(strip)do
    local dirty=find(text,c,1,true);checkpoint()
    if dirty then
     local parts={}
     for at=1,#text,2048 do parts[#parts+1]=gsub(sub(text,at,at+2047),"[%c ]","");checkpoint(2048)end
     return concat(parts)
    end
   end
   return text
  end
  local function decodeString(text,escape)
   if not find(text,"~",1,true)then checkpoint();return text end
   local parts={};local at=1
   while at<=#text do
    local last=math.min(#text,at+2047)
    if last<#text and byte(text,last)==126 then
     local first=last
     while first>=at and byte(text,first)==126 do first=first-1 end
     if (last-first)%2==1 then last=last-1 end
    end
    parts[#parts+1]=gsub(sub(text,at,last),"~.",escape)
    checkpoint(last-at+1);at=last+1
   end
   return concat(parts)
  end
  w.thread=coroutine.create(function()
   local ok,why=A.CommPreflight(payload,checkpoint)
   if not ok then return {reject=why}end
   w.preflight=true
   local text=sanitize(payload)
   local at,depth,top,first=1,0,0,true
   local function iter()
    local start=find(text,"^",at,true)
    if not start or start==#text then return end
    local ctl=sub(text,start,start+1)
    local nextStart=find(text,"^",start+2,true)
    local data=sub(text,start+2,nextStart and nextStart-1 or #text)
    at=nextStart or #text+1
    if first then first=false
    else
     if depth==0 and(ctl=="^S"or ctl=="^N"or ctl=="^F"or ctl=="^B"or ctl=="^b"or ctl=="^Z"or ctl=="^T")then
      top=top+1;if top>2 then error(FALLBACK,0)end
     end
     if ctl=="^T"then depth=depth+1 elseif ctl=="^t"then depth=depth-1 end
     -- Noncanonical whitespace can hide depth from the original raw guard.
     -- Preserve the exact old parser admission/stack behavior via its fallback.
     if depth>limits.depth then error(FALLBACK,0)end
    end
    checkpoint()
    return ctl,data
   end
   return {values={serializer:DeserializeIterator(iter,decodeString)}}
  end)
  diag.started=diag.started+1;diag.active=diag.active+1
  return w
 end
end
