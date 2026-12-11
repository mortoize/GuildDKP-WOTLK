local _, A = ...

local function allowed(api)
    if type(api)~="function" then return false end
    local ok, value=pcall(api)
    return ok and (value==true or value==1)
end

function A.OfficerEditable()
    return allowed(CanEditOfficerNote)
end
function A.SubmitOfficerNote(index,bank,before,after)
    local name,_,_,_,_,_,_,raw=GetGuildRosterInfo(index)
    if A.Name(name)~=A.Name(bank)or raw~=before or not A.OfficerEditable()then return false,'CONFLICT'end
    local observer=GRM335 and GRM335.Profile
    if observer and observer.BeginNativeNoteWrite then pcall(observer.BeginNativeNoteWrite,'officer',bank,before,after,'GuildDKP')end
    local ok,err=pcall(GuildRosterSetOfficerNote,index,after)
    if observer and observer.EndNativeNoteWrite then pcall(observer.EndNativeNoteWrite)end
    if ok and observer and observer.RecordNativeNoteWrite then
        pcall(observer.RecordNativeNoteWrite,'officer',index,after,'GuildDKP',before,bank)
    end
    return ok,err
end

function A.OfficerFields(note)
    local head,net,tail,gross = (note or ""):match("^(%s*[Nn]%s*:%s*)(%-?%d+)(%s+[Bb]%s*:%s*(%-?%d+)%s*[Gg]?%s*)$")
    if net and gross then return tonumber(net),tonumber(gross),head,tail end
end

function A.OfficerRow(character)
    local key=A.Name(character)
    if key=="" then return end
    for i=1,GetNumGuildMembers(true) do
        local name,_,_,_,_,_,_,note=GetGuildRosterInfo(i)
        if A.Name(name)==key then return {index=i,name=name,raw=note or ""} end
    end
end

function A.OfficerBalance(character)
    local key=A.Name(character)
    local owner=A.OfficerRow(key)
    local seen={}
    while owner do
        local bank=A.Name(owner.name)
        if seen[bank] then return end
        seen[bank]=true
        local balance=A.OfficerFields(owner.raw)
        if balance then return balance,bank end
        local note=A.Trim(owner.raw)
        local alias=note:match("^([%a]+)$") or
            note:match("^[Mm][Aa][Ii][Nn]%s*:%s*([%a]+)$") or note:match("^[Aa][Ll][Tt]%s*:%s*([%a]+)$")
        if not alias or A.Name(alias)==bank then break end
        owner=A.OfficerRow(alias)
        if not owner then return end
    end
    if owner and A.Trim(owner.raw)~="" then return end
    local person=A.Person and A.Person(character)
    local main=person and person.mainKey
    local row=main and A.OfficerRow(main)
    local balance=row and A.OfficerFields(row.raw)
    if balance then return balance,A.Name(row.name) end
end

function A.OfficerDebit(bank,cost,pending,retry)
    local row=A.OfficerRow(bank)
    if not row then return nil,"A DKP-bank officer note-ja nem olvasható." end
    local note=pending.note
    if note and row.raw==note.after then return A.OfficerFields(row.raw) end
    if note and row.raw~=note.before then
        return nil,"Az officer note időközben megváltozott. A levonás ellenőrzésre vár."
    end
    if note and (not retry or time()-note.sent<8) then return nil,"Az officer note visszaigazolására vár." end
    if not A.OfficerEditable() then return nil,"Az officer note írásához nincs jogosultság." end
    local balance,_,head,tail=A.OfficerFields(row.raw)
    if not balance or balance<cost then return nil,"Az officer note-ban nincs elég érvényes DKP." end
    local after=head..(balance-cost)..tail
    local name,_,_,_,_,_,_,current=GetGuildRosterInfo(row.index)
    if A.Name(name)~=A.Name(row.name) or current~=row.raw or #after>31 then
        return nil,"A guildlista megváltozott. Ellenőrizd újra a levonást."
    end
    if A.InvalidateFinanceBlockers then A.InvalidateFinanceBlockers() end
    pending.note={before=row.raw,after=after,sent=time()}
    local ok=A.SubmitOfficerNote(row.index,bank,row.raw,after)
    if not ok then pending.note=nil;return nil,"A kliens elutasította az officer note módosítását." end
    if GuildRoster then GuildRoster() end
    row=A.OfficerRow(bank)
    if row and row.raw==after then return balance-cost end
    return nil,"Az officer note visszaigazolására vár."
end
