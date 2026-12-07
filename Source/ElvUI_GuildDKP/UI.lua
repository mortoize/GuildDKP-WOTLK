local function __m(value) local L=_G["ElvUI_GuildDKP_DocumentationLocale"];return L and L:Source(value)or value end
local _, A = ...
local E = ElvUI[1]
local green, gold, grey, red = "|cff79d49e","|cffd7b56d","|cffb5b5b5","|cffff7e79"
local frames = {}
A.UIFrames=frames
local evaluations = {}

local function label(parent, x, y, width, value, font)
    local f = parent:CreateFontString(nil,"OVERLAY",font or "GameFontNormalSmall")
    f:SetPoint("TOPLEFT",x,y)
    f:SetWidth(width)
    f:SetJustifyH("LEFT")
    if f.SetWordWrap then f:SetWordWrap(false) end
    f:SetText(value or "")
    A.StyleFont(f)
    return f
end

local function skin(frame, template)
    if frame.SetTemplate then frame:SetTemplate(template or "Default")
    else
        frame:SetBackdrop({bgFile="Interface\\Buttons\\WHITE8X8",edgeFile="Interface\\Buttons\\WHITE8X8",edgeSize=1})
        frame:SetBackdropColor(0.065,0.07,0.08,0.97)
        frame:SetBackdropBorderColor(0.27,0.31,0.36,1)
    end
end

local function button(parent, x, y, width, text, action)
    local b=CreateFrame("Button",nil,parent)
    b:EnableMouse(true)
    if b.RegisterForClicks then b:RegisterForClicks('LeftButtonUp') end
    b:SetSize(width,24)
    b:SetPoint("TOPLEFT",x,y)
    skin(b)
    b.caption=b:CreateFontString(nil,"OVERLAY","GameFontNormalSmall")
    b.caption:SetPoint("LEFT",b,"LEFT",8,0)
    b.caption:SetPoint("RIGHT",b,"RIGHT",-8,0)
    b.caption:SetJustifyH("CENTER")
    b.caption:SetWordWrap(false)
    b.caption:SetText(text)
    b:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight")
    b:SetScript("OnClick",action)
    A.StyleControl(b,'button');A.StyleFont(b.caption)
    return b
end

local function enabled(b, state)
    if state then b:Enable();b:SetAlpha(1) else b:Disable();b:SetAlpha(0.42) end
end

local function edit(parent, x, y, width, value, changed)
    local b=CreateFrame("EditBox",nil,parent)
    b:SetSize(width,24)
    b:SetPoint("TOPLEFT",x,y)
    b:SetAutoFocus(false)
    b:SetMaxLetters(240)
    A.StyleControl(b,'edit')
    b:SetText(value or "")
    b:SetScript("OnEscapePressed",b.ClearFocus)
    b:SetScript("OnEnterPressed",function(self)
        self:ClearFocus()
        if changed then changed(self:GetText()) end
    end)
    if changed then b:SetScript("OnTextChanged",function(self,user) if user then changed(self:GetText()) end end) end
    return b
end

local function place(frame)
    if frame.mover then return end
    local saved=A.saved.positions[frame.key]
    frame:ClearAllPoints()
    if saved then frame:SetPoint(saved.point,UIParent,saved.relative,saved.x,saved.y)
    elseif frame.key=="rl" then frame:SetPoint("TOPLEFT",UIParent,"TOPLEFT",22,-68)
    elseif frame.key=="player" then frame:SetPoint("TOPRIGHT",UIParent,"TOPRIGHT",-22,-96)
    else frame:SetPoint("CENTER",UIParent,"CENTER",0,0) end
end

function A.ResetWindows()
    A.saved.positions={}
    for _, f in pairs(frames) do place(f) end
end

function A.FitManagementWindow(frame)
    local width,height=tonumber(UIParent:GetWidth()),tonumber(UIParent:GetHeight())
    local parent=frame:GetParent() or UIParent
    local rootScale=UIParent.GetEffectiveScale and UIParent:GetEffectiveScale() or 1
    local parentScale=parent.GetEffectiveScale and parent:GetEffectiveScale() or rootScale
    if width and height and width>100 and height>100 then
        frame:SetScale(math.min(1,(width-24)*rootScale/(frame:GetWidth()*parentScale),(height-24)*rootScale/(frame:GetHeight()*parentScale)))
    end
end

local function window(key, title, width, height)
    local f=CreateFrame("Frame","MortoizeGuildDKP_"..key,UIParent)
    f.key=key
    f:SetSize(width,height)
    f:SetMovable(true)
    f:SetClampedToScreen(true)
    f:EnableMouse(true)
    f:SetFrameStrata("DIALOG")
    f:HookScript('OnShow',A.FitManagementWindow)
    skin(f,"Default")
    place(f)
    local titleBar=CreateFrame("Frame",nil,f)
    titleBar:SetPoint("TOPLEFT",f,"TOPLEFT",8,-3)
    titleBar:SetPoint("TOPRIGHT",f,"TOPRIGHT",-42,-3)
    titleBar:SetHeight(31)
    titleBar:EnableMouse(true)
    titleBar:RegisterForDrag("LeftButton")
    titleBar:SetScript("OnDragStart",function()if f.attached then return end;f:Raise();if A.BeginUIDrag and A.BeginUIDrag(f)then return end;f:StartMoving() end)
    titleBar:SetScript("OnDragStop",function()
        if A.EndUIDrag and A.EndUIDrag(f)then return end
        f:StopMovingOrSizing()
        local point,_,relative,x,y=f:GetPoint()
        A.saved.positions[key]={point=point,relative=relative,x=x,y=y}
    end)
    f.title=label(titleBar,6,-7,width-62,A.title.." · "..title,"GameFontNormal")
    A.StyleSection(f,f.title)
    f.heading=A.title.." · "..title
    f.close=button(f,width-34,-5,26,__m("×"),function() f:Hide() end)
    f.close:ClearAllPoints();f.close:SetPoint('TOPRIGHT',f,'TOPRIGHT',-8,-5)
    if UISpecialFrames then UISpecialFrames[#UISpecialFrames+1]=f:GetName() end
    f:Hide()
    frames[key]=f
    if A.RegisterUIPosition then A.RegisterUIPosition(f,key)end
    return f
end

function A.ShowManagementWindow(frame)
    for _,key in ipairs({'form','operationConfirmation','operationPicker'})do local popup=frames[key];if popup and popup~=frame then popup:Hide()end end
    for _,key in ipairs({'management','operations','history','catalog','lists','rl'})do
        local other=frames[key];if other and other~=frame then other:Hide()end
    end
    GameTooltip:Hide();frame:Show();frame:Raise()
end

local function dialog(frame,owner)
    -- A scroll body's controls can be several levels above a top-level
    -- DIALOG. Raise() alone cannot put a sibling dialog above that body.
    frame:SetFrameStrata('FULLSCREEN_DIALOG')
    frame:SetFrameLevel(math.max(100,owner and owner:GetFrameLevel()+20 or 100))
    frame:Show();frame:Raise();A.FitManagementWindow(frame)
    A.RebaseWindowInputs(frame)
    return frame
end

local function itemTooltip(widget, item)
    if not item then return end
    GameTooltip:SetOwner(widget,"ANCHOR_RIGHT")
    GameTooltip:SetHyperlink("item:"..item)
    GameTooltip:Show()
end

local function rows(parent,x,y,width,count,onClick)
    local list={widgets={},page=1,size=count,items={},width=width}
    for i=1,count do
        local row=CreateFrame("Button",nil,parent)
        row:EnableMouse(true)
        if row.RegisterForClicks then row:RegisterForClicks('LeftButtonUp') end
        row:SetSize(width,23)
        row:SetPoint("TOPLEFT",x,y-(i-1)*24)
        row.caption=label(row,5,-5,width-10)
        row.gross=label(row,width-205,-5,95);row.gross:SetJustifyH('RIGHT')
        row.net=label(row,width-105,-5,95);row.net:SetJustifyH('RIGHT')
        row:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight")
        row:SetScript("OnClick",function(self) if onClick and self.entry then onClick(self.entry) end end)
        row:SetScript("OnEnter",function(self)
            if self.entry and self.entry.tip then GameTooltip:SetOwner(self,'ANCHOR_RIGHT');GameTooltip:SetText(self.entry.tip,.85,.85,.85,1,true);GameTooltip:Show()
            else itemTooltip(self,self.entry and self.entry.item)end
        end)
        row:SetScript("OnLeave",function() GameTooltip:Hide() end)
        list.widgets[i]=row
    end
    list.previous=button(parent,x,y-count*24,28,"<",function() list.page=list.page-1;A.Refresh() end)
    list.next=button(parent,x+32,y-count*24,28,">",function() list.page=list.page+1;A.Refresh() end)
    list.counter=label(parent,x+65,y-count*24-6,width-65)
    return list
end

local function display(list, entries)
    local pages=math.max(1,math.ceil(#entries/list.size))
    list.page=math.max(1,math.min(list.page,pages))
    list.counter:SetText(list.page.." / "..pages.." · "..#entries)
    enabled(list.previous,list.page>1)
    enabled(list.next,list.page<pages)
    for i, row in ipairs(list.widgets) do
        local entry=entries[(list.page-1)*list.size+i]
        row.entry=entry
        if entry then
            row.caption:SetWidth(entry.columns and list.width-225 or list.width-10)
            row.caption:SetText(entry.columns and entry.columns[1] or entry.text)
            if entry.columns then row.gross:SetText(entry.columns[2]);row.net:SetText(entry.columns[3]);row.gross:Show();row.net:Show()
            else row.gross:Hide();row.net:Hide() end
            row:Show()
        else row:Hide() end
    end
end

local function present(frame)
    if frame.key=='player'or frame.key=='form'then frame:Show();frame:Raise()else A.ShowManagementWindow(frame)end
    if A.UpdateMoverLayer then A.UpdateMoverLayer(frame)end
    A.Refresh()
end

local function amount(field,minimum,maximum)
    return A.Number(field:GetText(),minimum,maximum)
end

local function menu(title, fields, callback)
    local f=frames.form
    if not f then
        f=window("form","Beállítás",440,420)
        f:SetFrameStrata("FULLSCREEN_DIALOG")
        f.fields={}
        for i=1,8 do
            local caption=label(f,16,-47-(i-1)*38,165)
            local entry=edit(f,187,-40-(i-1)*38,228)
            f.fields[i]={caption=caption,entry=entry}
        end
        f.help=label(f,16,-350,405)
        button(f,16,-385,102,__m("Mentés"),function()
            local values={}
            for i=1,f.count do values[i]=A.Trim(f.fields[i].entry:GetText()) end
            if f.callback(values) then f:Hide();A.Refresh() end
        end)
        button(f,126,-385,104,__m("Mégse"),function() f:Hide() end)
    end
    f.heading=A.title.." · "..title
    f.count,f.callback=#fields,callback
    for i, widgets in ipairs(f.fields) do
        local field=fields[i]
        if field then
            widgets.caption:SetText(field[1]);widgets.entry:SetText(tostring(field[2] or ""))
            widgets.caption:Show();widgets.entry:Show();widgets.entry:ClearFocus()
        else widgets.caption:Hide();widgets.entry:Hide() end
    end
    f.help:SetText("")
    dialog(f);A.Refresh()
    return f
end

function A.AutoMenu()
    local prefs=A.Prefs()
    A.InitializeBidderSettings(prefs)
    local spec=prefs.editSpec or "MS"
    local r=prefs.bidder[spec]
    menu("Licitáló alapértékek",{{"Kör (MS/OS)",spec},{"Minimum DKP",r.min},{"Maximum DKP",r.max},
        {"Emelés DKP",r.step},{"OS GLS-profil (pl. RET)",prefs.osProfile}},function(v)
        local scope=v[1]:upper()
        local rule={min=tonumber(v[2]),max=tonumber(v[3]),step=tonumber(v[4])}
        if (scope~="MS" and scope~="OS") or not A.ValidBidRule(rule) then A.Message("MS/OS; 1 ≤ MIN ≤ MAX; STEP ≥ 1.");return end
        local gl=E.GearLens;local profile=v[5]:upper()
        if profile~="NONE" and (not gl or not gl.byID[profile] or gl.byID[profile].class~=select(2,UnitClass("player"))) then
            A.Message("Az OS profil legyen saját kasztú GearLens profilazonosító, vagy NONE.");return
        end
        prefs.bidder[scope]=rule;prefs.editSpec=scope;prefs.osProfile=profile;A.InvalidateBidder()
        return true
    end)
end

function A.WishMenu(item)
    local prefs=A.Prefs()
    A.InitializeBidderSettings(prefs)
    local rules=item and prefs.wishlist[item] or {}
    local saved=rules.MS or rules.OS or rules.ANY or prefs.bidder.MS
    menu("Item licitszabály",{{"Itemlink / ID",item},{"Kör (MS/OS)",saved.spec or "MS"},
        {"Automata indulás (1/0)",saved.auto and 1 or 0},{"Minimum DKP",saved.min or 10},
        {"Maximum DKP",saved.max or 100},{"Emelés DKP",saved.step and saved.step>0 and saved.step or 10},
        {"Törlés (1/0)",0}},function(v)
        local id,spec=A.ItemID(v[1]),v[2]:upper()
        if not id or (spec~="MS" and spec~="OS") then A.Message("Item és MS/OS kör szükséges.");return end
        local existing=prefs.wishlist[id] or {}
        if v[7]=="1" then existing[spec]=nil;prefs.wishlist[id]=next(existing) and existing or nil;return true end
        local rule={spec=spec,auto=v[3]=="1",min=tonumber(v[4]),max=tonumber(v[5]),step=tonumber(v[6])}
        if not A.ValidBidRule(rule) then A.Message("1 ≤ MIN ≤ MAX; STEP ≥ 1.");return end
        existing[spec]=rule;prefs.wishlist[id]=existing
        return true
    end)
end



local function ruleMenu(frame,scope)
    local prefs=A.Prefs()
    local raid={name=frame.raid,difficulty=frame.difficulty}
    local drop=frame.selected
    local key=A.RaidKey(raid)
    local tableFor=prefs.raidRules
    if scope=="CATEGORY" then
        if not drop then return A.Message("Válassz egy tárgyat a kategóriához.") end
        drop.category=drop.category or A.Category(drop.item)
        if not drop.category then return A.Message("A tárgy kategóriája még nem ismert.") end
        key,tableFor=key.."/"..drop.category,prefs.categoryRules
    elseif scope=="ITEM" then
        if not drop then return A.Message("Válassz egy tárgyat.") end
        key,tableFor=A.ItemKey(raid,drop.item),prefs.itemRules
    end
    local current=tableFor[key] or A.Price(prefs,raid,scope=="RAID" and {item=0} or drop)
    menu("Árszabály · "..key,{{"Kezdőár",current.opening},{"Minimum emelés",current.step},{"Kör hossza (mp)",current.seconds},{"Törlés (1/0)",0}},function(v)
        if v[4]=="1" then tableFor[key]=nil;return true end
        local opening,step,seconds=A.Number(v[1],1),A.Number(v[2],1),A.Number(v[3],5,300)
        if not opening or not step or not seconds then A.Message("Kezdőár és lépcső legalább 1, idő 5–300 mp.");return end
        tableFor[key]={opening=opening,step=step,seconds=seconds}
        return true
    end)
end

local function reserveMenu(frame)
    local selected=frame.selected
    if not selected then return A.Message("Válassz egy tárgyat a foglaláshoz.") end
    local prefs=A.Prefs()
    local key=A.ItemKey({name=frame.raid,difficulty=frame.difficulty},selected.item)
    local reserve=prefs.reserves[key] or {}
    menu("Foglalt loot",{{"Átvevő karakter",reserve.character},{"DKP-ár",reserve.cost or 0},
        {"Boss (üres = bármely)",reserve.boss or selected.boss},{"Auto kiosztás (1/0)",reserve.auto and 1 or 0},
        {"Törlés (1/0)",0}},function(v)
        if v[5]=="1" then prefs.reserves[key]=nil;return true end
        local cost=A.Number(v[2])
        if A.Name(v[1])=="" or not cost then A.Message("Add meg az átvevő karaktert és az árat.");return end
        prefs.reserves[key]={item=selected.item,character=v[1],cost=cost,boss=v[3],auto=v[4]=="1"}
        if A.IsHost() then
            local s=A.Active()
            for _, drop in ipairs(s.drops) do
                if A.ReserveDrop(prefs,s,drop) then A.Publish(drop) end
            end
        end
        return true
    end)
end

local function nextValue(list,current)
    for i,v in ipairs(list) do if v==current then return list[i%#list+1] end end
    return list[1]
end

local function catalogLoad(f)
    f.selected=nil
    f.list.page=1
    f.data=A.RaidCatalog(f.provider,f.raid,f.difficulty)
    A.Refresh()
end

function A.OpenCatalog()
    local f=frames.catalog
    if not f then
        f=window("catalog","Katalógus és szabályok",650,485)
        f.provider,f.raid,f.difficulty=A.Prefs().catalog,"ICC","25 HC"
        f.source=button(f,16,-36,125,"",function()
            f.provider=nextValue({"Merfin","Atlas"},f.provider)
            A.Prefs().catalog=f.provider
            catalogLoad(f)
        end)
        f.raidButton=button(f,149,-36,85,"",function() f.raid=nextValue(A.Raids,f.raid);catalogLoad(f) end)
        f.diffButton=button(f,240,-36,66,"",function() f.difficulty=nextValue(A.Difficulties,f.difficulty);catalogLoad(f) end)
        label(f,315,-42,60,__m("Keresés"))
        f.search=edit(f,375,-36,245,"",function() f.list.page=1;A.Refresh() end)
        f.list=rows(f,16,-68,578,10,function(entry) f.selected=entry;A.Refresh() end)
        f.item=edit(f,18,-340,195,"")
        button(f,219,-340,118,__m("Kijelölés linkből"),function()
            local item=A.ItemID(f.item:GetText())
            if not item then return A.Message("Adj meg itemlinket vagy azonosítót.") end
            f.selected={item=item}
            for _, entry in ipairs(f.data or {}) do if entry.item==item then f.selected=entry;break end end
            A.Refresh()
        end)
        f.selection=label(f,16,-375,575)
        button(f,16,-396,91,__m("Wishlist"),function() if f.selected then A.WishMenu(f.selected.item) end end)
        button(f,114,-396,101,__m("Foglalás"),function() reserveMenu(f) end)
        button(f,222,-396,105,__m("Raid alapár"),function() ruleMenu(f,"RAID") end)
        button(f,334,-396,116,__m("Kategória ára"),function() ruleMenu(f,"CATEGORY") end)
        button(f,457,-396,126,__m("Item ára"),function() ruleMenu(f,"ITEM") end)
        button(f,16,-424,150,__m("Wishlist csatlakoztatása"),function() A.OpenLists(f.provider) end)
        f.spec="MS"
        f.specButton=button(f,180,-424,120,__m("MS upgrades"),function() f.spec=f.spec=="MS" and "OS" or "MS";f.specButton.caption:SetText(f.spec..__m(" upgrades"));f.list.page=1;A.Refresh() end)
        catalogLoad(f)
    end
    present(f)
end

function A.OpenLists(provider)
    local f=frames.lists
    if not f then
        f=window("lists","Külső wishlistek",460,345)
        f.source=button(f,16,-38,130,"",function()
            f.provider=nextValue({"Merfin","Atlas"},f.provider);f.list.page=1;A.Refresh()
        end)
        f.list=rows(f,16,-70,425,9,function(entry)
            local prefs=A.Prefs()
            local providerKey=f.provider
            menu("Wishlist csatlakoztatása",{{"Kör (MS/OS)","MS"},{"Autolicit (1/0)",0},
                {"Max. DKP",prefs.autoMax},{"Saját emelés",prefs.autoStep},{"Leválasztás (1/0)",0}},function(v)
                local spec=v[1]:upper()
                if spec~="MS" and spec~="OS" then return end
                prefs.lists[providerKey]=prefs.lists[providerKey] or {}
                if v[5]=="1" then prefs.lists[providerKey][spec]=nil;return true end
                local max,step=A.Number(v[3],1),A.Number(v[4])
                if not max or not step then return end
                prefs.lists[providerKey][spec]={id=entry.id,auto=v[2]=="1",max=max,step=step}
                return true
            end)
        end)
    end
    f.provider=provider or A.Prefs().catalog
    present(f)
end


local function raidContext()
    local s=A.Active()
    if s and s.active then return s end
    local zone,instance=GetInstanceInfo()
    local prefs=A.Prefs()
    local raid=zone=="The Ruby Sanctum" and "RS" or zone=="Icecrown Citadel" and "ICC" or prefs.raid or "ICC"
    local difficulty=instance=="raid" and A.Difficulties[GetRaidDifficulty()] or prefs.difficulty or "25 HC"
    return {name=raid,difficulty=difficulty}
end

local function rlDrop(f,s)
    local drop=s and s.round and A.FindDrop(s,s.round.drop) or A.FindDrop(s,f.selected)
    if drop and drop.status=="AWARDED" then
        f.selected,f.draft,f.selectedItem=nil,nil,nil
        return
    end
    return drop or f.draft
end

local function draftReserve(s,drop)
    if drop.reserve then return drop.reserve end
    if not drop.draft then return end
    local reserve=A.MatchLMReserve(A.Prefs(),s,drop)
    if reserve and (not reserve.boss or reserve.boss=="" or reserve.boss==drop.boss) then return reserve end
end

local function setPrice(f,drop)
    local price=not A.sim and A.LMPrice(drop) or A.Price(A.Prefs(),raidContext(),drop)
    f.minimum:SetText("10")
    if f.maximum then f.maximum:SetText(tostring(price.maximum or 0));f.increment:SetText(tostring(price.step)) end
    f.selectedItem=drop.item
end

local function selectItem(link,slot)
    local f=frames.rl
    if not f or not f:IsShown() then return end
    local s=A.Active()
    if s and s.round then return A.Message("Előbb fejezd be a futó kört.") end
    local current=rlDrop(f,s)
    if current and current.pending then return A.Message("Az előző átadás visszaigazolásra vár.") end
    local item=A.ItemID(link)
    if not item then return end
    local window=A.lootWindow
    local existing=slot and window and window.slots[slot]
    if existing and existing.status=="AWARDED" then return end
    if existing and existing.item~=item then existing=nil end
    if not existing and s and not A.sim then
        for _,d in ipairs(s.drops) do if d.item==item and d.custody=="LM" and d.status~="AWARDED" then existing=d;break end end
    end
    if not existing and A.sim then
        for _, demo in ipairs(s.drops) do
            if demo.item==item and demo.status~="AWARDED" then existing=demo;break end
        end
    end
    f.selected=existing and existing.id
    f.draft=not existing and {draft=true,item=item,label=type(link)=="string" and link:find("|Hitem:",1,true) and link or A.Label(item),
        category=A.Category(item),slot=slot,window=window and window.id,boss=window and window.boss} or nil
    setPrice(f,existing or f.draft)
    A.notice=nil
    A.Refresh()
    return true
end
A.SelectRLItem=selectItem
function A.SelectRLDrop(drop)
    local s=A.Active();if not s or s.round or not drop or drop.status=='AWARDED' then return end
    A.OpenRL();local f=frames.rl;f.selected=drop.id;f.draft=nil;setPrice(f,drop);A.Refresh()
end

local function acceptDrag()
    local drag=A.dragLoot
    A.dragLoot=nil
    if drag then return selectItem(drag.link,drag.slot) end
    if not GetCursorInfo then return end
    local kind,item,link=GetCursorInfo()
    if kind=="item" and selectItem(link or item) and ClearCursor then ClearCursor() end
end

function A.InstallLootDrag()
    local f=frames.rl
    if not f or not f:IsShown() then return end
    local function install(widget, slotIndex)
        if not widget or widget.mortoizeGuildDKPDrag then return end
        widget.mortoizeGuildDKPDrag=true
        widget:RegisterForDrag("LeftButton")
        widget:HookScript("OnDragStart",function(self)
            if not f:IsShown() then return end
            local slot=slotIndex(self)
            local link=slot and GetLootSlotLink(slot)
            if A.ItemID(link) then A.dragLoot={link=link,slot=slot} end
        end)
        widget:HookScript("OnDragStop",function()
            if A.dragLoot and MouseIsOver(f.dropZone) then acceptDrag() else A.dragLoot=nil end
        end)
    end
    for i=1,GetNumLootItems() do install(_G["ElvLootSlot"..i],function(widget) return widget:GetID() end) end
    for i=1,4 do install(_G["LootButton"..i],function(widget) return widget.slot end) end
end

local function confirmManual(drop)
    local target=A.AwardTarget(A.Active(),drop)
    if not target then return end
    menu("Kézi átadás",{{"Átvevő",target},{"Már átadtam (IGEN)",""}},function(v)
        if v[2]:upper()~="IGEN" then return end
        A.Commit(drop)
        return true
    end)
end

local function primaryRL(f)
    local s=A.Active()
    local drop=rlDrop(f,s)
    if not drop then return end
    local minimum=amount(f.minimum,1)
    if not s or not s.active then
        if A.OpenRoleSettings then A.OpenRoleSettings('raid');return end
        return
    end
    if drop.draft then
        local window=A.lootWindow
        local old=drop.slot and window and window.slots[drop.slot]
        if old and old.item==drop.item then drop=old
        else
            local slot=window and window.id==drop.window and drop.slot
            drop=A.NewDrop(drop.label,drop.boss,slot,slot and window.id,slot and window.boss)
            if not drop then return end
            if slot then window.slots[slot]=drop end
        end
        f.draft,f.selected=nil,drop.id
    end
    if drop.custodyPending then return A.RetryLMCustody(drop) end
    if drop.status=="OPEN" then return A.Finish() end
    if drop.pending and drop.pending.received then return A.Commit(drop) end
    if drop.status=="RESERVED" or drop.status=="WON" then
        if drop.pending then return end
        if A.sim or drop.slot and A.lootWindow and drop.window==A.lootWindow.id then return A.Transfer(drop) end
        if s.protocol==3 then
            local ok,err=A.PrepareBagDelivery(s.id,drop.id)
            if not ok then A.Message(A.FinanceError(err)) end
            return
        end
        return confirmManual(drop)
    end
    local prefs=A.Prefs()
    if not minimum then minimum=10 end
    local policy=not A.sim and A.LMPolicy()
    local maximum=f.maximum and amount(f.maximum,0) or 0
    local step=f.increment and amount(f.increment,1) or prefs.step
    if policy and policy.mode=="ROLL" then minimum=10;maximum=0;step=10 end
    if maximum==nil or not step or maximum>0 and maximum<minimum then return A.Message('Érvénytelen MIN / MAX / STEP.') end
    A.Start(drop,policy and policy.mode or prefs.defaultMode or "DKP",policy and policy.spec or prefs.defaultSpec or "MS",{opening=minimum,maximum=maximum,step=step})
end

local function rlWindow()
    local f=window("rl","Loot Manager",428,231)
    f.dropZone=button(f,14,-39,400,__m("Húzd ide a lootot"),acceptDrag)
    f.dropZone:SetHeight(48)
    f.dropZone:SetScript("OnReceiveDrag",acceptDrag)
    f.dropZone:SetScript("OnMouseUp",function()
        if A.dragLoot or GetCursorInfo and GetCursorInfo()=="item" then acceptDrag() end
    end)
    f.dropZone:SetScript("OnEnter",function() itemTooltip(f.dropZone,f.selectedItem) end)
    f.dropZone:SetScript("OnLeave",function() GameTooltip:Hide() end)
    f.rule=label(f,16,-96,398)
    f.minLabel=label(f,17,-124,31,"MIN")
    f.minimum=label(f,53,-124,55,"10")
    f.action=button(f,116,-118,220,__m("Indítás"),function() primaryRL(f) end)
    f.maxLabel=label(f,120,-124,31,'MAX');f.maximum=edit(f,158,-118,55,'0')
    f.stepLabel=label(f,229,-124,36,'STEP');f.increment=edit(f,270,-118,55,'10')
    f.action:ClearAllPoints();f.action:SetPoint('TOPLEFT',f,14,-151);f.action:SetWidth(196)
    f.clear=button(f,218,-151,92,__m("Ürítés"),function()
        if A.Active() and A.Active().round then return end
        local drop=rlDrop(f,A.Active())
        if drop and drop.pending then return end
        f.selected,f.draft,f.selectedItem=nil,nil,nil
        A.Refresh()
    end)
    f.cancel=button(f,14,-181,96,__m("Cancel"),function() A.CancelLMAuction() end)
    f.restart=button(f,114,-181,96,__m("Restart"),function() A.RestartLMAuction() end)
    f.countdown=button(f,214,-181,96,__m("Számláló"),function() A.BeginLMCountdown() end)
    f.settings=button(f,314,-151,100,__m("Beállítások"),function() A.OpenLMSettings() end)
    f.queuePrevious=button(f,14,-211,96,__m("< Loot"),function() A.SelectLMDrop(-1) end)
    f.queueNext=button(f,114,-211,96,__m("Loot >"),function() A.SelectLMDrop(1) end)
    f.queueText=label(f,218,-215,194)
    f.lines={}
    for i=1,4 do f.lines[i]=label(f,16,-241-(i-1)*17,398) end
    f.demo=button(f,14,-152,177,__m("Próba-item · húzd fel"),function() if A.sim then selectItem(A.Label(A.sim.demoItem)) end end)
    f.demo:RegisterForDrag("LeftButton")
    f.demo:SetScript("OnDragStart",function()
        if A.sim then A.dragLoot={link=A.Label(A.sim.demoItem)} end
    end)
    f.demo:SetScript("OnDragStop",function()
        if A.dragLoot and MouseIsOver(f.dropZone) then acceptDrag() else A.dragLoot=nil end
    end)
    f.rival=button(f,199,-152,132,__m("Próba-ellenlicit"),function() A.SimBid("chat") end)
    f.hint=label(f,16,-153,396)
    return f
end

function A.OpenRL()
    present(frames.rl or rlWindow())
    A.InstallLootDrag()
end


local function journalPerson(name)
    if A.sim then return A.sim.people[A.Name(name)] end
    if A.Person then local ok,p=pcall(A.Person,name);if ok then return p end end
end
local function lootRows(filter, group,quality,method)
    local result, buckets, order={}, {}, {}
    local book=A.sim and A.sim.reader or A.ActiveBook()
    local function matches(text) return text:lower():find(filter,1,true) end
    local merged={}
    for _, row in ipairs(not A.sim and A.HistoryLootRows and A.HistoryLootRows()or book.loot or {}) do merged[#merged+1]=row end
    if method=='DROP'and A.HistoryDropRows then for _,r in ipairs(A.HistoryDropRows())do merged[#merged+1]=r end end
    for _,d in pairs(book.guildBankLoot or {}) do merged[#merged+1]={id='GB/'..d.id,item=d.item,character=d.character,cost=0,mode='GUILD BANK · LM',raid=d.raid,stamp=d.stamp} end
    for _,d in ipairs(book.disenchantLoot or {}) do merged[#merged+1]={id='DE/'..d.id,item=d.item,character=d.character,cost=0,mode='DISENCHANT',raid=d.raid,stamp=d.stamp} end
    local session=A.Active()
    for id,row in pairs(session and session.visibleLoot or {}) do
        if not (book.seen or {})[id] then merged[#merged+1]=row end
    end
    table.sort(merged,function(l,r)
        if (l.stamp or 0)~=(r.stamp or 0) then return (l.stamp or 0)>(r.stamp or 0) end
        return tostring(l.id or '')>tostring(r.id or '')
    end)
    for _, row in ipairs(merged) do
        local person=journalPerson(row.character)
        local name=person and person.displayName or row.character
        local all=table.concat({row.character or "",row.bank or "",name or "",row.raid or "",row.boss or "",row.label or "",row.reserveNote or "",tostring(row.item)}," ")
        if matches(all)and(not A.HistoryLootMatches or A.HistoryLootMatches(row,quality,method))then
            local kind=row.mode=="FOGLALT" and "Foglalt" or (row.spec or "").." "..(row.mode or "")
            local line={item=row.item,text=date('%Y-%m-%d %H:%M',row.stamp or 0)..' · '..(row.character or '?')..' · '..(row.quantity and row.quantity>1 and row.quantity..'x 'or '')..(row.label or A.Label(row.item)).." · "..(A.LootHistoryText and A.LootHistoryText(row)or tostring(row.cost or 0)..' DKP · '..kind).." · "..(row.boss or row.raid or "").." · bank "..(row.bank or "–")..(row.reserveNote and row.reserveNote~="" and " · "..row.reserveNote or "")}
            if group then
                local key=person and person.id or A.Name(row.character)
                if not buckets[key] then buckets[key]={name=name or '?',cost=0,items={}};order[#order+1]=key end
                local bucket=buckets[key]
                bucket.cost=bucket.cost+(row.cost or 0);bucket.unknown=bucket.unknown or row.cost==nil;bucket.items[#bucket.items+1]=line
            else result[#result+1]=line end
        end
    end
    if group then
        for _, key in ipairs(order) do
            local bucket=buckets[key]
            result[#result+1]={text=gold..bucket.name.." · "..(bucket.unknown and(bucket.cost>0 and bucket.cost..' + ?'or '?')or bucket.cost).." DKP · "..#bucket.items.." loot|r"}
            for _, line in ipairs(bucket.items) do result[#result+1]=line end
        end
    end
    return result
end

local function historyFilterNames()
 return {
  quality={ALL=A.Text('Minden minőség','All qualities'),['0']='Poor +',['1']='Common +',['2']='Uncommon +',['3']='Rare +',['4']='Epic +',['5']='Legendary +',['6']='Artifact +',['7']='Heirloom +'},
  method={ALL=A.Text('Minden átvétel','All receipts'),ROLL='ROLL',DKP='DKP',UNKNOWN=A.Text('Ismeretlen mód','Unknown method'),DROP=A.Text('Megfigyelt dropok','Observed drops')},
  result={ALL=A.Text('Minden eredmény','All results'),KILL='KILL',WIPE='WIPE',INTERRUPTED=A.Text('Megszakadt megfigyelés','Interrupted observation')},
 }
end
function A.OpenHistory(mode,query)
    local f=frames.history
    if f then f.historyModel=nil end
    if not f then
        f=window("history","Napló",610,456)
        f.tab="LOOT"
        f.switch=function(tab)if A.CloseSidekick then A.CloseSidekick()end;f.tab=tab;f.attendanceRaid=nil;f.list.page=1;A.Refresh()end
        button(f,16,-37,92,__m("Lootnapló"),function()f.switch('LOOT')end)
        button(f,112,-37,92,__m("Saját DKP"),function()f.switch('DKP')end)
        button(f,208,-37,92,A.Text('Részvétel','Attendance'),function()f.switch('ATTENDANCE')end)
        f.toggle=button(f,480,-94,101,A.Text('Csoportosítás','Group players'),function()if f.tab=='ATTENDANCE'then f.attendanceRaid=nil;f.list.page=1 else f.group=not f.group end;A.Refresh() end)
        button(f,304,-37,92,__m("Guild DKP"),function()f.switch('GUILD')end)
        button(f,400,-37,92,A.Text('Karakterek','Characters'),function()f.switch('CHARACTERS')end)
        button(f,496,-37,92,__m("Frissítés"),function() f.historyModel=nil;A.InvalidateDKPView();if GuildRoster then GuildRoster() end;if A.sim then A.SimReconnect() else A.RequestState();A.RequestHistory() end;A.Refresh() end)
        f.filterHeading=label(f,21,-75,565,A.Text('Szűrők','Filters'));f.filterSection=A.RuntimeSection(f,8,-86,594,80,f.filterHeading)
        f.search=edit(f,18,-94,280,"",function() f.list.page=1;A.Refresh() end)
        f.summary=label(f,306,-100,166)
        f.qualityFilter='ALL';f.methodFilter='ALL';f.resultFilter='ALL'
        f.filterNames=historyFilterNames();f.filterLanguage=A.Language()
        f.quality=button(f,18,-130,180,'',function()
            A.OpenSelectionSidekick(f,{values=function()return f.filterNames.quality end,get=function()return f.qualityFilter end,set=function(v)f.qualityFilter=v;f.list.page=1;A.Refresh()end})
        end)
        f.method=button(f,204,-130,180,'',function()
            A.OpenSelectionSidekick(f,{values=function()return f.tab=='BOSSES'and f.filterNames.result or f.filterNames.method end,get=function()return f.tab=='BOSSES'and f.resultFilter or f.methodFilter end,set=function(v)if f.tab=='BOSSES'then f.resultFilter=v else f.methodFilter=v end;f.list.page=1;A.Refresh()end})
        end)
        f.bosses=button(f,400,-130,180,A.Text('Bosspróbálkozások','Boss attempts'),function()f.switch('BOSSES')end)
        f.headers={label(f,21,-179,340,__m('Név')),label(f,386,-179,95,__m('Bruttó')),label(f,486,-179,95,__m('Nettó'))}
        f.headers[2]:SetJustifyH('RIGHT');f.headers[3]:SetJustifyH('RIGHT')
        f.historyHeading=label(f,21,-179,565)
        f.historySection=A.RuntimeSection(f,8,-190,594,254,f.historyHeading)
        f.list=rows(f,16,-198,575,9,function(entry)
            if f.tab=='DKP'or f.tab=='GUILD'then if A.OpenDKPSidekick then A.OpenDKPSidekick(f,{entry.bank})end
            elseif f.tab=='ATTENDANCE'and entry.raidEntry then f.attendanceRaid=entry.id;f.list.page=1;A.Refresh()end
            if entry.bossAttempt and A.OpenBossParticipants then A.OpenBossParticipants(f,entry.bossAttempt)end
            if entry.characterHistory and A.OpenCharacterHistorySidekick then A.OpenCharacterHistorySidekick(f,entry.characterHistory)end
        end)
        f.empty=label(f,21,-203,565);f.empty:SetHeight(130);f.empty:SetWordWrap(true)
    end
    A.InvalidateDKPView()
    if GuildRoster then GuildRoster() end
    f.tab=mode or "LOOT";f.attendanceRaid=nil
    f.list.page=1
    f.search:SetText(query or "")
    present(f)
    return f
end

local function previewRaise(f)
    if f.previewPassed or f.previewEnds and GetTime()>=f.previewEnds then f.previewAuto=false;f.previewStatus='TESZT · lezárt vagy passzolt kör';return end
    if (f.previewBid or 0)>=(f.previewLeader or 0) then return end
    local rule=f.previewRule;local amount=math.max(rule.min,(f.previewLeader or 0)+rule.step)
    if amount>math.min(rule.max,1000) then f.previewAuto=false;f.previewStatus='TESZT · MAX / nettó DKP plafon';return end
    f.previewBid=amount;f.previewLeader=amount;f.previewStatus='TESZT · helyi ajánlat: '..amount
    if f.previewEnds then f.previewEnds=GetTime()+25;f.previewExpired=nil end
end

local function arm(f,toggle)
    if f.preview then
        if f.previewMode=='ROLL' then
            if toggle and not f.previewRolled and not f.previewPassed and not f.previewExpired then f.previewAuto=not f.previewAuto;if f.previewAuto then f.previewRolled=true;f.previewStatus='TESZT · automatikus dobás: 73' end end
            A.Refresh();return
        end
        local rule={min=tonumber(f.min:GetText()),max=tonumber(f.max:GetText()),step=tonumber(f.step:GetText())}
        if A.ValidBidRule(rule) then f.previewRule=rule;if toggle then f.previewAuto=not f.previewAuto end;f.previewStatus=nil;if f.previewAuto then
            if f.previewMode=='ROLL' then
                if not f.previewRolled and not f.previewPassed and not f.previewExpired then f.previewRolled=true;f.previewStatus='TESZT · automatikus dobás: 73' end
            else previewRaise(f) end
        end else f.previewStatus='Érvénytelen MIN / MAX / STEP' end
        A.Refresh();return
    end
    local live=A.roundAuto
    local s=A.PlayerSession();local r=s and s.round
    if r and (r.mode=='ROLL' or r.phase=='TIE') then
        if toggle then A.SetRoundRollAuto(not (live and live.id==r.id and live.auto)) end
        return
    end
    if toggle and live and r and live.id==r.id and live.auto then live.auto=false;A.bidderStatus="Automatika kikapcsolva · Auto KI gombbal indítható";A.Refresh();return end
    if not toggle then
        local rule={min=tonumber(f.min:GetText()),max=tonumber(f.max:GetText()),step=tonumber(f.step:GetText())}
        if not r or not A.ValidBidRule(rule) then A.Message('Nyitott kör és érvényes MIN / MAX / STEP kell.');return end
        rule.id=r.id;rule.auto=live and live.id==r.id and live.auto==true or false
        A.roundAuto=rule;A.Refresh();return
    end
    local ok,err=A.ArmBidder(f.min:GetText(),f.max:GetText(),f.step:GetText())
    if not ok then A.Message(err) end
    A.Refresh()
end

local function playerWindow()
    -- Same 328x28 main track, icon and status texture as ElvUI LootRoll.
    -- The outer holder also contains the manual-step and automatic controls.
    local f=CreateFrame("Frame","MortoizeGuildDKP_player",UIParent)
    f.key="player";f.heading="Licit";f:SetSize(362,28)
    f:SetMovable(true);f:SetClampedToScreen(true);f:SetFrameStrata("DIALOG")
    place(f);frames.player=f
    f.title=label(f,0,0,1);f.title:Hide()
    f.bar=CreateFrame("Frame",nil,f);f.bar:SetSize(328,28);f.bar:SetPoint("TOPLEFT",34,0);skin(f.bar)
    f.bar:EnableMouse(true);f.bar:RegisterForDrag("LeftButton")
    f.bar:SetScript("OnDragStart",function() if not A.Prefs().bidBarLocked then if A.BeginUIDrag and A.BeginUIDrag(f)then return end;f:StartMoving()end end)
    f.bar:SetScript("OnDragStop",function()
        if A.EndUIDrag and A.EndUIDrag(f)then return end
        f:StopMovingOrSizing();local point,_,relative,x,y=f:GetPoint()
        A.saved.positions.player={point=point,relative=relative,x=x,y=y}
        if A.NotifyBidderConfiguration then A.NotifyBidderConfiguration(true) end
    end)
    f.iconButton=CreateFrame("Button",nil,f);f.iconButton:SetSize(28,28);f.iconButton:SetPoint("TOPLEFT",0,0);skin(f.iconButton)
    f.icon=f.iconButton:CreateTexture(nil,"ARTWORK");f.icon:SetSize(26,26);f.icon:SetPoint("TOPLEFT",1,-1)
    if f.icon.SetTexCoord then f.icon:SetTexCoord(0.08,0.92,0.08,0.92) end
    f.iconButton:SetScript("OnEnter",function(self) local s=A.PlayerSession();if f.preview then itemTooltip(self,50363) elseif s and s.round then itemTooltip(self,s.round.item) end end)
    f.iconButton:SetScript("OnLeave",function() GameTooltip:Hide() end)
    f.item=label(f.bar,112,-3,150,"","GameFontNormalSmall")
    f.info=label(f.bar,112,-16,210)
    f.time=label(f.bar,266,-3,56)
    f.status=label(f,34,-33,328)
    if f.status.SetWordWrap then f.status:SetWordWrap(true) end
    f.status:SetHeight(44)
    for _,text in ipairs({f.item,f.info,f.time,f.status}) do A.StyleFont(text) end
    f.details=CreateFrame("Frame",nil,f);f.details:SetSize(328,58);f.details:SetPoint("TOPLEFT",f.bar,"BOTTOMLEFT",0,-18);skin(f.details);A.StyleSection(f.details)
    f.minLabel=label(f.details,8,-6,52,"MIN");f.min=edit(f.details,8,-24,52,"10")
    f.maxLabel=label(f.details,78,-6,52,"MAX");f.max=edit(f.details,78,-24,52,"100")
    f.stepLabel=label(f.details,148,-6,52,"STEP");f.step=edit(f.details,148,-24,52,"10")
    for _,field in ipairs({f.min,f.max,f.step}) do field:SetScript("OnEnterPressed",function(self) self:ClearFocus();arm(f) end) end
    f.applyRules=button(f.details,218,-24,98,__m("Alkalmaz"),function() arm(f) end)
    f.details:Hide()
    f.auto=button(f,366,-2,52,__m("Indítás"),function() arm(f,true) end)
    f.bid=button(f,366,-2,52,__m("Licit"),function()
        if f.preview then
            if f.previewMode=='ROLL' and not f.previewRolled and not f.previewPassed and not f.previewExpired then f.previewRolled=true;f.previewStatus='TESZT · egyszeri dobás: 73';A.Refresh() end
            return
        end
        local s=A.PlayerSession()
        local r=s and s.round
        if not r then return end
        if r.mode=="ROLL" or r.phase=="TIE" then
            A.RequestPlayerRoll()
        else arm(f) end
    end)
    f.quick=button(f,422,-2,48,__m('+STEP'),function()
        if f.preview then
            previewRaise(f)
        else
            local ok,why=A.ManualBidStep({min=tonumber(f.min:GetText()),max=tonumber(f.max:GetText()),step=tonumber(f.step:GetText())})
            if ok then A.bidderStatus=nil elseif why then A.bidderStatus=why end
        end
        A.Refresh()
    end)
    f.pass=button(f,474,-2,40,__m('Passz'),function()
        if f.preview then f.previewPassed=true;f.previewAuto=false;f.previewStatus='TESZT · passz';A.Refresh() else A.SubmitPlayer('PASS') end
    end)
    f.more=button(f,518,-2,24,"…",function() if f.details:IsShown() then f.details:Hide() else f.details:Show() end end)

    -- Original GuildDKP action glyphs in native-sized 24px buttons.
    local function lootIcon(b,x,texture,tip)
        b:SetParent(f.bar);b:ClearAllPoints();b:SetPoint('TOPLEFT',f.bar,'TOPLEFT',x,-2);b:SetSize(24,24)
        b.caption:Hide();b.iconTip=tip
        b.picture=b:CreateTexture(nil,'ARTWORK');b.picture:SetAllPoints();b.picture:SetTexture(texture)
        if b.SetNormalTexture then b:SetNormalTexture(texture) end
        if b.SetPushedTexture then b:SetPushedTexture(texture) end
        b:SetHighlightTexture(texture,'ADD')
        if b.SetFrameLevel and f.bar.GetFrameLevel then b:SetFrameLevel(f.bar:GetFrameLevel()+3) end
        if b.SetMotionScriptsWhileDisabled then b:SetMotionScriptsWhileDisabled(true) end
        b:SetScript('OnEnter',function(self)
            GameTooltip:SetOwner(self,'ANCHOR_RIGHT');GameTooltip:SetText(A.LocalizeText and A.LocalizeText(self.iconTip)or self.iconTip);GameTooltip:Show()
        end)
        b:SetScript('OnLeave',function() GameTooltip:Hide() end)
    end
    lootIcon(f.auto,4,A.GuildDKPIcon('auto'),'Automatikus DKP licit · KI/BE')
    lootIcon(f.quick,30,A.GuildDKPIcon('raise'),'Kézi licit +STEP · MAX / nettó korláttal')
    lootIcon(f.bid,30,A.GuildDKPIcon('roll'),'Egyszeri /roll 1–100')
    lootIcon(f.pass,56,A.GuildDKPIcon('pass'),'Passz · végleges ebben a körben')
    lootIcon(f.more,82,A.GuildDKPIcon('settings'),'MIN / MAX / STEP beállítások')
    f.more:SetHighlightTexture('Interface\\Buttons\\ButtonHilight-Square')
    f.auto.on=f.auto:CreateTexture(nil,'OVERLAY');f.auto.on:SetAllPoints();f.auto.on:SetTexture('Interface\\Buttons\\UI-ActionButton-Border')
    if f.auto.on.SetBlendMode then f.auto.on:SetBlendMode('ADD') end
    f.auto.on:Hide()

    f.timer=CreateFrame("StatusBar",nil,f.bar);f.timer:SetSize(326,26);f.timer:SetPoint("TOPLEFT",1,-1)
    f.timer:SetStatusBarTexture(E.media and E.media.normTex or "Interface\\Buttons\\WHITE8X8")
    f.timer:SetStatusBarColor(0.09,0.52,0.82,0.65)
    if f.timer.SetFrameLevel and f.bar.GetFrameLevel then f.timer:SetFrameLevel(f.bar:GetFrameLevel()) end
    if E.RegisterStatusBar then E:RegisterStatusBar(f.timer) end
    f.timer:SetScript("OnUpdate",function(self)
        if f.preview then
            if f.previewEnds then
                local remaining=math.max(0,f.previewEnds-GetTime());self:SetValue(remaining);f.time:SetText(math.ceil(remaining)..A.Text(' mp',' s'))
                if remaining==0 and not f.previewExpired then f.previewExpired=true;f.previewAuto=false;A.Refresh() end
            end
            return
        end
        local s=A.PlayerSession();local r=s and s.round
        if A.BidCountdownActive(s) then self:SetValue(math.max(0,r.ends-GetTime())) end
    end)
    f.testControls=CreateFrame('Frame',nil,f);f.testControls:SetSize(328,58);f.testControls:SetPoint('TOPLEFT',f.bar,'BOTTOMLEFT',0,-5)
    f.testMode=button(f.testControls,0,-29,112,__m('DKP / Roll'),function()
        if f.preview then f.previewMode=f.previewMode=='ROLL' and 'DKP' or 'ROLL';f.previewRolled=false;f.previewPassed=false;f.previewAuto=false;f.previewEnds=nil;f.previewExpired=nil;A.Refresh() end
    end)
    f.testCountdown=button(f.testControls,0,0,108,__m('LM számláló'),function() if f.preview then f.previewEnds=GetTime()+25;f.previewExpired=nil;f.previewStatus=nil;A.Refresh() end end)
    f.testRival=button(f.testControls,112,0,100,__m('Rivális +STEP'),function()
        if not f.preview then return end
        if f.previewEnds and GetTime()>=f.previewEnds then return end
        f.previewLeader=(f.previewLeader or 0)+f.previewRule.step
        if f.previewEnds and f.previewEnds-GetTime()<=5 then f.previewEnds=math.max(f.previewEnds,GetTime()+5);f.previewExpired=nil end
        if f.previewAuto then previewRaise(f) end
        A.Refresh()
    end)
    f.testReset=button(f.testControls,220,0,108,__m('Új teszt'),function() if f.preview then A.ShowBidBarTest() end end)
    f.testHide=button(f.testControls,116,-29,104,__m('Bezárás'),function() A.HideBidBarTest() end)
    f.testControls:Hide()
    if UISpecialFrames then UISpecialFrames[#UISpecialFrames+1]=f:GetName() end
    if A.LayoutBidBar then A.LayoutBidBar(f)end
    if A.RegisterUIPosition then A.RegisterUIPosition(f,"player")end
    f:Hide()
    return f
end

function A.OpenPlayer()
    present(frames.player or playerWindow())
end

function A.TogglePlayer()
 local frame=frames.player
 if frame and frame:IsShown()then frame:Hide();return false end
 A.OpenPlayer();return true
end

function A.BidBarPosition()
    return A.Copy(A.saved.positions.player or {point="TOPRIGHT",relative="TOPRIGHT",x=-22,y=-96})
end
function A.SetBidBarPosition(point,x,y,relative)
    if InCombatLockdown and InCombatLockdown()then return nil end
    local valid={TOPLEFT=true,TOP=true,TOPRIGHT=true,LEFT=true,CENTER=true,RIGHT=true,BOTTOMLEFT=true,BOTTOM=true,BOTTOMRIGHT=true}
    x,y=tonumber(x),tonumber(y);relative=relative or point
    if not valid[point] or not valid[relative] or not x or not y or x~=x or y~=y or math.abs(x)>10000 or math.abs(y)>10000 then return nil end
    A.saved.positions.player={point=point,relative=relative,x=x,y=y}
    if frames.player then if A.SetUIPosition and frames.player.mover then return A.SetUIPosition(frames.player,point,x,y,relative)else place(frames.player)end end
    return true
end
function A.ResetBidBarPosition()
    A.saved.positions.player=nil;if frames.player then place(frames.player) end
end
function A.ShowBidBarTest()
    local s=A.PlayerSession()
    if s and s.round then return nil,"Aktív licit alatt a valódi csík látható." end
    local f=frames.player or playerWindow()
    f.previewMode='DKP';f.previewRolled=false;f.preview=true;f.previewStarted=GetTime();f.previewEnds=nil;f.previewPassed=false;f.previewAuto=false;f.previewBid=0;f.previewLeader=50;f.previewExpired=nil;f.previewStatus=nil
    f.previewRule={min=10,max=100,step=10};f.min:SetText('10');f.max:SetText('100');f.step:SetText('10')
    f.autoOpened=nil;f.round=nil;f:SetFrameStrata('TOOLTIP')
    present(f);return true
end
function A.HideBidBarTest()
    local f=frames.player
    if f and f.preview then
        f.preview=nil;f:SetFrameStrata('DIALOG');if A.UpdateMoverLayer then A.UpdateMoverLayer(f)end
        local s=A.PlayerSession();if s and s.round then present(f) else f:Hide() end
    end
end


local function evaluate(character,drop,os)
    if A.sim then
        local demo=A.sim.gear[drop.item]
        return demo and demo[A.Name(character)] and demo[A.Name(character)][os and "OS" or "MS"]
    end
    local now=GetTime()
    local key=A.Name(character).."/"..drop.item.."/"..tostring(os)
    local cached=evaluations[key]
    if cached and cached.expiry>now then return cached.result end
    if A.evalBudget<=0 then return end
    A.evalBudget=A.evalBudget-1
    local ok,result=pcall(A.Evaluate,character,drop.item,os)
    evaluations[key]={expiry=now+12,result=ok and result or nil}
    return ok and result or nil
end


local function setShown(widget,shown)
    if shown then widget:Show() else widget:Hide() end
end

local function dropName(drop)
    if drop.label and not drop.label:match("^item:%d+$") then return drop.label end
    return A.Label(drop.item)
end

local function relevant(s,drop)
    if not A.sim and GetNumRaidMembers()==0 then return false end
    local r=s.round
    if (s.legacy and s.active==false or not s.legacy and not s.active) or not r or r.phase=='CLOSED' or r.phase=='AWARD' then return false end
    if not A.sim then
        if s.protocol==3 and not A.TrustedRolePeer(s.host,'lm') then return false end
        if not s.legacy and s.protocol~=3 and A.Name(s.host)~=A.Name(A.Authority()) then return false end
    end
    if A.Prefs().ignore[drop.item] then return false end
    local info=A.BidParticipation(drop.item,r.spec)
    return info and info.good

end

function A.RevealRound()
    local s=A.PlayerSession()
    local r=s and s.round
    if not r or A.revealed==r.id and not (frames.player and frames.player.contextHidden==r.id) then return end
    local drop=A.FindDrop(s,r.drop)
    if not drop then return end
    A.evalBudget=5
    if relevant(s,drop) then
        A.revealed=r.id
        local f=frames.player or playerWindow()
        f.contextHidden=nil
        f.autoOpened=true
        present(f)
    end
end

local function refreshRL(f,s)
    local drop=rlDrop(f,s)
    local r=s and s.round
    local prefs=A.Prefs()
    local reserve=drop and draftReserve(raidContext(),drop)
    if drop and f.selectedItem~=drop.item then setPrice(f,drop) end
    f.dropZone.caption:SetText(drop and dropName(drop) or __m("Húzd ide a lootot"))
    local award,cost
    if drop and not drop.draft and s then award,cost=A.AwardTarget(s,drop) end
    if not award and reserve then award,cost=reserve.character,reserve.cost end
    local price=drop and A.Price(prefs,raidContext(),drop)
    local phase=r and r.phase
    local editable=drop and not r and not award
    f.rule:SetText(award and (reserve and "FOGLALT · " or "Nyertes · ")..award.." · "..cost.." DKP"
        or r and (r.spec.." · "..r.mode.." · "..(r.ends and math.max(0,math.ceil(r.ends-GetTime())).." mp" or "LM számlálóra vár"))
        or price and ((prefs.defaultSpec or "MS").." · "..(prefs.defaultMode or "DKP").." · +"..price.step.." lépcső")
        or __m("A beállítások az /ec alatt érhetők el."))
    local dkp=not (r and r.mode=='ROLL') and (A.sim or A.LMPolicy().mode=='DKP')
    setShown(f.minimum,editable and dkp);setShown(f.minLabel,editable and dkp)
    for _,widget in ipairs({f.maxLabel,f.maximum,f.stepLabel,f.increment}) do setShown(widget,editable and dkp) end
    enabled(f.clear,drop and not r and not drop.pending)
    f.action.caption:SetText(drop and drop.custodyPending and "Begyűjtés ellenőrzése" or drop and drop.pending and (drop.pending.received and "Elszámolás ellenőrzése" or "Átadásra vár")
        or award and "Kiosztás "..award.."nak" or phase and "Lezárás" or __m("Indítás"))
    enabled(f.action,drop and (A.sim or not s or A.IsHost() or not s.active) and
        (not drop.pending or drop.pending.received))
    local lines={}
    if r and A.IsHost() then
        local bids=A.BidRows(r)
        if r.phase=="TIE" then
            local ties={}
            for _, bid in pairs(r.tie) do ties[#ties+1]=bid.character.." "..(bid.roll or "…") end
            table.sort(ties)
            lines[1]="Döntő · "..table.concat(ties," · ")
        else
            for i=1,math.min(3,#bids) do
                local bid=bids[i]
                lines[i]=(i==1 and green.."Vezet · " or "")..bid.character.." · "..bid.amount.." · "..bid.channel.."|r"
            end
        end
    end
    if drop and drop.reserve and drop.reserve.note and drop.reserve.note~='' then lines[#lines+1]='Reserve · '..drop.reserve.note end
    for i, labelWidget in ipairs(f.lines) do
        labelWidget:SetText(lines[i] or "")
        setShown(labelWidget,lines[i]~=nil)
    end
    enabled(f.cancel,r and drop and not drop.pending and (r.phase=='OPEN' or r.phase=='TIE' or r.phase=='AWARD'))
    enabled(f.restart,drop and not drop.pending and drop.status~='AWARDED' and (not r or r.drop==drop.id))
    enabled(f.countdown,r and (r.phase=='OPEN' or r.phase=='TIE'))
    f.queueText:SetText(A.LMQueueSummary and A.LMQueueSummary() or '')
    local base=240+#lines*17
    local hint=A.notice
    f.hint:ClearAllPoints()
    f.hint:SetPoint("TOPLEFT",16,-base)
    f.hint:SetText(hint or "")
    setShown(f.hint,hint~=nil)
    if hint then base=base+18 end
    f.demo:ClearAllPoints()
    f.demo:SetPoint("TOPLEFT",14,-base)
    f.rival:ClearAllPoints()
    f.rival:SetPoint("TOPLEFT",199,-base)
    setShown(f.demo,A.sim and not r)
    setShown(f.rival,A.sim and r and r.phase=="OPEN")
    f:SetHeight(base+(A.sim and 34 or 9))
end

local function refreshPlayer(f,s)
    if f.preview and s and s.round then f.preview=nil;f:SetFrameStrata('DIALOG');if A.UpdateMoverLayer then A.UpdateMoverLayer(f)end end
    if f.preview then
        local rule=f.previewRule
        f.item:SetText(__m('TESZT · GuildDKP raidloot'))
        f.info:SetText(__m('MS · licit ')..f.previewLeader..__m(' · saját ')..f.previewBid..__m(' · MAX ')..rule.max)
        f.icon:SetTexture('Interface\\Icons\\INV_Misc_QuestionMark')
        f.status:ClearAllPoints();f.status:SetPoint('TOPLEFT',f,34,-95)
        f.status:SetText(f.previewStatus or (A.Prefs().bidBarLocked and __m('TESZT · zárolva') or __m('TESZT · húzható · csak helyi gombműveletek')));f.status:Show()
        local previewHeight=math.max(18,math.min(120,tonumber(f.status.GetStringHeight and f.status:GetStringHeight())or 44));f.status:SetHeight(previewHeight)
        if f.previewEnds then
            local remaining=math.max(0,f.previewEnds-GetTime());f.time:SetText(math.ceil(remaining)..A.Text(' mp',' s'))
            f.timer:SetMinMaxValues(0,25);f.timer:SetValue(remaining);f.timer:Show()
        else f.time:SetText(__m('LM-re vár'));f.timer:SetMinMaxValues(0,25);f.timer:SetValue(25);f.timer:Show() end
        f.auto.caption:SetText(f.previewAuto and __m('Auto BE') or __m('Auto KI'));setShown(f.auto.on,f.previewAuto);f.quick.caption:SetText('+'..rule.step)
        local rolling=f.previewMode=='ROLL'
        f.auto:Show();setShown(f.quick,not rolling);setShown(f.more,not rolling);setShown(f.bid,rolling);f.pass:Show();f.testControls:Show()
        if rolling then f.details:Hide();f.info:SetText(__m('MS · /roll 1–100 · ')..(f.previewRolled and __m('már dobtál') or __m('egyszeri dobás'))) end
        enabled(f.bid,rolling and not f.previewRolled and not f.previewPassed and not f.previewExpired)
        enabled(f.testRival,not rolling)
        local can=not f.previewPassed and not f.previewExpired
        enabled(f.auto,can and not (rolling and f.previewRolled));enabled(f.quick,can);enabled(f.pass,can and not (rolling and f.previewRolled));enabled(f.more,true)
        f.details:ClearAllPoints();f.details:SetPoint('TOPLEFT',f,34,-(100+previewHeight))
        f:SetHeight(f.details:IsShown()and 164+previewHeight or 100+previewHeight)
        return
    end
    f.testControls:Hide();f.status:ClearAllPoints();f.status:SetPoint('TOPLEFT',f,34,-33)
    enabled(f.more,true)
    local r=s and s.round
    local drop=r and A.FindDrop(s,r.drop)
    local visible=drop and relevant(s,drop)
    local balance=r and r.mode=="DKP" and r.phase=="OPEN" and A.BidderBalance(s,false) or nil
    local active=visible and not r.paused and r.phase=="OPEN" and (not A.BidCountdownActive(s) or GetTime()<r.ends)
    local passed=r and A.BidderPassed(s,r)
    local auto=active and r.mode=="DKP" and not passed
    local rollMode=visible and (r.mode=='ROLL' or r.phase=='TIE')
    local canAuto=auto or rollMode and A.CanPlayerRoll()
    if visible and f.round~=r.id then
        A.bidderStatus=nil
        local prefs=A.Prefs()
        local rule=A.BidRule(r.item,r.spec)
        f.round=r.id
        f.details:Hide()
        f.min:SetText(tostring(rule.min))
        f.max:SetText(tostring(rule.max))
        f.step:SetText(tostring(rule.step))
    end
    local leader=visible and (not s.legacy and A.IsHost() and A.BidRows(r)[1] or r.leader)
    f.leader=leader
    f.item:SetText(visible and dropName(drop) or __m("Nincs megjeleníthető licit"))
    f.icon:SetTexture(visible and (select(10,GetItemInfo(r.item)) or "Interface\\Icons\\INV_Misc_QuestionMark") or nil)
    local nextBid=active and r.mode=="DKP" and A.NextBid(r,leader)
    local info=visible and (r.spec.." · "..(r.mode=="ROLL" and "roll" or (leader and leader.amount or 0).." DKP · következő "..(nextBid or r.opening or 0))..
        
        (r.ends and "" or " · vár")) or ""
    if r and r.phase=="TIE" then info="Döntő /roll" end
    if visible and r.mode=="DKP" and r.phase=="OPEN" then
        local configured=A.roundAuto and A.roundAuto.id==r.id and A.roundAuto or A.BidRule(r.item,r.spec)
        info=r.spec.." · "..(leader and leader.amount or 0).." · MAX "..configured.max.." · N "..(balance~=nil and balance or "…")
    end
    f.info:SetText(info)
    f.time:SetText(visible and A.BidCountdownActive(s) and math.max(0,math.ceil(r.ends-GetTime()))..A.Text(' mp',' s') or visible and A.Text('LM-re vár','Wait LM') or "")
    if visible and r.paused then f.time:SetText(A.Text('Szünet','Paused'))
    elseif visible and r.preparing then f.time:SetText('~'..math.ceil(math.max(0,(r.prepEnds or GetTime())-GetTime()))..A.Text(' mp',' s')) end
    local status=balance~=nil and balance.." DKP" or ""
    if visible and s.protocol==3 and balance~=nil then local available=A.SpendableBidderBalance(s,false);if available and available<math.max(0,balance)then status=status..A.Text(' · Elkölthető: ',' · Available: ')..available..' DKP'end end
    if visible then
        if s.legacy then
            if r.passed then status=status.." · Passz elküldve"
            elseif r.sent then status=status.." · Raidchatbe elküldve: "..r.sent end
        else
            local reply=A.reply and A.reply.round==r.id and A.reply
            if A.pending and A.pending.round==r.id and GetTime()-A.pending.at<3 then status=status.." · Elküldve…"
            elseif reply and not reply.ok and reply.error then status=status.." · "..reply.error
            elseif reply and reply.passed then status=status.." · Passzoltál"
            elseif reply and reply.own then status=status.." · Saját ajánlat "..reply.own..
                (leader and A.Name(leader.character)~=A.Name(A.Viewer()) and " · Túllicitáltak" or "") end
        end
    end
    local baseStatus=balance~=nil and balance..' DKP' or ''
    local warning=visible and (A.bidderStatus or status~=baseStatus and status~='' and status or nil)
    if type(warning)~='string' or warning=='' then warning=nil end
    if visible and r.preparing and not r.paused then warning=A.Text('Előkészítés; az ajánlatfogadás már nyitott.','Preparation; bids are already accepted.')..(warning and ' · '..warning or '')end
    f.status:SetText(warning or "")
    local warningHeight=warning and math.max(18,math.min(120,tonumber(f.status.GetStringHeight and f.status:GetStringHeight())or 44))or 0
    f.status:SetHeight(warningHeight)
    setShown(f.status,warning~=nil)
    f.details:ClearAllPoints();f.details:SetPoint('TOPLEFT',f,34,-(warning and 38+warningHeight or 33))
    f:SetHeight(f.details:IsShown() and (warning and 102+warningHeight or 97) or warning and 36+warningHeight or 28)
    if visible and (A.BidCountdownActive(s) or r.paused and not r.preparing) then
        f.timer:SetMinMaxValues(0,r.timerDuration or (r.phase=='TIE'and 20 or r.seconds or 25));f.timer:SetValue(r.paused and r.remaining or math.max(0,r.ends-GetTime()));f.timer:Show()
    else f.timer:Hide() end
    local live=A.roundAuto
    f.auto.caption:SetText(live and visible and live.id==r.id and live.auto and __m("Auto BE") or __m("Auto KI"))
    setShown(f.minLabel,auto);setShown(f.min,auto);setShown(f.maxLabel,auto);setShown(f.max,auto);setShown(f.stepLabel,auto);setShown(f.step,auto);setShown(f.auto,auto or rollMode)
    local online=not A.sim or not A.sim.offline
    local tie=visible and r.phase=="TIE" and (
        r.finalists and r.finalists[A.Name(A.Viewer())]==true or A.IsHost() and r.tie[A.RoundParticipantKey(r,A.Viewer(),A.Bank(A.Viewer()))] and not r.tie[A.RoundParticipantKey(r,A.Viewer(),A.Bank(A.Viewer()))].roll)
    f.bid.caption:SetText(visible and (r.mode=="ROLL" or tie) and __m("Dobás") or __m("Licit"))
    setShown(f.auto.on,(auto or rollMode) and live and live.id==r.id and live.auto)
    f.auto.iconTip=live and visible and live.id==r.id and live.auto and 'Automatikus DKP licit · BE · kattintás: kikapcsolás' or 'Automatikus DKP licit · KI · kattintás: bekapcsolás'
    if rollMode then f.auto.iconTip='Automatikus egyszeri dobás · '..(live and live.id==r.id and live.auto and 'BE' or 'KI') end
    f.quick.iconTip='Kézi licit +'..(tonumber(f.step:GetText()) or 10)..' · MAX / nettó korláttal'
    f.bid.iconTip=r and A.PlayerRolled(r) and 'Már dobtál · új dobás csak új LM-döntőben' or 'Egyszeri /roll 1–100'
    if visible and (r.mode=='ROLL' or r.phase=='TIE') then
        f.info:SetText(r.spec..__m(' · /roll 1–100 · ')..(A.PlayerRolled(r) and 'már dobtál' or passed and 'passzoltál' or __m('egyszeri dobás')))
    end
    enabled(f.bid,visible and A.CanPlayerRoll())
    enabled(f.pass,online and active and not passed and not (r and r.mode=="ROLL" and A.PlayerRolled(r)))
    enabled(f.auto,online and canAuto)
    setShown(f.bid,visible and (r.mode=="ROLL" or r.phase=="TIE"))
    setShown(f.more,auto)
    if not auto then f.details:Hide() end
    setShown(f.pass,active)
    f.quick.caption:SetText('+'..(tonumber(f.step:GetText()) or 10));setShown(f.quick,auto);enabled(f.quick,online and auto)
    if not visible and f.autoOpened then
        f.autoOpened=nil
        f.contextHidden=r and r.id
        f:Hide()
    elseif visible and f.contextHidden==r.id then
        A.RevealRound()
    end
end

function A.FocusDrop(drop)
    if frames.rl then
        frames.rl.selected,frames.rl.draft=drop.id,nil
        setPrice(frames.rl,drop)
    end
    A.Refresh()
end


local function refreshCatalog(f)
    f.source.caption:SetText(f.provider=="Merfin" and __m("MerfinAtlasLoot") or __m("AtlasLoot"))
    f.raidButton.caption:SetText(f.raid);f.diffButton.caption:SetText(f.difficulty)
    local entries,filter={},A.Trim(f.search:GetText()):lower()
    for _, entry in ipairs(f.data or {}) do
        local labelText=entry.label and entry.label~="" and entry.label or A.Label(entry.item)
        local upgrade=A.BidUpgrade(entry.item,f.spec or "MS")
        if upgrade and upgrade.good and (labelText.." "..entry.item.." "..(entry.boss or "")):lower():find(filter,1,true) then
            entries[#entries+1]={item=entry.item,boss=entry.boss,text=labelText.." · "..(entry.boss or "").." · "..upgrade.label}
        end
    end
    display(f.list,entries)
    local selected=f.selected
    if not selected then
        f.selection:SetText(#entries==0 and __m("Nincs igazolt upgrade / adatfeldolgozás folyamatban. OS-hez válassz GLS-profilt.") or __m("Válassz itemet a wishlisthez, foglaláshoz vagy árszabályhoz."))
    else
        local session={name=f.raid,difficulty=f.difficulty}
        selected.category=selected.category or A.Category(selected.item)
        local price=A.Price(A.Prefs(),session,selected)
        f.selection:SetText(A.Label(selected.item).." · "..(selected.boss or "").." · "..price.opening..__m(" DKP · +")..price.step)
    end
end

local function renderFrames()
    A.evalBudget=5
    local session=A.Active()
    for key,f in pairs(frames) do
        if f:IsShown() then
            f.title:SetText(f.heading..(A.sim and " · "..gold..__m("SZIMULÁCIÓ|r") or ""))
            if key=="rl" then refreshRL(f,session)
            elseif key=="player" then refreshPlayer(f,A.PlayerSession())
            elseif key=="history" then
                local filter=A.Trim(f.search:GetText()):lower()
                f.toggle.caption:SetText(f.tab=='ATTENDANCE'and A.Text('Raidlista','Raids')or f.group and A.Text('Csoportosítva','Grouped')or A.Text('Csoportosítás','Group players'))
                enabled(f.toggle,f.tab=='LOOT'or f.tab=='ATTENDANCE'and f.attendanceRaid~=nil)
                local history=f.tab=='LOOT'or f.tab=='ATTENDANCE'or f.tab=='CHARACTERS'or f.tab=='BOSSES'
                if f.filterLanguage~=A.Language()then f.filterNames=historyFilterNames();f.filterLanguage=A.Language()end
                f.filterHeading:SetText(A.Text('Szűrők','Filters'));f.bosses.caption:SetText(A.Text('Bosspróbálkozások','Boss attempts'))
                f.quality.caption:SetText(f.filterNames.quality[f.qualityFilter]);f.method.caption:SetText((f.tab=='BOSSES'and f.filterNames.result or f.filterNames.method)[f.tab=='BOSSES'and f.resultFilter or f.methodFilter])
                enabled(f.quality,f.tab=='LOOT');enabled(f.method,f.tab=='LOOT'or f.tab=='BOSSES')
                f.historyHeading:SetText(f.tab=='BOSSES'and A.Text('Bosspróbálkozások · kattints a névsorért','Boss attempts · click for participants')or f.tab=='CHARACTERS'and A.Text('Karakterenkénti részvétel és loot','Character attendance and loot')or f.tab=='ATTENDANCE'and(f.attendanceRaid and A.Text('A raid résztvevői','Raid members')or A.Text('Rögzített raidek','Recorded raids'))or A.Text('Lootelőzmények','Loot history'))
                if history then f.historyHeading:Show()else f.historyHeading:Hide()end
                f.summary:SetText(f.tab=='BOSSES'and A.Text('Raid / boss / karakter','Raid / boss / character')or f.tab=='CHARACTERS'and A.Text('Rögzített raidnévsorok','Recorded raid rosters')or f.tab=='ATTENDANCE'and A.Text('Helyben rögzített raidek','Locally recorded raids')or f.tab=='LOOT'and A.Text('Karakter / boss / item','Character / boss / item')or __m('Officer note · N / B'))
                for _,h in ipairs(f.headers) do if history then h:Hide() else h:Show() end end
                local entries
                local stamp=history and A.HistoryViewStamp and A.HistoryViewStamp()
                local key=history and table.concat({f.tab,filter,A.Language(),tostring(f.group),tostring(f.qualityFilter),tostring(f.methodFilter),tostring(f.resultFilter),tostring(f.attendanceRaid)},'\031')
                local cached=f.historyModel
                if history and stamp and cached and cached.stamp==stamp and cached.key==key then entries=cached.entries
                elseif f.tab=='ATTENDANCE'then
                    if f.attendanceRaid then entries={};for _,r in ipairs(A.AttendanceRows(filter))do if r.raid==f.attendanceRaid then entries[#entries+1]=r end end
                    else entries=A.AttendanceRaidRows(filter)end
                elseif f.tab=='CHARACTERS'then entries=A.CharacterHistoryRows(filter)
                elseif f.tab=='BOSSES'then entries=A.BossHistoryRows(filter,nil,f.resultFilter)
                else entries=f.tab=='LOOT'and lootRows(filter,f.group,f.qualityFilter,f.methodFilter)or f.tab=='GUILD'and A.GuildDKPRows(filter)or A.OwnDKPRows()end
                if history then f.historyModel={stamp=stamp,key=key,entries=entries}else f.historyModel=nil end
                display(f.list,entries)
                if history and #entries==0 then
                    f.empty:SetText(f.tab=='BOSSES'and A.Text('Nincs bosspróbálkozás a szűrőknek megfelelően. A megfigyelés a raid instance-ben, DBM és combat log alapján indul.','No boss attempts match these filters. Recording starts inside the raid instance using DBM and combat log.')or filter~=''and A.Text('Nincs találat a keresésre.','No matching records.')or f.tab=='ATTENDANCE'and A.Text('Nincs elérhető raidrekord. A raidbelépés automatikusan rögzíti a névsort; korábbi adathoz a régi mentés vagy a napló gazdájának szinkronja szükséges.','No raid records available. Instance entry automatically records the roster; earlier data requires its saved history or ledger owner sync.')or A.Text('Nincs elérhető lootrekord a szűrőkkel. A napló a megfigyelt raidlootot és a kihirdetett ROLL/DKP eredményt is rögzíti. Korábbi adatokhoz régi mentés vagy naplószinkron szükséges.','No loot records match the filters. The ledger records observed raid loot and announced ROLL/DKP results. Earlier records require a saved history or ledger sync.'))
                    f.empty:Show()
                else f.empty:Hide()end
            elseif key=="catalog" then refreshCatalog(f)
            elseif key=="lists" then
                f.source.caption:SetText(f.provider=="Merfin" and __m("MerfinAtlasLoot") or __m("AtlasLoot"))
                local entries={}
                for id,name in pairs(A.Lists(f.provider)) do entries[#entries+1]={id=id,text=name} end
                table.sort(entries,function(l,r) return l.text<r.text end)
                display(f.list,entries)
            end
        end
    end
end
function A.Refresh()
    if not A.book or A.rendering then return end
    A.rendering=true
    local ok,err=pcall(renderFrames)
    A.rendering=false
    if not ok and A.lastRenderError~=tostring(err) then
        A.lastRenderError=tostring(err)
        if geterrorhandler then geterrorhandler()(err) end
    end
end

function A.InitializeUI(addon)
    local function execute(name,order,fn)
        return {type="execute",name=name,order=order,func=function() fn() end}
    end
    local function selectPref(name,order,key,choices)
        return {type="select",name=name,order=order,values=choices,
            get=function() return A.Prefs()[key] or A.Settings()[key] end,
            set=function(_,value) A.Prefs()[key]=value;A.Refresh() end}
    end
    local function numeric(name,order,key,min,max)
        return {type="input",name=name,order=order,
            get=function() return tostring(A.Prefs()[key]) end,
            set=function(_,value)
                local n=A.Number(value,min,max)
                if n then A.Prefs()[key]=n;A.Refresh() else A.Message("Érvényes egész számot adj meg.") end
            end}
    end
    local function options()
        if not E.Options or not E.Options.args then return end
        E.Options.args.mortoizeGuildDKP={type="group",name=A.title,order=98,childGroups="tree",args={
            overview={type="description",order=0,width="full",name=function()return A.Text("Licitáló: saját licit és figyelések. Raid Leader (RL): raid-, consumable-, szerepbónusz- és DKP-sablonok. Loot Manager (LM): lootútvonalak és licitvezérlési szabályok. A Sablonok megosztása közös export/import és guildes megosztás. A játék közbeni műveletek külön vezérlőpaneleken maradnak.","Bidder: personal bidding and watches. Raid Leader (RL): raid, consumable, role bonus and DKP profiles. Loot Manager (LM): loot routing and auction policies. Share profiles provides common export/import and guild sharing. Live operations remain on separate control panels.")end},
            raid=A.RLRoleOptions and A.RLRoleOptions() or A.LMOptions(),
            lootMaster=A.LootMasterRoleOptions and A.LootMasterRoleOptions() or nil,
            sharing=A.ConfigSharingOptions and A.ConfigSharingOptions() or nil,
            bidder=A.BidderConfiguration(),
            help=A.BidderHelpOptions(),
            tools={type="group",name=function() return __m("Napló és próba") end,order=4,args={
                loot=execute(__m("Lootnapló"),1,function() A.OpenHistory("LOOT") end),
                dkp=execute(__m("Saját DKP"),2,function() A.OpenHistory("DKP") end),
                guild=execute(__m("Guild DKP"),2.5,function() A.OpenHistory("GUILD") end),
                positions=execute(__m("Ablakhelyzetek visszaállítása"),3,A.ResetWindows),
                simulation=execute(__m("Szimuláció indítása"),4,function() A.StartSimulation() end),
                stop=execute(__m("Szimuláció leállítása"),5,function() A.StopSimulation() end),
                roll=execute(__m("Próba · döntő roll"),6,function() if A.sim then A.SimRound("ROLL") end end),
                reserved=execute(__m("Próba · foglalt loot"),7,function() if A.sim then A.SimReserved() end end),
                reconnect=execute(__m("Próba · olvasó ki / vissza"),8,function() if A.sim then A.SimToggleReader() end end),
            }},
        }}
        A.FrameConfiguration(E.Options.args.mortoizeGuildDKP)
        A.LocalizeOptions(E.Options.args.mortoizeGuildDKP)
    end
    A.RebuildOptions=options
    local plugin=LibStub("LibElvUIPlugin-1.0",true)
    if plugin then plugin:RegisterPlugin(addon,options) else options() end
    SLASH_MORTOIZEGUILDDKP1="/mgdkp"
    if hooksecurefunc and ChatEdit_InsertLink then
        hooksecurefunc("ChatEdit_InsertLink",function(link)
            if not A.ItemID(link) then return end
            for _, field in pairs({
                frames.catalog and frames.catalog.item,
                frames.form and frames.form.fields[1].entry,
            }) do
                if field:IsVisible() and field:HasFocus() then field:SetText(link);break end
            end
        end)
    end
    SlashCmdList.MORTOIZEGUILDDKP=function(text)
        local command,arg=A.Trim(text):match("^(%S*)%s*(.-)$")
        command=command:lower()
        if command=="rl" and A.OpenCommandCenter then A.OpenCommandCenter('RL')
        elseif command=="rl" then A.OpenRL()
        elseif command=="lm" and A.OpenCommandCenter then A.OpenCommandCenter('LM')
        elseif command=="raid" and A.OpenOperations then A.OpenOperations('raid')
        elseif command=="queue" and A.OpenOperations then A.OpenOperations('queue')
        elseif command=="requests" and A.OpenRoleSettings then A.OpenRoleSettings('raid','requests')
        elseif command=="diagnostics" and A.OpenRoleSettings then A.OpenRoleSettings('raid','diagnostics')
        elseif command=="test" then local ok,err=A.ShowBidBarTest();if not ok then A.Message(err) end
        elseif command=="hidetest" then A.HideBidBarTest()
        elseif command=="sim" then A.StartSimulation(arg=="reset")
        elseif command=="stop" then A.StopSimulation()
        elseif command=="loot" then A.OpenHistory("LOOT",arg)
        elseif command=="history" then A.OpenHistory("LOOT",arg)
        elseif command=="attendance" then A.OpenHistory("ATTENDANCE",arg)
        elseif command=="bosses" then A.OpenHistory("BOSSES",arg)
        elseif command=="dkp" then A.OpenHistory("DKP")
        elseif command=="guild" then A.OpenHistory("GUILD")
        elseif command=="catalog" then A.OpenBidderOptions()
        elseif command=="reset" then A.ResetWindows()
        else A.OpenPlayer() end
    end
end
A.ManagementWidgets={window=window,label=label,button=button,edit=edit,enabled=enabled,skin=skin,dialog=dialog}
