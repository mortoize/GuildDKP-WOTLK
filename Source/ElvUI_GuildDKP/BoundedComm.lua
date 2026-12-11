local _, A = ...
-- Own-prefix receiver for the local WotLK AceComm format (control byte in prefix).
-- SendCommMessage and all final business/authority checks remain unchanged.
local PREFIX = "MORTGDKP2"
local find,byte=string.find,string.byte
local LIMIT = {bytes=524288, tokens=24000, depth=32, fragments=4096,
    streams=16, buffered=2097152, ttl=180, queue=32, queued=2097152}
A.CommLimits = LIMIT
local kinds, maxKind = {}, 0
for name in ("ACK ALLIN AWARD BAL BALANCE BALANCE_REQUEST BANK BANK_FLAG BID BOSS CATEGORY COMPENSATE "..
    "CONSUMABLE_USE DELIVERY_ACK DELIVERY_REQUEST DELIVERY_STATUS DIRECTORY_PAGE DIRECTORY_REQUEST "..
    "DIRECTORY_UPDATE EXT FINANCE_RELEASE FINANCE_SNAPSHOT FIND FUNDING_REQUEST GUILD_WRITER HISTORY "..
    "LEDGER_PAGE LEDGER_REQUEST LINK LM_RECOVERY LOOT MANUAL MY PASS PEER PENALTY PERSONAL POTION "..
    "PROFILE PROFILE_BOSS_BATCH PROFILE_CAPS PROFILE_CAPS_QUERY PROFILE_START_PROPOSAL RAID_PHASE "..
    "RAID_SESSION LOOT_POLICY_SESSION RESET RESULT_FUNDING ROLE_GRANT ROLE_PROOF_REQUEST ROLL SELF SESSION_REQUEST "..
    "SESSION_SNAPSHOT_REQUEST SET STATE SYNC"):gmatch("%S+") do kinds[name] = true;maxKind=math.max(maxKind,#name) end
local stats = {rejected=0, completed=0, parsed=0, peakBuffered=0, peakQueued=0}
A.CommDiagnostics = stats
local streams, count, buffered = {}, 0, 0
local queue, head, tail, queued = {}, 1, 0, 0
local rates, rateCount, members, membersAt = {}, 0, nil, -100
local guildMembers, guildAt = nil, -100
local global = {at=0, bytes=1048576}
local registrations = {}
local frame
local function reject(why) stats.rejected=stats.rejected+1;stats.lastRejected=why;return false end
local function clearStream(key)
    local s=streams[key]
    if s then buffered=buffered-s.bytes;count=count-1;streams[key]=nil end
end
local function reset()
    if A.CancelCommDecode then for i=head,tail do local job=queue[i];if job and job.work then A.CancelCommDecode(job.work)end end end
    streams,count,buffered={},0,0;queue,head,tail,queued={},1,0,0
    rates,rateCount,members,membersAt={},0,nil,-100;guildMembers,guildAt=nil,-100
    if frame then frame:SetScript("OnUpdate",nil) end
end
local function denseStructure(payload)
    local depth,tokens=0,0
    for token in payload:gmatch("%^(.)") do
        tokens=tokens+1
        if token=="T" then depth=depth+1 elseif token=="t" then depth=depth-1 end
        if depth<0 or depth>LIMIT.depth or tokens>LIMIT.tokens then return false,"structure" end
    end
    if depth~=0 then return false,"structure" end
    return true
end
function A.CommPreflight(payload,checkpoint)
    if type(payload)~="string" or #payload>LIMIT.bytes then return false,"size" end
    -- Four header bytes, the longest whitelisted kind and its delimiter suffice.
    -- Unknown long uppercase names need not run a pattern over the whole body.
    local kind=payload:sub(1,maxKind+5):match("^%^1%^S([A-Z_]+)%^")
    if not kinds[kind] then return false,"kind" end
    local depth,tokens=0,0
    local cooperative=type(checkpoint)=="function"
    local at=1
    while true do
        local caret=find(payload,"^",at,true)
        if not caret or caret==#payload then break end
        local token=byte(payload,caret+1)
        at=caret+2 -- Consume nonoverlapping ^x pairs, exactly like the old guard.
        tokens=tokens+1
        if token==84 then depth=depth+1 elseif token==116 then depth=depth-1 end
        if depth<0 or depth>LIMIT.depth or tokens>LIMIT.tokens then return false,"structure" end
        -- The original iterator is faster for dense control-token runs.
        -- Probe at most64 tokens, then restart its unchanged structural guard.
        if cooperative then checkpoint()
        elseif tokens==64 and caret<512 and #payload>=4096 then return denseStructure(payload) end
    end
    if depth~=0 then return false,"structure" end
    return true
end
local function related(channel,sender,now)
    if type(sender)~="string" or #sender<1 or #sender>100 or sender:find("[%z\1-\32\127|]") then return false end
    if channel~="WHISPER" and channel~="RAID" and channel~="PARTY" and channel~="GUILD" then return false end
    local key=A.Name(sender)
    if key==A.Name(UnitName("player")) then return false end
    -- This cache is only a negative prefilter. Final native authorization is
    -- intentionally still performed by Runtime/RoleProtocol on every operation.
    if not members or now-membersAt>=1 then
        members={};membersAt=now
        for name in pairs(A.GetRoster and A.GetRoster() or {}) do members[name]=true end
    end
    if members[key] then return true end
    if channel=="RAID" or channel=="PARTY" then return false end
    -- Guild enumeration is lazy and separate: ordinary raid fragments never
    -- rescan the entire guild, even during GUILD_ROSTER_UPDATE bursts.
    if not guildMembers or now-guildAt>=1 then
        guildMembers={};guildAt=now
        if IsInGuild and IsInGuild() and GetNumGuildMembers and GetGuildRosterInfo then
            for i=1,GetNumGuildMembers(true) do local name=GetGuildRosterInfo(i);if name then guildMembers[A.Name(name)]=true end end
        end
    end
    return guildMembers[key] == true
end
local function bucket(b,now,capacity,refill,size)
    b.bytes=math.min(capacity,b.bytes+math.max(0,now-b.at)*refill);b.at=now
    if b.bytes<size then return false end
    b.bytes=b.bytes-size;return true
end
local function rate(sender,now,size)
    -- Expire rate entries before admitting a new sender; no unbounded key map.
    for key,b in pairs(rates) do if now-b.at>LIMIT.ttl then rates[key]=nil;rateCount=rateCount-1 end end
    local b=rates[sender]
    if not b then
        if rateCount>=128 then return false end
        b={at=now,bytes=262144,messages=80,messageAt=now};rates[sender]=b;rateCount=rateCount+1
    end
    b.messages=math.min(80,b.messages+math.max(0,now-b.messageAt)*40);b.messageAt=now
    if b.messages<1 then return false end
    -- Count packet work independently from bytes (empty-fragment flood).
    b.messages=b.messages-1
    return bucket(b,now,262144,32768,size) and bucket(global,now,1048576,262144,size)
end
local function deliver(payload,channel,sender,base,prepared,marker,checked)
    local spec=registrations[base or PREFIX]
    if not spec or #payload>spec.bytes then return reject("size") end
    if not related(channel,sender,GetTime()) then return reject("source_changed") end
    local ok,why=true,nil
    if (base or PREFIX)==PREFIX and not checked then ok,why=A.CommPreflight(payload) end
    if not ok then return reject(why) end
    stats.completed=stats.completed+1
    if prepared then spec.callback(base or PREFIX,payload,channel,sender,true,prepared,marker)
    else spec.callback(base or PREFIX,payload,channel,sender,true)end
    return true
end
local function tick(self,elapsed)
    local now=GetTime()
    for key,s in pairs(streams) do if now-s.started>=LIMIT.ttl then clearStream(key) end end
    if head<=tail then
        local job=queue[head]
        local spec=registrations[job[4]or PREFIX]
        if not job.work and spec and spec.stage then
            job.work=spec.stage(job[1])
            if queue[head]~=job then A.CancelCommDecode(job.work);return end
            if job.work then job.spec=spec;job.book=A.book end
        end
        local state,prepared,marker
        if job.work then
            if A.sim or A.book~=job.book then
                A.CancelCommDecode(job.work);state="scope"
            elseif spec~=job.spec or not A.CommDecodeCurrent(job.work)then
                A.CancelCommDecode(job.work);state="fallback"
            elseif not related(job[2],job[3],now)then
                A.CancelCommDecode(job.work);state="source"
            else state,prepared,marker=A.ResumeCommDecode(job.work)end
            -- A reset during a provider/checkpoint hook owns the new queue.
            if queue[head]~=job then A.CancelCommDecode(job.work);return end
            if state=="decoded"then
                if A.sim or A.book~=job.book then state="scope"
                elseif registrations[job[4]or PREFIX]~=job.spec or not A.CommDecodeCurrent(job.work)then state="fallback"end
            end
        end
        if state~="yield"then
            queue[head]=nil;head=head+1;queued=queued-#job[1];job.work=nil
            if state=="decoded"then deliver(job[1],job[2],job[3],job[4],prepared,marker,true)
            elseif state=="reject"then reject(prepared)
            elseif state=="scope"or state=="source"then reject("source_changed")
            else deliver(job[1],job[2],job[3],job[4])end
        end
    end
    if head>tail then queue,head,tail={},1,0 end
    if count==0 and head>tail then self:SetScript("OnUpdate",nil) end
end
local function completed(payload,channel,sender,base)
    -- Small control messages retain the old immediate callback semantics.
    if #payload<=16384 and head>tail then return deliver(payload,channel,sender,base) end
    if tail-head+1>=LIMIT.queue or queued+#payload>LIMIT.queued then return reject("queue") end
    tail=tail+1;queue[tail]={payload,channel,sender,base};queued=queued+#payload
    stats.peakQueued=math.max(stats.peakQueued,queued)
    frame:SetScript("OnUpdate",tick)
    return true
end
function A.BoundedReceive(prefix,payload,channel,sender)
    if A.sim or not A.book or type(prefix)~="string" or type(payload)~="string" then return false end
    local base,tag=prefix,""
    local last=prefix:sub(-1)
    if last=="\1" or last=="\2" or last=="\3" then base=prefix:sub(1,-2);tag=last end
    local spec=registrations[base]
    if not spec then return false end
    local now=GetTime()
    if not related(channel,sender,now) then return reject("source") end
    local key=base.."\t"..channel.."\t"..sender
    if #payload>254-#prefix or not rate(sender,now,#payload) then clearStream(key);return reject("packet_rate_or_size") end
    for old,s in pairs(streams) do if now-s.started>=LIMIT.ttl then clearStream(old) end end
    if tag=="" then clearStream(key);return completed(payload,channel,sender,base) end
    if tag=="\1" then
        clearStream(key)
        if count>=LIMIT.streams then return reject("streams") end
        streams[key]={parts={},bytes=0,n=0,started=now};count=count+1
    end
    local s=streams[key]
    if not s then return reject("missing_first") end
    if s.n>=LIMIT.fragments or s.bytes+#payload>spec.bytes or buffered+#payload>LIMIT.buffered then
        clearStream(key);return reject("buffer")
    end
    s.n=s.n+1;s.parts[s.n]=payload;s.bytes=s.bytes+#payload;buffered=buffered+#payload
    stats.peakBuffered=math.max(stats.peakBuffered,buffered)
    frame:SetScript("OnUpdate",tick)
    if tag=="\3" then
        clearStream(key)
        return completed(table.concat(s.parts),channel,sender,base)
    end
    return true
end
function A.RegisterBoundedPrefix(prefix,fn,maxBytes,stage)
    if prefix~=PREFIX and prefix~="MORTGDKPCFG1" then error("Unexpected GuildDKP prefix") end
    registrations[prefix]={callback=fn,bytes=maxBytes or LIMIT.bytes,stage=type(stage)=="function"and stage or nil}
    if frame then return end
    frame=CreateFrame("Frame");A.commGuardFrame=frame
    for _,event in ipairs({"CHAT_MSG_ADDON","PLAYER_ENTERING_WORLD","PLAYER_GUILD_UPDATE","GUILD_ROSTER_UPDATE","RAID_ROSTER_UPDATE","PARTY_MEMBERS_CHANGED"}) do frame:RegisterEvent(event) end
    frame:SetScript("OnEvent",function(_,event,...)
        if event=="CHAT_MSG_ADDON" then A.BoundedReceive(...)
        elseif event=="PLAYER_ENTERING_WORLD" or event=="PLAYER_GUILD_UPDATE" then reset()
        elseif event=="GUILD_ROSTER_UPDATE" then guildMembers=nil
        else members=nil end
    end)
end

function A.RegisterBoundedComm(fn,stage)return A.RegisterBoundedPrefix(PREFIX,fn,LIMIT.bytes,stage)end
