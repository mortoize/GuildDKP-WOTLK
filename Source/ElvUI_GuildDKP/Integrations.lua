local _, A = ...
local E = ElvUI[1]

A.Difficulties = {"10 NM", "25 NM", "10 HC", "25 HC"}

-- Original-client currency item IDs, also catalogued by our DataStore_Currencies.
-- These are native receipt history, never auctionable raid equipment or tokens.
local currencyItems={29434,45624,40752,47241,40753,49426,43228,20560,20559,43016,41596,29024,47395,42425,20558,43589,43307,44990,43308,37836}
local currencies={};for _,id in ipairs(currencyItems)do currencies[id]=true end
function A.IsCurrencyItem(value)return currencies[A.ItemID(value)]==true end

function A.Label(item)
    local name, link = GetItemInfo(item)
    return link or name or "item:"..item
end

function A.Category(item)
    if item == 50818 then return "MOUNT" end
    local _,_,_,_,_,kind,_,_,slot = GetItemInfo(item)
    if slot == "INVTYPE_TRINKET" then return "TRINKET" end
    if slot == "INVTYPE_FINGER" or slot == "INVTYPE_NECK" then return "JEWELRY" end
    if slot and (slot:find("WEAPON",1,true) or slot:find("RANGED",1,true)) then return "WEAPON" end
    local gear = E.GearLens and E.GearLens:Item("item:"..item)
    if gear and gear.meta and gear.meta.inv then
        local inv = gear.meta.inv
        if inv == 12 then return "TRINKET" end
        if inv == 11 or inv == 2 then return "JEWELRY" end
        if inv == 13 or inv == 15 or inv == 17 or inv == 21 or inv == 22 or inv == 25 or inv == 26 then return "WEAPON" end
    end
    return kind and "OTHER" or nil
end

local function merfinFavorites()
    local addons = MerfinAtlasLoot and MerfinAtlasLoot.Addons
    return addons and addons.GetAddon and addons:GetAddon("Favourites")
end

function A.Lists(provider)
    local result = {}
    if provider == "Merfin" then
        local fav = merfinFavorites()
        if fav then
            for _, global in ipairs({false,true}) do
                local lists = global and fav:GetGlobaleLists() or fav:GetProfileLists()
                for key, list in pairs(lists or {}) do
                    local id = (global and "G:" or "P:")..tostring(key)
                    result[id] = fav:GetListName(key,global,false) or list.__name or tostring(key)
                end
            end
        end
    elseif AtlasLoot_GetWishLists then
        local ok, lists = pcall(AtlasLoot_GetWishLists)
        for character, own in pairs(ok and lists or {}) do
            for index, list in pairs(own) do result[character..":"..index] = character.." · "..list[1] end
        end
    end
    return result
end

local function contains(provider, list, item)
    if provider == "Merfin" then
        local fav = merfinFavorites()
        local scope, id = list:match("^(%u):(.+)$")
        if not fav or not id then return end
        local rows = fav:GetListByID(id,scope=="G") or fav:GetListByID(tonumber(id),scope=="G")
        return rows and (rows[item] or rows[tostring(item)])
    end
    local character, index = list:match("^(.+):(%d+)$")
    if character and AtlasLootWishList and AtlasLootWishList.Own then
        local lists=AtlasLootWishList.Own[character]
        for _, row in ipairs(lists and lists[tonumber(index)] or {}) do
            if row[2]==item then return true end
        end
    end
end

function A.Watch(settings, item, spec)
    local localRules = settings.wishlist[item]
    if localRules and (localRules[spec] or localRules.ANY) then return localRules[spec] or localRules.ANY end
    local preferred = settings.catalog
    for _, provider in ipairs({preferred,preferred=="Merfin" and "Atlas" or "Merfin"}) do
        local rules = settings.lists[provider]
        for _, scope in ipairs({spec,"ANY"}) do
            local rule = rules and rules[scope]
            if rule and contains(provider,rule.id,item) then return rule end
        end
    end
end

local people = {}
local peopleOrder = {}
local nameViews,nameOrder={},{}
-- Compact, read-only search data. Never retain the copied gear, history,
-- private notes or warnings returned by GRM's person details API.
function A.PersonNames(character)
    local identity,supported=A.CharacterIdentity(character)
    local api=GRM335_API
    local id=identity and identity.personId or api and api.GetPersonIdForCharacter and api.GetPersonIdForCharacter(character)
    local key=id or A.Name(character);local entry=nameViews[key]
    local revision=identity and identity.revision
    if entry and entry.owner==api and entry.revision==revision and entry.untilTime>GetTime()then return entry.view end
    local ok,p
    if id and api and api.GetPersonDetails then ok,p=pcall(api.GetPersonDetails,id)
    elseif not supported then ok,p=pcall(A.Person,character)end
    local view={main=identity and identity.mainKey,names={}}
    if ok and p then
        view.main=view.main or p.mainKey
        local seen={}
        for _,c in ipairs(p.characters or {})do
            local name=c.record and c.record.name or tostring(c.key or ''):match(':([^:]+)$')or c.key
            if name and not seen[A.Name(name)]then seen[A.Name(name)]=true;view.names[#view.names+1]=name end
        end
    end
    if view.main then view.main=A.Name(tostring(view.main):match(':([^:]+)$')or view.main)end
    table.sort(view.names)
    -- Compact scalar aliases cover large guild views without a 512-entry
    -- cyclic eviction cliff. Full person/gear records are never retained here.
    if not nameViews[key]then if #nameOrder>=4096 then nameViews[table.remove(nameOrder,1)]=nil end;nameOrder[#nameOrder+1]=key end
    nameViews[key]={owner=api,revision=revision,untilTime=GetTime()+60,view=view}
    return view
end
function A.Person(character,fresh)
    if A.WatchGRM then A.WatchGRM() end
    local api = GRM335_API
    if not api or not api.GetPersonIdForCharacter then return end
    local id = api.GetPersonIdForCharacter(character)
    if not id then return end
    local cached=people[id]
    if fresh or not cached or cached.untilTime<GetTime() then
        local result=api.GetPersonDetails(id)
        cached={result=result,untilTime=GetTime()+20}
        if not people[id] then
            if #peopleOrder>=64 then people[table.remove(peopleOrder,1)]=nil end
            peopleOrder[#peopleOrder+1]=id
        end
        people[id]=cached
    end
    return cached.result
end

local function normalizedSpec(name)
    return (name or ""):lower():gsub("[^%a]","")
end

local snapshots = {}
local snapshotOrder = {}
function A.ResetIdentityCache()
    people={};peopleOrder={};nameViews={};nameOrder={}
    if A.InvalidateDKPView then A.InvalidateDKPView()end
end
function A.ResetIntegrationCache()
    snapshots={};snapshotOrder={};A.ResetIdentityCache()
end
function A.WatchGRM()
    local grm=GRM335
    if not grm or not grm.On or A.grmCacheOwner==grm then return end
    A.grmCacheOwner=grm
    grm.On("DATA_CHANGED",function()if GRM335==grm then A.ResetIdentityCache() end end)
    grm.On("GUILD_CONTEXT_CHANGED",function()if GRM335==grm then A.ResetIntegrationCache() end end)
end
function A.CharacterIdentity(character)
    A.WatchGRM()
    local api=GRM335_API
    if api and api.GetCharacterIdentity then
        local ok,result=pcall(api.GetCharacterIdentity,character)
        return ok and result or nil,true
    end
    return nil,false
end
function A.IntegrationCacheStats() return #snapshotOrder,#peopleOrder end

function A.TrackSpec(record)
    if not record or not record.activeGroup or not record.gearComplete or not record.talentsComplete then return end
    local name=A.Name(record.name)
    if not snapshots[name] then
        if #snapshotOrder>=64 then snapshots[table.remove(snapshotOrder,1)]=nil end
        snapshotOrder[#snapshotOrder+1]=name
        snapshots[name]={}
    end
    local current=snapshots[name][record.activeGroup]
    if not current or (record.stamp or 0)>=(current.stamp or 0) then snapshots[name][record.activeGroup]=record end
end

function A.SubscribeInspect()
    local inspect=E.InspectData
    if not inspect then return end
    inspect:RegisterCallback(A,function(_,event,guid)
        if event=="PURGED" or event=="ROSTER" then A.ResetIntegrationCache()
        elseif event=="UPDATE" and guid then A.TrackSpec(inspect:GetCharacter(guid)) end
    end)
end

function A.Evaluate(character, itemID, offspec)
    local gl, inspect = E.GearLens, E.InspectData
    if not gl or not gl.Item or not gl.RankMember then return end
    local item = gl:Item("item:"..itemID)
    if not item then return end
    local record,state
    if inspect then record,state=inspect:GetCharacter(character) end
    A.TrackSpec(record)
    local own = A.Name(character)==A.Name(UnitName("player"))
    local context = own and gl.context
    if not offspec then
        if not record and not context then return end
        local row = gl:RankMember(item,{data=record or {}, name=character, self=own, state=record and state or "U"})
        if row then return {good=true,profile=row.p.id,label=(row.p.short or "")..string.format(" %+.1f%%",row.pct or 0), pct=row.pct or 0, state=row.state} end
        return
    end
    local api = GRM335_API
    local active = (context and context.activeGroup) or (record and record.activeGroup) or
        (own and GetActiveTalentGroup and GetActiveTalentGroup())
    local alternate = snapshots[A.Name(character)]
    alternate = active and alternate and alternate[active==2 and 1 or 2]
    if alternate and (time()-(alternate.stamp or 0))<=1800 then
        local row=gl:RankMember(item,{data=alternate,name=character,state="C"})
        if row then return {good=true,profile=row.p.id,label=row.p.short..string.format(" %+.1f%%",row.pct or 0),pct=row.pct or 0,state="C"} end
    end
    local class = context and context.class or record and record.class
    if not class then
        local person = A.Person(character)
        for _, entry in ipairs(person and person.characters or {}) do
            if entry.record and A.Name(entry.record.name)==A.Name(character) then class=entry.record.classFile end
        end
    end
    if not class or not api then return end
    local get = active == 2 and api.GetEffectiveBuild1Spec or api.GetEffectiveBuild2Spec
    local spec = get and normalizedSpec(get(character))
    if not spec or spec == "" then return end
    for _, profile in ipairs(gl.byClass[class] or {}) do
        local tree = profile.source and tonumber(profile.source:match("_(%d)")) or nil
        if spec == normalizedSpec(profile.short) or spec == normalizedSpec(profile.name) or
            tree and A.SpecAliases[class] and A.SpecAliases[class][tree] and A.SpecAliases[class][tree][spec] then
            if gl:Eligible(item,profile,{level=80,class=class}) and (gl:Score(item,profile) or 0)>0 then
                return {good=true,profile=profile.id,label=profile.short.." · gear nélkül", state="M"}
            end
        end
    end
end

local cacheEvents=CreateFrame("Frame")
cacheEvents:RegisterEvent("PLAYER_GUILD_UPDATE")
cacheEvents:RegisterEvent("PLAYER_ENTERING_WORLD")
cacheEvents:SetScript("OnEvent",A.ResetIntegrationCache)

A.SpecAliases = {
    WARRIOR={{arms=true},{fury=true},{prot=true,protection=true}},
    PALADIN={{holy=true},{prot=true,protection=true},{ret=true,retribution=true}},
    HUNTER={{bm=true,beastmastery=true},{mm=true,marksmanship=true},{sv=true,surv=true,survival=true}},
    ROGUE={{assa=true,assassination=true},{combat=true},{sub=true,subtlety=true}},
    PRIEST={{disc=true,discipline=true},{holy=true},{shadow=true}},
    DEATHKNIGHT={{blood=true},{frost=true},{unholy=true,uh=true}},
    SHAMAN={{ele=true,elemental=true},{enh=true,enhancement=true},{resto=true,restoration=true}},
    MAGE={{arcane=true},{fire=true},{frost=true}},
    WARLOCK={{aff=true,affliction=true},{demo=true,demonology=true},{destro=true,destruction=true}},
    DRUID={{balance=true,bal=true},{feral=true,cat=true,bear=true},{resto=true,restoration=true}},
}
