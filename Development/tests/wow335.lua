ITEM_BIND_ON_EQUIP='Binds when equipped';ITEM_BIND_ON_PICKUP='Binds when picked up';RETRIEVING_ITEM_INFO='Retrieving item information'
local noop=function() end
strmatch, strsub, strfind, format, strlen = string.match, string.sub, string.find, string.format, string.len
local methods={}
for _, name in ipairs({"SetSize","SetWidth","SetHeight","SetJustifyH","SetWordWrap","SetBackdrop","SetBackdropColor",
    "SetBackdropBorderColor","SetHighlightTexture","SetAutoFocus","SetMaxLetters","ClearFocus","SetMovable",
    "SetClampedToScreen","EnableMouse","SetFrameStrata","RegisterForDrag","Raise","StartMoving",
    "StopMovingOrSizing","ClearAllPoints","SetAlpha","RegisterEvent","SetOwner","SetHyperlink","SetTexture"}) do methods[name]=noop end
function methods:RegisterForClicks(...) self.clickEvents={...} end
function methods:SetParent(parent) self.parent=parent end
function methods:SetAllPoints() end
function methods:SetNormalTexture(t) self.normalTexture=t end
function methods:SetPushedTexture(t) self.pushedTexture=t end
function methods:SetHighlightTexture(t) self.highlightTexture=t end
function methods:SetPoint(...) self.point={...} end
function methods:GetPoint()
 local p=self.point or {}
 -- Native GetPoint expands the short SetPoint(point,x,y) overload.
 if type(p[2])=='number'then return p[1],self.parent,p[1],p[2],p[3]end
 return unpack(p)
end
function methods:SetText(value)
    if self.kind=="FontString" then assert(self.fontSet,"<unnamed>:SetText(): Font not set") end
    self.text=value
end
function methods:SetFont(path,size,style)
    assert(type(path)=="string" and type(size)=="number" and size>0)
    self.fontPath,self.fontSize,self.fontStyle,self.fontSet=path,size,style,true
    return true
end
function methods:GetText() return self.text or "" end
function methods:HasFocus() return false end
function methods:SetScript(event,handler) self.scripts[event]=handler end
function methods:HookScript(event,handler)
    local before=self.scripts[event]
    self.scripts[event]=function(...) if before then before(...) end;handler(...) end
end
function methods:Show() self.hidden=false end
function methods:Hide() self.hidden=true end
function methods:IsShown() return not self.hidden end
function methods:IsVisible() return self:IsShown() and (not self.parent or self.parent:IsVisible()) end
function methods:Enable() self.disabled=false end
function methods:Disable() self.disabled=true end
function methods:GetName() return self.name end
function methods:CreateFontString(name,layer,template)
    local f=CreateFrame("FontString",name,self)
    f.fontSet=template~=nil;f.fontTemplate=template
    return f
end
function methods:CreateTexture() return CreateFrame("Texture",nil,self) end
function methods:GetID() return self.id end
function methods:Click()
    if not self.disabled and self.scripts.OnClick then self.scripts.OnClick(self,"LeftButton") end
end
Frames, NamedFrames = {}, {}
function CreateFrame(kind,name,parent)
    local f=setmetatable({kind=kind,name=name,parent=parent,scripts={}}, {__index=methods})
    Frames[#Frames+1]=f
    if name then NamedFrames[name]=f end
    if kind=='GameTooltip' and name=='MortoizeGuildDKP_BindingScan' then
        f.ClearLines=function(self) self.lines={} end
        f.SetHyperlink=function(self,link)
            local id=tonumber(link:match('item:(%d+)'))
            self.lines=MockBindingLines and MockBindingLines[id] or {'Item '..id,ITEM_BIND_ON_PICKUP}
            for i,text in ipairs(self.lines) do _G[name..'TextLeft'..i]={GetText=function() return text end} end
            BindingScans=(BindingScans or 0)+1
        end
        f.NumLines=function(self) return #self.lines end
    end
    return f
end
function Click(parent, text)
    for _, button in ipairs(Frames) do
        local ancestor=button.parent
        while ancestor and ancestor~=NamedFrames[parent] do ancestor=ancestor.parent end
        if ancestor==NamedFrames[parent] and button.caption and button.caption:GetText()==text then
            assert(not button.disabled,"Disabled button: "..text)
            button:Click()
            return
        end
    end
    error("Missing button: "..text)
end
function Event(event,...)
    for _, frame in ipairs(Frames) do
        if frame.scripts.OnEvent then frame.scripts.OnEvent(frame,event,...) end
    end
end
function Advance(seconds)
    Now=Now+seconds
    for _, frame in ipairs(Frames) do if frame.scripts.OnUpdate then frame.scripts.OnUpdate(frame,seconds) end end
end
Now, Grouped = 100,true
Me="Writer"
function GetTime() return Now end
function time() return 1800000000+math.floor(Now) end
function date() return "01.01. 00:00" end
function UnitName(unit)
    if unit=="player" then return Me end
    if Grouped and unit=="raid1" then return "Writer" end
    if Grouped and unit=="raid2" then return "Reader" end
    if Grouped and unit=="raid3" then return "Chatbidder" end
    if unit=="target" then return Boss end
end
function UnitGUID(unit) if unit=="target" and Boss then return "BossGUID" end;return UnitName(unit) end
function UnitIsDead(unit) return unit=="target" and Boss~=nil end
function UnitIsUnit(l,r) return UnitName(l)==UnitName(r) end
function GetRealmName() return "Test realm" end
function GetGuildInfo() return "Test guild" end
function IsInGuild() return true end
function GetNumGuildMembers() return 3 end
Notes={Writer="N:300 B:600 G",Reader="N:220 B:400",Chatbidder="N:220 B:400"}
function GetGuildRosterInfo(i)
    local name=({"Writer","Reader","Chatbidder"})[i]
    return name,i==1 and "Guild Master" or "Member",i==1 and 0 or 3,nil,nil,nil,"",CanViewOfficerNote() and Notes[name] or ""
end
function GetNumRaidMembers() return Grouped and 3 or 0 end
function GetNumPartyMembers() return 0 end
function GetRaidRosterInfo(i) return UnitName("raid"..i), i==1 and 2 or 0 end
function IsGuildLeader() return Me=="Writer" end
function CanViewOfficerNote() return Me=="Writer" end
function CanEditOfficerNote() return Me=="Writer" end
function GuildRosterSetOfficerNote(i,note)
    assert(CanEditOfficerNote())
    NoteWrites=(NoteWrites or 0)+1
    local name=GetGuildRosterInfo(i)
    if DeferNote then PendingNote={name,note} else Notes[name]=note end
end
function GuildRoster() end
function IsAddOnLoaded() return true end
function LoadAddOn() end
function GetInstanceInfo() return "Icecrown Citadel","raid",4,"25 Player (Heroic)",25,1,true end
function GetRaidDifficulty() return 4 end
function GetItemInfo(id) return "Item "..id,"|cffa335ee|Hitem:"..id.."|h[Item "..id.."]|h|r",4,277,80,"Armor",nil,nil,"INVTYPE_TRINKET" end
function GetLootMethod() return "master",nil,1 end
function GetNumLootItems() return #LootSlots end
function GetLootSlotLink(slot) return LootSlots[slot] end
function GetMasterLootCandidate(index) return index==3 and "Reader" or nil end
function GiveMasterLoot(slot,index) NativeTransfer={slot,index} end
function RandomRoll() NativeRoll=true end
function SendChatMessage(message,channel,_,target) ChatOut[#ChatOut+1]={message,channel,target} end
function MouseIsOver(widget) return MouseOver==widget end
function GetCursorInfo()
    if CursorItem then return "item",CursorItem,select(2,GetItemInfo(CursorItem)) end
end
function ClearCursor() CursorItem=nil end
ChatOut, NetOut, LootSlots = {},{},{}
UIParent=CreateFrame("Frame","UIParent")
GameTooltip=CreateFrame("Frame","GameTooltip")
UISpecialFrames, SlashCmdList = {}, {}
DEFAULT_CHAT_FRAME={AddMessage=noop}
local serializer
local comm={
    RegisterComm=function(_,prefix,callback)
      if prefix=="MORTGDKP2" then LegacyReceive=function(payload,channel,sender) callback(prefix,payload,channel,sender) end end
    end,
    SendCommMessage=function(_,prefix,payload,channel,target)
        NetOut[#NetOut+1]={prefix,payload,channel,target}
    end
}
function MockLibrary(name)
    if name=="AceComm-3.0" then return comm end
    if name=="AceSerializer-3.0" then return serializer end
end
function SetSerializer(value) serializer=value end
ElvUI={{Options={args={}},NewModule=function(_,name) return {GetName=function() return name end} end,
    RegisterModule=function(_,_,callback) Initialize=callback end}}

-- UI errors are fatal in the harness, as opposed to silently disappearing in pcall.
function geterrorhandler() return function(message) error(message,0) end end

function methods:SetScrollChild(child)self.scrollChild=child end
function methods:SetVerticalScroll(value)self.verticalScroll=value end
function methods:GetVerticalScroll()return self.verticalScroll or 0 end
function methods:SetMultiLine(value)self.multiline=value end
function methods:Insert(text)self:SetText(self:GetText()..text)end
function methods:SetChecked(value)self.checked=not not value end
function methods:GetChecked()return self.checked end
function methods:GetWidth()return self.width or 650 end
function methods:GetHeight()return self.height or 500 end

function methods:GetParent()return self.parent end
function methods:GetFrameLevel()return self.level or(self.parent and self.parent:GetFrameLevel()+1)or 0 end
function methods:SetFrameLevel(value)self.level=value end
function methods:SetScale(value)self.scale=value end
function methods:GetScale()return self.scale or 1 end
-- Callback tests can inspect a presentation-independent view. Only explicitly
-- tagged layout sections are flattened; native tree/row groups stay intact.
function ConfigurationView(node)
 local copy={};for key,value in pairs(node)do copy[key]=value end
 if node.args then
  copy.args={}
  for key,value in pairs(node.args)do
   if value.type=='group'and value.inline and type(value.arg)=='table'and value.arg.mgdkpSection then
    local section=ConfigurationView(value)
    for child,option in pairs(section.args)do if child~='sectionBorder'then assert(copy.args[child]==nil,'ambiguous section key '..child);copy.args[child]=option end end
   else copy.args[key]=ConfigurationView(value)end
  end
 end
 return copy
end

function Receive(payload,channel,sender)
  if A and A.BoundedReceive then
    local prefix="MORTGDKP2";local size=254-#prefix
    if #payload<=size then A.BoundedReceive(prefix,payload,channel,sender)
    else
      size=size-1;local pos=1;A.BoundedReceive(prefix.."\1",payload:sub(pos,pos+size-1),channel,sender);pos=pos+size
      while pos+size<=#payload do A.BoundedReceive(prefix.."\2",payload:sub(pos,pos+size-1),channel,sender);pos=pos+size end
      A.BoundedReceive(prefix.."\3",payload:sub(pos),channel,sender)
    end
    local f=A.commGuardFrame
    if f and f.scripts and f.scripts.OnUpdate then f.scripts.OnUpdate(f,.016)end
  elseif LegacyReceive then LegacyReceive(payload,channel,sender)end
end
