local addon, A = ...
local E = ElvUI[1]
local M = E:NewModule("MortoizeGuildDKP")
local PREFIX = "MORTGDKP2"
local decodeMarker={}
local lastRequest, pendingHistory = {}, {}
local lastRefresh, lastPulse = 0,0
local lastFinance=-1

local function clock() return GetTime() end
local function player() return UnitName("player") or "" end
local function grouped() return GetNumRaidMembers() > 0 or GetNumPartyMembers() > 0 end
local function distribution() return GetNumRaidMembers()>0 and "RAID" or "PARTY" end
local function inGuild() return IsInGuild and IsInGuild() end

function A.Message(text)
    if A.LocalizeText then text=A.LocalizeText(text) end
    A.notice = text
    if DEFAULT_CHAT_FRAME then DEFAULT_CHAT_FRAME:AddMessage(A.title.." · "..text) end
    if A.Refresh then A.Refresh() end
end

function A.GetRoster()
    if A.sim then return A.sim.session.roster end
    local result = {}
    local function add(unit, rank)
        local name = UnitName(unit)
        if name and name~="" then result[A.Name(name)]={name=name, rank=rank, unit=unit} end
    end
    local raid = GetNumRaidMembers()
    if raid > 0 then
        for i=1,raid do
            local _, rank = GetRaidRosterInfo(i)
            add("raid"..i,rank or 0)
        end
    else
        add("player",IsPartyLeader and IsPartyLeader() and 2 or 0)
        for i=1,GetNumPartyMembers() do
            local unit = "party"..i
            add(unit,UnitIsPartyLeader and UnitIsPartyLeader(unit) and 2 or 0)
        end
    end
    return result
end

function A.Authority()
    if type(GetLootMethod)~='function' then return end
    local method,partyID,raidID=GetLootMethod()
    if method~='master' then return end
    local unit
    if GetNumRaidMembers()>0 and raidID and raidID>0 then unit='raid'..raidID
    elseif partyID==0 then unit='player'
    elseif partyID and partyID>0 then unit='party'..partyID end
    return unit and UnitName(unit)
end
function A.CanWrite()
    if A.sim then return true end
    local key=A.Name(player())
    return A.book and key~='' and key==A.Name(A.Authority()) and A.OfficerEditable()
end
function A.CanHost()
    return A.sim or GetNumRaidMembers()>0 and A.CanWrite()
end

function A.Active()
    return A.sim and A.sim.session or A.session
end

function A.PlayerSession()
    local s=A.Active()
    if A.sim or s and s.round then return s end
    return A.legacy or s
end

function A.ActiveBook()
    return A.sim and A.sim.book or A.book
end

function A.Prefs()
    return A.sim and A.sim.settings or A.settings
end

function A.Viewer()
    return A.sim and A.sim.viewer or player()
end

function A.IsHost()
    local session = A.Active()
    return session and (A.sim or A.CanHost() and A.Name(session.host)==A.Name(player()))
end

function A.Bank(character)
    local key = A.Name(character)
    if A.sim then return A.sim.book.banks[key] or key end
    local _,bank=A.OfficerBalance(character)
    if bank then return bank end
    local approved=A.book and A.book.directory and A.book.directory[key]
    if approved and approved.state=='APPROVED' and (not A.PersonMain(character) or approved.grmMain==nil or A.PersonMain(character)==approved.grmMain) then return approved.bank end
    return A.PersonMain and A.PersonMain(character) or key
end

function A.BankBalance(bank)
    if A.sim then return A.sim.book.balance[bank] end
    local row=A.OfficerRow(bank)
    return row and A.OfficerFields(row.raw)
end

function A.MyBalance()
    local book, viewer = A.ActiveBook(), A.Viewer()
    if A.sim or A.IsHost() or A.CanWrite() then
        if A.sim then book=A.sim.reader end
        local bank = A.Bank(viewer)
        local spent = 0
        local session = A.Active()
        if session then
            for _, entry in ipairs(book.loot) do
                if entry.session == session.id and entry.bank == bank then spent=spent+entry.cost end
            end
        end
        return A.sim and book.balance[bank] or A.BankBalance(bank),bank,spent
    end
    local s=A.Active()
    local v=s and s.private or book.viewer or {}
    local balance,bank=A.OfficerBalance(viewer)
    return balance or v.balance,bank or v.bank,v.spent or 0
end

local function transmit(kind, data, channel, target)
    if A.sim or not A.comm then return end
    A.comm:SendCommMessage(PREFIX,A.serializer:Serialize(kind,data),channel,target,
        (kind=="AWARD" or kind=="HISTORY" or kind=="PERSONAL" or kind=='FINANCE_SNAPSHOT' or kind=='LEDGER_PAGE') and "NORMAL" or "ALERT")
end
A.Transmit=transmit

local function chat(message, target)
    if A.LocalizeText then message=A.LocalizeText(message,true) end
    if A.sim then A.sim.chat=message
    elseif target then SendChatMessage(message,"WHISPER",nil,target)
    elseif grouped() then A.AnnounceLM(message) end
end

local function publicRound(round)
    if not round then return false end
    local leader = A.BidRows(round)[1]
    local finalists={}
    if round.phase=="TIE" then
        for _, bid in pairs(round.tie) do finalists[A.Name(bid.character)]=bid.roll or true end
    end
    return {id=round.id, item=round.item, drop=round.drop, mode=round.mode, spec=round.spec, finalists=finalists,
        phase=round.phase, counting=round.counting, maximum=round.maximum, tieGeneration=round.tieGeneration, step=round.step, opening=round.opening, seconds=round.seconds,
        left=round.paused and round.remaining or round.ends and math.max(0,round.ends-clock()) or 0,
        paused=round.paused,preparing=round.preparing,prepLeft=round.prepEnds and math.max(0,round.prepEnds-clock()),remaining=round.remaining,
        mainRemaining=round.mainRemaining,manualSelection=round.manualSelection,modern=round.modern,timerDuration=round.timerDuration,
        leader=leader and {character=leader.character,amount=leader.amount},
        winner=round.winner and {character=round.winner.character,amount=round.winner.amount,bank=round.winner.bank}}
end

local function publicDrop(drop)
    if A.PublicEpicDrop and A.Active() and A.Active().protocol==3 then return A.PublicEpicDrop(drop) end
    return {id=drop.id,item=drop.item,label=drop.label,boss=drop.boss,category=drop.category,status=drop.status,
        winner=drop.winner,cost=drop.cost,reserve=drop.reserve,difficulty=drop.difficulty}
end
A.PublicAuctionRound=publicRound

function A.Publish(drop, target, snapshot)
    if not A.IsHost() then return end
    local session = A.Active()
    if A.sim then if A.Refresh then A.Refresh() end; return end
    local data = {id=session.id, name=session.name, difficulty=session.difficulty, revision=session.revision,
        active=session.active, serial=session.serial,round=publicRound(session.round), drop=drop and publicDrop(drop),protocol=session.protocol,roles=session.roles}
    if snapshot then
        data.drops = {}
        for _, item in ipairs(session.drops) do data.drops[#data.drops+1] = publicDrop(item) end
        data.loot={}
        for _, entry in ipairs(A.book.loot) do
            if entry.session==session.id then data.loot[#data.loot+1]=entry end
        end
    end
    transmit("STATE",data,target and "WHISPER" or distribution(),target)
    if A.Refresh then A.Refresh() end
end

function A.PublishBalance(target)
    if not A.CanWrite() or A.sim then return end
    local session = A.Active()
    local book = A.book
    local bank = A.Bank(target)
    local spent = 0
    for _, row in ipairs(book.loot) do
        if session and row.session == session.id and row.bank == bank then spent=spent+row.cost end
    end
    transmit("BALANCE",{session=session and session.id, bank=bank, balance=A.BankBalance(bank),
        spent=spent, revision=book.revision},"WHISPER",target)
end

function A.IsGuildMember(name)
    local key = A.Name(name)
    if key=="" or type(UnitIsInMyGuild)~="function" then return end
    -- Retain the true/nil result contract; native success is numeric 1.
    return UnitIsInMyGuild(key) and true or nil
end

function A.HistoryAllowed(name)
    return A.IsGuildMember(name) and A.book.readers[A.Name(name)] ~= false
end

function A.RequestHistory()
    local writer = A.Authority()
    if A.sim or not writer or A.CanWrite() or not inGuild() then return end
    local view = A.book.viewer
    transmit("SYNC",{loot=view.lootCursor or 0, personal=view.personalCursor or 0,
        bank=view.bank},"WHISPER",writer)
end

function A.RequestState()
    if not A.sim and grouped() and not A.IsHost() then transmit("FIND",true,distribution()) end
    A.RequestHistory()
end

local function historyPage(rows, after, bank)
    local page, cursor, more = {}, after, false
    for _, entry in ipairs(rows) do
        if entry.seq>after and (not bank or entry.bank==bank) then
            if #page>=8 then more=true;break end
            page[#page+1],cursor=entry,entry.seq
        end
    end
    return page,cursor,more
end

local function shareHistory(sender, request)
    if not A.CanWrite() or not A.HistoryAllowed(sender) then return end
    local loot = A.Number(request.loot,0,100000000) or 0
    local personal = A.Number(request.personal,0,100000000) or 0
    local bank = A.Bank(sender)
    local reset = request.bank ~= bank
    local page, cursor, more = historyPage(A.book.loot,loot)
    transmit("HISTORY",{after=loot, rows=page,cursor=cursor,more=more},"WHISPER",sender)
    page,cursor,more = historyPage(A.book.events,reset and 0 or personal,bank)
    transmit("PERSONAL",{after=reset and 0 or personal, rows=page,cursor=cursor,more=more,
        bank=bank,balance=A.BankBalance(bank),revision=A.book.revision},"WHISPER",sender)
end

local function rememberLoot(entry)
    if type(entry) ~= "table" or type(entry.id) ~= "string" or not A.ItemID(entry.item) or
        type(entry.character) ~= "string" or not A.Number(entry.cost,0) then return end
    local book = A.book
    if book.seen[entry.id] then return end
    book.seen[entry.id] = true
    book.loot[#book.loot+1] = entry
    book.lootSerial=math.max(book.lootSerial or 0,tonumber(entry.seq)or 0)
end
A.RememberPublicLoot=rememberLoot

local function applyHistory(kind, data)
    if type(data.rows)~="table" or not A.Number(data.cursor,0,100000000) then return end
    local view = A.book.viewer
    if kind=="HISTORY" then
        if data.after~=(view.lootCursor or 0) then return end
        for _, entry in ipairs(data.rows) do rememberLoot(entry) end
        view.lootCursor=data.cursor
    else
        if view.bank~=data.bank then view.events,view.personalCursor,view.bank={},0,data.bank end
        if data.after~=(view.personalCursor or 0) then return end
        view.events=view.events or {}
        for _, entry in ipairs(data.rows) do view.events[#view.events+1]=entry end
        view.personalCursor=data.cursor
        if not view.revision or data.revision>=view.revision then
            view.balance,view.revision=data.balance,data.revision
        end
    end
    if data.more then pendingHistory.at=clock()+1 end
    if A.Refresh then A.Refresh() end
end

function A.StartRaid(name, difficulty)
    if not A.CanHost() then return A.Message("Éles raidhez az aktuális Loot Master és officer-note írási jog szükséges.") end
    if A.session and A.session.active then return A.Message("Már van aktív raid.") end
    local id = A.Name(player())..":"..time()..":"..math.floor(clock()*1000)
    A.session = A.Session(id,player(),name,difficulty,A.GetRoster())
    A.book.live = A.session
    A.Publish(nil,nil,true)
    local names = {}
    for key, rule in pairs(A.settings.reserves) do
        if key:sub(1,#A.RaidKey(A.session)+1)==A.RaidKey(A.session).."/" then
            names[#names+1]=A.Label(rule.item).." -> "..rule.character
        end
    end
    chat(name.." "..difficulty.." · raid indult.")
    for _, line in ipairs(names) do chat("Foglalt: "..line) end
end

function A.EndRaid()
    if not A.IsHost() or A.sim then return end
    if A.session.round then return A.Message("Előbb rendezd a futó kört.") end
    for _, drop in ipairs(A.session.drops) do
        if drop.pending then return A.Message("Van függő kiosztás. Rendezd a raid lezárása előtt.") end
    end
    A.session.active=false
    A.Touch(A.session)
    A.Publish()
    A.book.live=nil
end

function A.NewDrop(value,boss,slot,window,source)
    local session = A.Active()
    local item = A.ItemID(value)
    if not A.IsHost() or not session.active or not item then return end
    local label = type(value)=="string" and value:find("|Hitem:",1,true) and value or A.Label(item)
    local drop = A.Drop(session,item,label,boss,A.Category(item),slot,window,source)
    local reserve = A.ReserveDrop(A.Prefs(),session,drop)
    A.Publish(drop)
    if reserve then
        chat(drop.label.." · foglalt: "..reserve.character.." · "..(reserve.cost or 0).." DKP")
        if reserve.auto and slot and source and (not session.lm or session.lm.flow=="IMMEDIATE") then A.Transfer(drop,true) end
    end
    return drop
end

function A.Start(drop, mode, spec, override)
    local session = A.Active()
    if not A.IsHost() or not session.active then return end
    drop.category=drop.category or A.Category(drop.item)
    local price = A.Price(A.Prefs(),session,drop)
    for key,value in pairs(override or {}) do price[key]=value end
    local round,err=A.StartRound(session,drop,mode,spec,price,clock())
    if not round then return A.Message(err) end
    A.Publish(drop)
    if A.RevealRound then A.RevealRound() end
    chat(drop.label.." · "..spec.." "..(mode=="ROLL" and "/roll 1–100" or
        ("DKP: "..round.opening.." kezdő, +"..round.step.." lépcső")).." · "..round.seconds.." mp")
    if not A.sim then A.BroadcastPersonal() end
end

function A.BroadcastPersonal()
    local session=A.Active()
    if not session or A.sim then return end
    for _, row in pairs(session.roster) do
        if A.book.addonPeers and A.book.addonPeers[A.Name(row.name)] then A.PublishBalance(row.name) end
    end
end

function A.SubmitHost(character,kind,amount,channel,request)
    local session = A.Active()
    if not A.IsHost() or not session.round then return end
    local round=session.round
    if A.QueueUnfundedBid and A.QueueUnfundedBid(character,kind,amount,channel,request) then return end
    local bank=A.Bank(character)
    if session.protocol==3 and kind=='PASS'and round.characterBanks then bank=round.characterBanks[A.Name(character)]or bank end
    local balance=round.mode~="ROLL"and A.BankBalance(bank)or nil
    if session.protocol==3 and round.mode=='DKP' then
        balance=A.AvailableDKP(bank,balance,round.drop)
        local trusted=A.TrustedBalance(character)
        if trusted and balance and trusted.available then balance=math.min(balance,trusted.available) end
    end
    local funds={balance={[bank]=balance}}
    local ok,err=A.Submit(session,funds,character,bank,kind,amount,channel,clock())
    local participant=A.RoundParticipantKey(round,character,bank)
    local reply={round=round.id, request=request, revision=session.revision, ok=ok==true, error=err, passed=round.passed[participant],
        own=round.bids[participant] and round.bids[participant].amount}
    if ok then
        A.Publish()
        if round.mode=="DKP" then
            local lead=A.BidRows(round)[1]
            session.nextChat=session.nextChat or clock()+0.6
            session.chatPrice=lead and lead.amount or 0
        end
    end
    if A.Name(character)==A.Name(A.Viewer()) then
        A.reply=reply
        if not ok then A.Message(err) end
    elseif request or not A.sim and A.book.addonPeers[A.Name(character)] then
        transmit("ACK",reply,"WHISPER",character)
    elseif not ok and channel=="chat" then chat(err,character) end
    return ok
end

function A.SubmitPlayer(kind,amount,automatic)
    local session=A.PlayerSession()
    local round=session and session.round
    if not round or A.sim and A.sim.offline then return end
    if kind=="BID" and (round.mode~="DKP" or round.phase~="OPEN") then return end
    if kind=="BID" and not A.sim then
        local rule=A.roundAuto and A.roundAuto.id==round.id and A.roundAuto or A.BidRule(round.item,round.spec)
        local balance=A.SpendableBidderBalance(session,true)
        local value=A.Number(amount,1)
        if balance==nil then return A.Message("A nettó DKP-egyenleg lekérésére várunk.") end
        if not value or value<rule.min or value>math.min(rule.max,math.max(0,balance)) then return A.Message("Az ajánlat nem fér bele a MIN / MAX / nettó DKP-keretbe.") end
        local upgrade=A.BidParticipation(round.item,round.spec)
        if not upgrade or not upgrade.good then return A.Message("A tárgy még nem értékelhető, vagy nem engedélyezett új raidloot / felszerelés-upgrade.") end
    end
    if session.legacy then return A.LegacySubmit(session,kind,amount) end
    if session.protocol==3 and not A.sim then
        if round.paused or round.phase~='OPEN' then return end
        SendChatMessage(kind=='PASS' and 'pass' or kind=='ALLIN' and 'allin' or tostring(amount),'RAID')
        return true
    end
    if A.sim or A.IsHost() then return A.SubmitHost(A.Viewer(),kind,amount,automatic and "auto" or "addon") end
    if A.pending and A.pending.round==round.id and clock()-A.pending.at<3 then return end
    if round.ends and clock()>=round.ends or round.phase~="OPEN" then return end
    local request = math.floor(clock()*1000)
    A.pending={round=round.id,id=request,at=clock()}
    transmit("BID",{session=session.id, round=round.id, kind=kind, amount=amount,
        request=request,auto=automatic==true},"WHISPER",session.host)
    if A.Refresh then A.Refresh() end
    return true
end

function A.Finish()
    local session = A.Active()
    if not A.IsHost() or not session.round then return end
    local drop=A.FindDrop(session,session.round.drop)
    local round=A.CloseRound(session,clock())
    if not round then return end
    if round.phase=="TIE" then
        local names={}
        for _, bid in pairs(round.tie) do names[#names+1]=bid.character end
        chat(drop.label.." · döntő /roll: "..table.concat(names,", "))
    elseif round.winner then
        A.RecordBidWin(drop.id,drop.item,round.winner.character)
        chat(drop.label.." · nyertes: "..round.winner.character..(round.mode=="DKP" and " · "..round.winner.amount.." DKP" or ""))
    else chat(drop.label.." · nincs nyertes.") end
    A.Publish(drop)
end

function A.Commit(drop, quiet)
    local session,book=A.Active(),A.ActiveBook()
    if not A.IsHost() then return end
    local target,cost,_,_,bank=A.AwardTarget(session,drop)
    if not target then return end
    bank=bank or A.Bank(target)
    local balance
    if cost>0 and not A.sim then
        for _,other in ipairs(session.drops) do
            if other~=drop and other.pending then
                if not quiet then A.Message("Egy másik kiosztás visszaigazolásra vár.") end
                return
            end
        end
        drop.pending=drop.pending or {target=target,time=clock()}
        drop.pending.character=target
        drop.pending.received=true
        bank=drop.pending.bank or bank
        drop.pending.bank=bank
        if A.InvalidateFinanceBlockers then A.InvalidateFinanceBlockers() end
        if session.protocol==3 then drop.pending.reservation=drop.id end
        local reason
        if A.RewardBankBusy and A.RewardBankBusy(bank) then return end
        balance,reason=A.OfficerDebit(bank,cost,drop.pending,not quiet)
        if balance==nil then
            if not quiet then A.Message(reason) end
            return
        end
        if book.seen[drop.id..":AWARD"] then return end
    end
    local entry,debit=A.RecordAward(session,book,drop,bank,A.Viewer(),time(),balance)
    if not entry then return A.Message(debit) end
    A.RecordBidWin(drop.id,drop.item,entry.character)
    drop.pending=nil
    A.Publish(drop)
    chat(drop.label.." · átadva: "..entry.character.." · "..entry.cost.." DKP")
    if A.sim then A.SimMirror()
    else
        transmit("AWARD",entry,distribution())
        if inGuild() then transmit("AWARD",entry,"GUILD") end
        A.BroadcastPersonal()
    end
    return entry
end

local function masterSlot(drop, target)
    local method, partyID, raidID = GetLootMethod()
    local isMaster = raidID and UnitIsUnit("raid"..raidID,"player") or partyID==0
    if method~="master" or not isMaster then return nil,"A Master Looter klienséről osztható ki." end
    if not A.lootWindow or not drop.slot or drop.window~=A.lootWindow.id or
        A.ItemID(GetLootSlotLink(drop.slot))~=drop.item then return nil,"Nyisd meg a lootot és válaszd ki az aktuális dropot." end
    local found
    for index=1,40 do
        local candidate=GetMasterLootCandidate(index)
        if A.Name(candidate)==A.Name(target) then
            if found then return nil,"Az átvevő nem egyértelmű." end
            found=index
        end
    end
    if not found then return nil,"Az átvevő jelenleg nem jogosult erre a loot slotra." end
    return found
end

function A.Transfer(drop, automatic)
    if not A.IsHost() then return end
    local target,cost,_,_,bank=A.AwardTarget(A.Active(),drop)
    if not target or drop.pending then return end
    for _, other in ipairs(A.Active().drops) do
        if other.pending then return A.Message("Egy másik átadás visszaigazolásra vár.") end
    end
    bank=bank or A.Bank(target)
    if cost>0 and (A.BankBalance(bank) or 0)<cost then return A.Message("Az officer note szerint nincs elég DKP a kiosztáshoz.") end
    if A.sim then return A.Commit(drop) end
    if automatic then
        local zone,instanceType=GetInstanceInfo()
        local expected=A.Active().name=="ICC" and "Icecrown Citadel" or A.Active().name=="RS" and "The Ruby Sanctum"
        local actual=A.Difficulties[GetRaidDifficulty()]
        if not expected or zone~=expected or instanceType~="raid" or actual~=A.Active().difficulty or
            not drop.reserve or drop.reserve.boss=="" or drop.reserve.boss~=drop.source then
            return A.Message("A foglalt loot kézi megerősítésre vár · raid, boss és nehézség ellenőrzése.")
        end
    end
    local index,err=masterSlot(drop,target)
    if not index then return A.Message(err) end
    drop.pending={target=target, bank=bank,time=clock()}
    local ok=pcall(GiveMasterLoot,drop.slot,index)
    if not ok then drop.pending=nil;return A.Message("A kliens elutasította a Master Loot műveletet.") end
    if A.Refresh then A.Refresh() end
    return true
end
A.MasterLootSlot=masterSlot

local function isAuthority(sender)
    return A.Name(sender)~="" and A.Name(sender)==A.Name(A.Authority())
end

local function isRaidHost(sender)
    if A.session and A.session.roles then return A.TrustedRolePeer and A.TrustedRolePeer(sender,'lm') end
    local peer=A.GetRoster()[A.Name(sender)]
    if not peer then return end
    if A.session and A.session.active and A.Name(A.session.host)~=A.Name(sender) then return end
    if A.Authority() and A.IsGuildMember(sender) then return isAuthority(sender) end
    return isAuthority(sender)
end

local function saveState(data,sender)
    if data.protocol==3 and (not A.session or not A.session.roles or A.session.id~=data.id) then return end
    if not isRaidHost(sender) or type(data.id)~="string" then return end
    local session=A.session
    if session and session.id==data.id and data.revision<(session.protocol==3 and (session.lootRevision or 0) or session.revision or 0) then return end
    if not session or session.id~=data.id then
        session=A.Session(data.id,sender,data.name,data.difficulty,A.GetRoster())
        A.session=session
        A.reply,A.pending,A.autoAttempt=nil,nil,nil
    end
    session.received=clock()
    session.active=data.active
    session.revision=math.max(session.revision or 0,data.revision)
    if A.Number(data.serial,0,1000000000) then session.serial=math.max(session.serial or 0,data.serial)end
    if session.protocol==3 then session.lootRevision=data.revision end
    if (data.drops or data.drop) and A.InvalidateFinanceBlockers then A.InvalidateFinanceBlockers() end
    if data.drops then session.drops=data.drops end
    if data.loot then
        session.visibleLoot={}
        for _, entry in ipairs(data.loot) do session.visibleLoot[entry.id]=entry end
    end
    if data.drop then
        local replaced
        for i, row in ipairs(session.drops) do
            if row.id==data.drop.id then session.drops[i]=data.drop;replaced=true;break end
        end
        if not replaced then session.drops[#session.drops+1]=data.drop end
    end
    if session.protocol==3 and A.ReconcileProjectedLoot then A.ReconcileProjectedLoot(session) end
    session.round=data.round or nil
    if session.round then
        session.round.ends=not session.round.paused and not session.round.preparing and not (session.round.phase=="OPEN" and session.round.counting==false) and type(session.round.left)=="number" and clock()+session.round.left or nil
        session.round.prepEnds=session.round.preparing and not session.round.paused and clock()+(session.round.prepLeft or 0) or nil
    end
    if session.protocol==3 then A.UpdateProvisionalWins(session)
    elseif session.round and session.round.phase=='AWARD' and type(session.round.winner)=='table' then
        A.RecordBidWin(session.round.drop,session.round.item,session.round.winner.character)
    end
    if session.active and session.round and session.balanceRound~=session.round.id and clock()-(lastRequest.live or -20)>3 then
        lastRequest.live=clock()
        session.balanceRound=session.round.id
        transmit("MY",session.id,"WHISPER",sender)
    end
    if session.round and A.RevealRound then A.RevealRound() end
    if session.round and not A.FindDrop(session,session.round.drop) then
        if not session.missingDropAt or clock()-session.missingDropAt>=3 then
            session.missingDropAttempts=(session.missingDropAttempts or 0)+1
            if session.missingDropAttempts<=3 then session.missingDropAt=clock();A.RequestState() end
        end
    else session.missingDropAt=nil;session.missingDropAttempts=nil end
    if A.ObserveResultAuthorization then A.ObserveResultAuthorization(session) end
    if A.Refresh then A.Refresh() end
end

local function receive(_, payload, channel, sender, checked,prepared,marker)
    if A.sim or A.Name(sender)==A.Name(player()) or not A.book then return end
    if not checked and not A.CommPreflight(payload) then return end
    A.CommDiagnostics.parsed=A.CommDiagnostics.parsed+1
    local ok,kind,data
    if marker==decodeMarker and type(prepared)=="table"then ok,kind,data=prepared[1],prepared[2],prepared[3]
    else ok,kind,data=A.serializer:Deserialize(payload)end
    if not ok or type(kind)~="string" then return end
    if kind=='BID' and A.session and A.session.protocol==3 then return end
    if A.HandleRoleProtocol and A.HandleRoleProtocol(kind,data,channel,sender) then return end
    if kind=="FIND" and A.IsHost() and A.GetRoster()[A.Name(sender)] then
        local key="FIND:"..A.Name(sender)
        if clock()-(lastRequest[key] or -30)<2 then return end
        lastRequest[key]=clock()
        A.book.addonPeers[A.Name(sender)]=true
        A.Publish(nil,sender,true)
        A.PublishBalance(sender)
        local round=A.session.round
        if round then
            local bank=A.RoundParticipantKey(round,sender,A.Bank(sender))
            transmit("ACK",{round=round.id,ok=true,revision=A.session.revision,passed=round.passed[bank],
                own=round.bids[bank] and round.bids[bank].amount},"WHISPER",sender)
        end
    elseif kind=="MY" and (A.IsHost() or A.IsRL and A.IsRL()) and data==A.session.id and A.GetRoster()[A.Name(sender)] then
        A.book.addonPeers[A.Name(sender)]=true
        A.PublishBalance(sender)
    elseif kind=="SYNC" and type(data)=="table" and channel=="WHISPER" then
        local key="SYNC:"..A.Name(sender)
        if clock()-(lastRequest[key] or -30)<0.8 then return end
        lastRequest[key]=clock()
        shareHistory(sender,data)
    elseif kind=="BID" and channel=="WHISPER" and type(data)=="table" and A.IsHost() then
        local session=A.session
        if session.id==data.session and session.round and session.round.id==data.round and
            A.GetRoster()[A.Name(sender)] and (data.kind=="BID" or data.kind=="PASS" or data.kind=="ALLIN") then
            A.SubmitHost(sender,data.kind,data.amount,data.auto and "auto" or "addon",data.request)
        end
    elseif type(data)=="table" then
        local guildSource=isAuthority(sender)
        local liveSource=A.session and A.Name(A.session.host)==A.Name(sender) and isRaidHost(sender)
        if kind=="STATE" and A.Number(data.revision,0,100000000) and (channel=="WHISPER" or channel==distribution()) then saveState(data,sender)
        elseif kind=="ACK" and liveSource and channel=="WHISPER" and A.session.round and data.round==A.session.round.id then
            if data.request and A.pending and data.request~=A.pending.id then return end
            if A.reply and A.reply.round==data.round and data.revision<(A.reply.revision or 0) then return end
            A.reply,A.pending=data,nil
            if not data.ok and data.error then A.Message(data.error) elseif A.Refresh then A.Refresh() end
        elseif kind=="BALANCE" and liveSource and channel=="WHISPER" and data.session==A.session.id then
            A.session.private=A.session.private or {}
            local v=A.session.private
            if not v.revision or data.revision>=v.revision then
                v.bank,v.balance,v.spent,v.revision=data.bank,data.balance,data.spent,data.revision
            end
        elseif kind=="AWARD" then
            if channel=="GUILD" and guildSource then
                rememberLoot(data)
                pendingHistory.at=clock()+2
            elseif channel==distribution() and liveSource and data.session==A.session.id then
                if type(data.id)=='string' and data.id:match(':AWARD$') then A.RecordBidWin(data.id:gsub(':AWARD$',''),data.item,data.character) end
                A.session.visibleLoot=A.session.visibleLoot or {}
                A.session.visibleLoot[data.id]=data
            end
            if A.Refresh then A.Refresh() end
        elseif guildSource and (kind=="HISTORY" or kind=="PERSONAL") and channel=="WHISPER" then
            applyHistory(kind,data)
        end
    end
end

local function escapePattern(text)
    return (text:gsub("([^%w])","%%%1"))
end

local function localized(format, text)
    if not format then return end
    local pattern, fields, cursor = {},{},1
    while true do
        local first,last,position,kind=format:find("%%(%d*)%$?([sd])",cursor)
        if not first then break end
        pattern[#pattern+1]=escapePattern(format:sub(cursor,first-1))
        pattern[#pattern+1]=kind=="d" and "(%d+)" or "(.-)"
        fields[#fields+1]=tonumber(position) or (#fields+1)
        cursor=last+1
    end
    pattern[#pattern+1]=escapePattern(format:sub(cursor))
    local captures={text:match("^"..table.concat(pattern).."$")}
    if not captures[1] then return end
    local result={}
    for index,value in ipairs(captures) do result[fields[index]]=value end
    return unpack(result)
end

A.ParseLocalizedMessage=localized
function A.ParseRoll(text)
    local name,amount,low,high=localized(RANDOM_ROLL_RESULT or "%s rolls %d (%d-%d)",text)
    if tonumber(low)==1 and tonumber(high)==100 then return name,tonumber(amount) end
end

local function captureLoot()
    if not A.IsHost() or A.sim or not A.lootWindow then return end
    if A.Active().protocol==3 and A.CaptureEpicLoot then return A.CaptureEpicLoot() end
    local window=A.lootWindow
    local counts={}
    for slot=1,GetNumLootItems() do
        local link=GetLootSlotLink(slot)
        local item=A.ItemID(link)
        if item then
            counts[item]=(counts[item] or 0)+1
            if not window.slots[slot] then
                local session=A.Active()
                local occurrence=window.guid and window.guid.."/"..item.."/"..counts[item]
                local drop
                for _, candidate in ipairs(session.drops) do
                    if candidate.status~="AWARDED" and occurrence and candidate.occurrence==occurrence then
                        drop=candidate;break
                    end
                end
                if drop then
                    drop.slot,drop.window=slot,window.id
                else
                    drop=A.NewDrop(link,window.boss,slot,window.id,window.boss)
                    if drop then drop.occurrence=occurrence end
                end
                if drop then window.slots[slot]=drop end
            end
        end
    end
end
A.CaptureLMLoot=captureLoot

local function lootConfirmation(text)
    local name,item,quantity
    if LOOT_ITEM_MULTIPLE then name,item,quantity=localized(LOOT_ITEM_MULTIPLE,text) end
    if not name then name,item=localized(LOOT_ITEM or "%s receives loot: %s.",text) end
    if not name then
        if LOOT_ITEM_SELF_MULTIPLE then item,quantity=localized(LOOT_ITEM_SELF_MULTIPLE,text) end
        if not item then item=localized(LOOT_ITEM_SELF or "You receive loot: %s.",text) end
        name=player()
    end
    local session=A.Active()
    local id=A.ItemID(item)
    if not id or not A.IsHost() then return end
    if session.protocol==3 and A.ObserveEpicReceipt then return A.ObserveEpicReceipt(id,name,text,tonumber(quantity) or 1) end
    if A.ConfirmLMCustody and A.ConfirmLMCustody(id,name) then return end
    for _, drop in ipairs(session.drops) do
        if drop.pending and drop.item==id and A.Name(name)==A.Name(drop.pending.target) then
            A.Commit(drop)
            return
        end
    end
end

local function prepare()
    local db=ElvUI_MortoizeGuildDKPDB
    local key=(GetRealmName() or "").."/"..(GetGuildInfo("player") or "")
    if A.key==key then return end
    A.key,A.session,A.reply,A.pending,A.autoAttempt,A.legacy=key,nil,nil,nil,nil,nil
    A.provisionalBidWins=nil
    db.guilds[key]=db.guilds[key] or A.Book()
    A.book=db.guilds[key]
    if not A.book.officerNotes then
        A.book.balance,A.book.banks={},{}
        A.book.officerNotes=true
    end
    A.book.addonPeers={}
    A.book.roleBalances={};A.book.financeSnapshotAt=nil
end

local function restore()
    if not A.session and A.CanHost() and A.book.live and A.book.live.active and
        A.Name(A.book.live.host)==A.Name(player()) then
        local roster=A.GetRoster()
        local sameGroup=false
        for name in pairs(roster) do
            if name~=A.Name(player()) and A.book.live.roster[name] then sameGroup=true;break end
        end
        if not sameGroup then return end
        A.session=A.book.live
        A.session.roster=roster
        if A.session.round and A.session.round.phase~="AWARD" then
            if A.session.round.ends then A.session.round.ends=clock()+15 end
        end
        A.Touch(A.session)
        A.Publish(nil,nil,true)
    end
end

local function tick()
    if not A.book then return end
    if A.LMTick then A.LMTick() end
    if A.RewardTick then A.RewardTick() end
    if A.FinanceTick and clock()-lastFinance>=0.3 then lastFinance=clock();A.FinanceTick() end
    if A.RoleProtocolTick then A.RoleProtocolTick() end
    if A.AuctionWorkflowTick then A.AuctionWorkflowTick() end
    if A.RaidLifecycleTick then A.RaidLifecycleTick() end
    if A.ProfileTick then A.ProfileTick() end
    if A.ConfigTransferTick then A.ConfigTransferTick() end
    local now=clock()
    if A.lootWindow and A.lootWindow.dragAt and now>=A.lootWindow.dragAt then
        A.lootWindow.dragAt=nil
        if A.InstallLootDrag then A.InstallLootDrag() end
    end
    local session=A.Active()
    if A.legacy and A.legacy.round.ends and now>=A.legacy.round.ends and
        not (A.legacy.round.peerQueue and A.legacy.round.peerQueue[1]) and not A.legacy.round.unknownAllIn then A.legacy.round.phase="CLOSED" end
    A.BidderTick()
    if session and session.active then
        local round=session.round
        if A.IsHost() then
            if round and round.phase~="AWARD" and round.ends and now>=round.ends then A.Finish() end
            if session.nextChat and now>=session.nextChat and round and round.mode=="DKP" and round.phase=="OPEN" then
                local leader=A.BidRows(round)[1]
                chat("Ár: "..(leader and leader.amount or 0).." DKP · következő: "..A.NextBid(round,leader).." · "..(round.ends and math.max(0,math.ceil(round.ends-now)).." mp" or "LM számlálóra vár"))
                session.nextChat=nil
            end
        end

    end
    if not A.sim and pendingHistory.at and now>=pendingHistory.at then
        pendingHistory.at=nil
        A.RequestHistory()
    end
    if A.sim and A.SimTick then A.SimTick(now) end
    if now-lastPulse>=12 then
        lastPulse=now
        if not A.sim and grouped() then
            if A.IsHost() and session.active then A.Publish()
            elseif not session or not session.active or now-(session.received or 0)>20 then
                transmit("FIND",true,distribution())
            end
        end
    end
    if now-lastRefresh>=0.4 then
        lastRefresh=now
        if A.Refresh then A.Refresh() end
    end
end

function M:Initialize()
    ElvUI_MortoizeGuildDKPDB=ElvUI_MortoizeGuildDKPDB or {guilds={},characters={}}
    local db=ElvUI_MortoizeGuildDKPDB
    local key=(GetRealmName() or "").."/"..player()
    db.characters[key]=db.characters[key] or {settings=A.Settings(),positions={}}
    A.saved=db.characters[key]
    A.settings=A.saved.settings
    A.InitializeBidderSettings(A.settings)
    A.comm=LibStub("AceComm-3.0",true)
    A.serializer=LibStub("AceSerializer-3.0",true)
    if A.comm and A.serializer then
        if A.InitializeConfigTransfer then A.InitializeConfigTransfer()end
        A.RegisterBoundedComm(receive,A.NewCommDecodeFactory(A.serializer,decodeMarker))
    else A.comm=nil end
    A.InitializeUI(addon)
    prepare()
    A.SubscribeInspect()
    local frame=CreateFrame("Frame")
    for _, event in ipairs({"PLAYER_ENTERING_WORLD","GUILD_ROSTER_UPDATE","PLAYER_GUILD_UPDATE","RAID_ROSTER_UPDATE",
        "PARTY_MEMBERS_CHANGED","LOOT_OPENED","LOOT_SLOT_CHANGED","LOOT_CLOSED","UPDATE_MASTER_LOOT_LIST","CHAT_MSG_LOOT","CHAT_MSG_SYSTEM",
        "CHAT_MSG_RAID","CHAT_MSG_RAID_LEADER","CHAT_MSG_RAID_WARNING","CHAT_MSG_PARTY","CHAT_MSG_PARTY_LEADER","CHAT_MSG_WHISPER","CHAT_MSG_GUILD"}) do frame:RegisterEvent(event) end
    frame:SetScript("OnEvent",function(_,event,...)
        if A.sim then return end
        if event=="PLAYER_ENTERING_WORLD" or event=="GUILD_ROSTER_UPDATE" or event=="PLAYER_GUILD_UPDATE" then
            prepare()
            if A.RestoreModernSession then A.RestoreModernSession() end
            restore()
            if event=="GUILD_ROSTER_UPDATE" and A.IsHost() then
                for _,drop in ipairs(A.session.drops) do
                    if drop.pending and drop.pending.received then A.Commit(drop,true) end
                end
            end
            if event=="PLAYER_ENTERING_WORLD" and inGuild() then GuildRoster() end
            if event~="GUILD_ROSTER_UPDATE" or not lastRequest.history then
                lastRequest.history=clock()
                pendingHistory.at=clock()+2
            end
        elseif event=="RAID_ROSTER_UPDATE" or event=="PARTY_MEMBERS_CHANGED" then
            if A.legacy and (GetNumRaidMembers()==0 or not A.GetRoster()[A.Name(A.legacy.host)]) then A.legacy=nil;A.roundAuto=nil end
            if not grouped() then A.session=nil
            elseif A.IsHost() then A.session.roster=A.GetRoster()
            elseif A.session and not A.GetRoster()[A.Name(A.session.host)] then A.session=nil;transmit("FIND",true,distribution())
            elseif grouped() then transmit("FIND",true,distribution())
            end
            restore()
        elseif event=="LOOT_OPENED" then
            A.windowSerial=(A.windowSerial or 0)+1
            local dead=UnitIsDead("target")
            A.lootWindow={id=time()..":"..clock()..":"..A.windowSerial,slots={},dragAt=clock()+0.15,
                guid=dead and UnitGUID("target"),boss=dead and UnitName("target")}
            captureLoot()
            if A.InstallLootDrag then A.InstallLootDrag() end
        elseif event=="LOOT_SLOT_CHANGED" then captureLoot()
        elseif event=="UPDATE_MASTER_LOOT_LIST" and A.IsHost() and A.lootWindow then
            for _, drop in pairs(A.lootWindow.slots) do
                if drop.status=="RESERVED" and drop.reserve.auto and not drop.pending and drop.source and (not A.session.lm or A.LMImmediate(drop)) then A.Transfer(drop,true) end
            end
        elseif event=="LOOT_CLOSED" then A.lootWindow=nil
        elseif event=="CHAT_MSG_LOOT" then lootConfirmation(...)
        elseif event=="CHAT_MSG_SYSTEM" then
            local message=...
            local name,amount=A.ParseRoll(message)
            if name then
                if A.Name(name)==A.Name(A.Viewer()) and A.CanPlayerRoll() then A.MarkPlayerRoll() end
                if A.IsHost() then A.SubmitHost(name,"ROLL",amount,"WoW /roll") end
            end
        elseif event=="CHAT_MSG_WHISPER" then if (A.whisperProvider or not A.HandleQuery(event,...)) and not A.ObserveBidderBalance(...) then A.LegacyReject(...) end
        elseif event=="CHAT_MSG_GUILD" then A.HandleQuery(event,...)
        elseif event=="CHAT_MSG_RAID" or event=="CHAT_MSG_RAID_LEADER" or event=="CHAT_MSG_RAID_WARNING" or
            event=="CHAT_MSG_PARTY" or event=="CHAT_MSG_PARTY_LEADER" then
            local message,sender=...
            if event:find("RAID",1,true) and A.ObserveLegacy(message,sender) then return end
            if not A.IsHost() or event=="CHAT_MSG_RAID_WARNING" then return end
            if A.session.protocol==3 and event~='CHAT_MSG_RAID' and event~='CHAT_MSG_RAID_LEADER' then return end
            message=A.Trim(message):lower()
            if message=="pass" or message=="-" then A.SubmitHost(sender,"PASS",nil,"chat")
            elseif message=="allin" or message=="all in" then A.SubmitHost(sender,"ALLIN",nil,"chat")
            elseif message:match("^%d+$") then A.SubmitHost(sender,"BID",tonumber(message),"chat") end
        end
    end)
    frame:SetScript("OnUpdate",tick)
end

E:RegisterModule(M:GetName(),function() M:Initialize() end)
