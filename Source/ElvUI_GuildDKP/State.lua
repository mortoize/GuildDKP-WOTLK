local _, A = ...
A.title = "|cff76b8e7Mortoize's|r |cffd7b56dGuildDKP|r"
A.version = "0.16.1"

function A.Number(value, minimum, maximum)
    local n = tonumber(value)
    if n and n == math.floor(n) and n >= (minimum or 0) and n <= (maximum or 1000000) then return n end
end

function A.ItemID(value)
    if type(value) == "string" then value = value:match("item:(%d+)") or value:match("^%s*(%d+)%s*$") end
    return A.Number(value, 1, 10000000)
end

function A.Trim(value)
    return tostring(value or ""):match("^%s*(.-)%s*$")
end

function A.Name(value)
    if type(value) ~= "string" then return "" end
    return (value:match("^([^%s%-]+)") or ""):lower()
end

function A.Copy(value)
    if type(value) ~= "table" then return value end
    local result = {}
    for key, entry in pairs(value) do result[key] = A.Copy(entry) end
    return result
end

function A.Book()
    return {balance={}, events={}, loot={}, seen={}, banks={}, readers={}, viewer={}, revision=0, lootSerial=0}
end

function A.Settings()
    return {
        opening=10, step=10, seconds=25, defaultMode="DKP", defaultSpec="MS", autoMode="OFF", autoMax=100, autoStep=10, autoRaidCap=0,
        autoMS=true, autoOS=false, catalog="Merfin", wishlist={}, ignore={}, lists={},
        raidRules={}, categoryRules={}, itemRules={}, reserves={}, showAll=false,
        bidder={MS={min=10,max=100,step=10},OS={min=10,max=100,step=10}},
        tiers={[7]=true,[8]=true,[9]=true,[10]=true},osProfile="NONE",
    }
end

function A.Session(id, owner, name, difficulty, roster)
    return {id=id, host=owner, name=name, difficulty=difficulty, roster=roster or {}, drops={},
        revision=0, serial=0, announced={}, active=true}
end

function A.Touch(session)
    session.revision = session.revision + 1
end

function A.RaidKey(session)
    return (session.name or "") .. "/" .. (session.difficulty or "")
end

function A.ItemKey(session, item)
    return A.RaidKey(session) .. "/" .. item
end

function A.Price(settings, session, drop)
    local rule = {opening=settings.opening, step=settings.step, seconds=settings.seconds,maximum=settings.maximum or 0}
    local function apply(override)
        for k, v in pairs(override or {}) do
            if rule[k] then rule[k] = v end
        end
    end
    apply(settings.raidRules[A.RaidKey(session)])
    apply(settings.categoryRules[A.RaidKey(session).."/"..(drop.category or "")])
    apply(settings.itemRules[A.ItemKey(session, drop.item)])
    return rule
end

function A.Drop(session, item, label, boss, category, slot, window, source)
    session.serial = session.serial + 1
    local drop = {id=session.id..":D"..session.serial, item=item, label=label, boss=boss,
        category=category, slot=slot, window=window, source=source, status="WAIT"}
    session.drops[#session.drops+1] = drop
    A.Touch(session)
    return drop
end

function A.FindDrop(session, id)
    for _, drop in ipairs(session and session.drops or {}) do
        if drop.id == id then return drop end
    end
end

function A.ReserveDrop(settings, session, drop)
    if drop.status ~= "WAIT" then return end
    local reserve
    if A.MatchLMReserve then reserve=A.MatchLMReserve(settings,session,drop) else reserve=settings.reserves[A.ItemKey(session, drop.item)] end
    if not reserve or reserve.boss and reserve.boss ~= "" and reserve.boss ~= drop.boss then return end
    for _, previous in ipairs(session.drops) do
        if not reserve.repeatable and previous ~= drop and previous.item == drop.item and previous.reserve then return end
    end
    drop.reserve = A.Copy(reserve)
    drop.status = "RESERVED"
    A.Touch(session)
    return drop.reserve
end

function A.StartRound(session, drop, mode, spec, price, now)
    if A.IsCurrencyItem and A.IsCurrencyItem(drop.item)then return nil,"Az Emblem és a currency nem licitálható."end
    if session.round or drop.status ~= "WAIT" then return nil, "Már van futó kör vagy a loot nem indítható." end
    if mode ~= "DKP" and mode ~= "ROLL" or spec ~= "MS" and spec ~= "OS" then return nil, "Érvénytelen licitkör." end
    local opening,step=mode=='ROLL'and 0 or A.Number(price.opening,1),mode=='ROLL'and 0 or A.Number(price.step,1)
    local seconds=A.Number(price.seconds,5,300)
    local maximum=mode=='ROLL'and 0 or A.Number(price.maximum or 0,0)
    if not opening or not step or not seconds or not maximum or maximum>0 and maximum<opening then return nil, "Érvénytelen kezdőár, lépcső vagy idő." end
    session.serial = session.serial + 1
    session.round = {id=session.id..":R"..session.serial, drop=drop.id, item=drop.item,
        mode=mode, spec=spec, phase="OPEN", opening=opening, step=step,
        seconds=seconds, maximum=maximum, counting=price.manualCountdown~=true, ends=price.manualCountdown and nil or now+seconds, bids={}, passed={}, tie={}}
    if price.manualCountdown then session.round.ends=nil end
    drop.status = "OPEN"
    A.Touch(session)
    return session.round
end

function A.BidRows(round)
    local rows = {}
    for _, bid in pairs(round and round.bids or {}) do rows[#rows+1] = bid end
    table.sort(rows, function(l, r)
        if l.amount ~= r.amount then return l.amount > r.amount end
        return l.character < r.character
    end)
    return rows
end

function A.NextBid(round, leader)
    return leader and leader.amount + round.step or round.opening
end

function A.RoundParticipantKey(round,character,bank)
 if round and round.modern and round.mode=='ROLL'then return A.Name(character)end
 return A.Name(bank or A.Bank(character))
end
function A.Submit(session, book, character, bank, kind, amount, channel, now)
    local round = session.round
    if not round or round.ends and now >= round.ends or not session.roster[A.Name(character)] then return nil, "A kör lezárult vagy a karakter nincs a raidben." end
    local key = A.RoundParticipantKey(round,character,bank)
    if round.phase == "TIE" then
        local tied = round.tie[key]
        amount = A.Number(amount,1,100)
        if kind ~= "ROLL" or not amount or not tied or A.Name(tied.character) ~= A.Name(character) or tied.roll then
            return nil, "Ebben a döntőben nem érvényes a dobás."
        end
        tied.roll = amount
    elseif round.phase ~= "OPEN" then
        return nil, "A kör lezárult."
    elseif round.passed[key] then
        return nil, "Ebben a körben már passzoltál."
    elseif round.bids[key] and A.Name(round.bids[key].character) ~= A.Name(character) then
        return nil, "Erről a DKP-bankról egy másik karakter már részt vesz."
    elseif kind == "PASS" then
        round.passed[key] = true
        round.bids[key] = nil
    elseif round.mode == "DKP" and (kind == "BID" or kind == "ALLIN") then
        local balance = book.balance[key] or 0
        amount = kind == "ALLIN" and balance or A.Number(amount,1)
        local leader = A.BidRows(round)[1]
        if not amount or amount < A.NextBid(round,leader) then return nil, "Következő érvényes ajánlat: "..A.NextBid(round,leader).." DKP." end
        if round.maximum and round.maximum>0 and amount>round.maximum then return nil,"A raid licitplafonja: "..round.maximum.." DKP." end
        if amount > balance then return nil, "Elérhető DKP: "..balance.."." end
        round.bids[key] = {character=character, bank=key, amount=amount, channel=channel}
        if round.ends then round.ends = math.max(round.ends,now+5) end
    elseif round.mode == "ROLL" and kind == "ROLL" then
        amount = A.Number(amount,1,100)
        if not amount or round.bids[key] then return nil, "Karakterenként vagy közös bankonként egy 1–100 dobás érvényes." end
        round.bids[key] = {character=character, bank=A.Name(bank),participant=round.modern and key or nil, amount=amount, channel="WoW /roll"}
    else
        return nil, "A művelet ebben a körben nem használható."
    end
    A.Touch(session)
    return true
end

function A.CloseRound(session, now)
    local round = session.round
    if not round or round.phase == "AWARD" then return end
    local drop = A.FindDrop(session,round.drop)
    local rows = A.BidRows(round)
    local tied = {}
    if round.phase == "TIE" then
        local best = 0
        for _, bid in pairs(round.tie) do best = math.max(best,bid.roll or 0) end
        for _, bid in pairs(round.tie) do
            if bid.roll == best then tied[#tied+1] = bid end
        end
    elseif rows[1] then
        for _, bid in ipairs(rows) do
            if bid.amount == rows[1].amount then tied[#tied+1] = bid end
        end
    end
    if #tied > 1 then
        round.tie = {}
        for _, bid in ipairs(tied) do
            local copy = A.Copy(bid)
            copy.roll = nil
            round.tie[copy.participant or copy.bank] = copy
        end
        round.tieGeneration=(round.tieGeneration or 0)+1
        round.rolled=nil
        round.phase, round.ends = "TIE", now+20
    elseif #tied == 1 then
        round.winner = tied[1]
        round.phase, drop.status = "AWARD", "WON"
    else
        drop.status, session.round = "WAIT", nil
    end
    A.Touch(session)
    return round
end

function A.CancelRound(session)
    if not session.round or session.round.phase == "AWARD" then return end
    A.FindDrop(session,session.round.drop).status = "WAIT"
    session.round = nil
    A.Touch(session)
    return true
end

function A.Adjust(book, id, bank, delta, reason, actor, stamp, extra, confirmedBalance)
    bank = A.Name(bank)
    if book.seen[id] then return nil, "A bejegyzés már létezik." end
    local balance = confirmedBalance or (book.balance[bank] or 0)+delta
    if bank == "" or not A.Number(delta,-1000000000,1000000000) or balance < 0 and confirmedBalance==nil and not (extra and (extra.kind=='PENALTY' or extra.kind=='COMPENSATE')) then
        return nil, "Érvénytelen összeg vagy bankegyenleg."
    end
    local entry = {id=id, bank=bank, delta=delta, reason=reason, actor=actor, stamp=stamp}
    for k, v in pairs(extra or {}) do entry[k] = v end
    book.revision = book.revision + 1
    entry.seq = book.revision
    book.seen[id] = true
    if confirmedBalance==nil then book.balance[bank] = balance end
    book.events[#book.events+1] = entry
    if confirmedBalance~=nil and A.QueueFinanceAnnouncement then A.QueueFinanceAnnouncement(book,entry)end
    return entry
end

function A.AwardTarget(session, drop)
    if drop.status == "RESERVED" then
        return drop.reserve.character, drop.reserve.cost, "FOGLALT", ""
    end
    local round = session.round
    if drop.status == "WON" and round and round.drop == drop.id and round.winner then
        return round.winner.character, round.mode == "DKP" and round.winner.amount or 0,
            round.mode, round.spec, round.winner.bank
    end
end

function A.RecordAward(session, book, drop, bank, actor, stamp, confirmedBalance)
    local ownerID=drop.raidSession or session.id
    local owner=book.raids and book.raids[ownerID] or session
    local character, cost, mode, spec, acceptedBank = A.AwardTarget(session,drop)
    if not character then return nil, "Ehhez a tárgyhoz nincs megerősíthető átvevő." end
    bank = acceptedBank or A.Name(bank)
    local id = drop.id..":AWARD"
    if book.seen[id] then return nil, "Ez a kiosztás már szerepel a naplóban." end
    local debit
    if cost > 0 then
        local err
        if book.seen[id..':DKP'] then
            for _,row in ipairs(book.events) do if row.id==id..':DKP' and row.bank==bank and row.delta==-cost then debit=row;break end end
        else debit,err = A.Adjust(book,id..":DKP",bank,-cost,drop.label,actor,stamp,{loot=id, raid=ownerID,auctionSession=session.id, reserveNote=drop.reserve and drop.reserve.note or nil,
         grossDelta=0,beforeN=drop.pending and drop.pending.beforeN,beforeB=drop.pending and drop.pending.beforeB,afterN=confirmedBalance,afterB=drop.pending and drop.pending.afterB},confirmedBalance) end
        if not debit then return nil, err end
    end
    book.lootSerial = book.lootSerial + 1
    local entry = {id=id, seq=book.lootSerial, session=ownerID, raid=owner.name,auctionSession=session.id,
        difficulty=drop.difficulty or session.difficulty, boss=drop.boss, item=drop.item, label=drop.label,
        character=character, bank=bank, cost=cost, spec=spec, mode=mode, stamp=stamp, actor=actor,
        reserveNote=drop.reserve and drop.reserve.note or nil, origin=drop.origin}
    entry.disposition=drop.disposition
    book.loot[#book.loot+1] = entry
    if book.fundReservations and book.fundReservations[drop.id] then book.fundReservations[drop.id].state='ACCOUNTED' end
    book.seen[id] = true
    drop.status, drop.winner, drop.cost = "AWARDED", character, cost
    if session.round and session.round.drop == drop.id then session.round = nil end
    A.Touch(session)
    if owner~=session then A.Touch(owner);local old=A.FindDrop(owner,drop.id);if old and old~=drop then old.status,old.winner,old.cost=drop.status,drop.winner,drop.cost end end
    return entry, debit
end

