local function __m(value) local L=_G["ElvUI_GuildDKP_DocumentationLocale"];return L and L:Source(value)or value end
local _,A=...
local T=A.Text
function A.GuildDKPIcon(key)return 'Interface\\AddOns\\ElvUI_GuildDKP\\Textures\\'..key..'.tga'end
local gestures={
 {'LeftButton',nil,'Licitáló megnyitása / elrejtése','Show / hide bidder'}, {'RightButton',nil,'Loot Master','Loot Master'},
 {'MiddleButton',nil,'Raid Leader','Raid Leader'}, {'LeftButton','SHIFT','Raid Leader','Raid Leader'},
 {'RightButton','SHIFT','Kérelmek','Requests'}, {'LeftButton','CTRL','Raidloot','Raid loot'},
 {'RightButton','CTRL','Pénzügy','Finance'}, {'LeftButton','ALT','ElvUI konfiguráció','ElvUI configuration'},
}
function A.LauncherClick(key)
 local shift=IsShiftKeyDown and IsShiftKeyDown();local ctrl=IsControlKeyDown and IsControlKeyDown();local alt=IsAltKeyDown and IsAltKeyDown()
 if key=='LeftButton'and alt then return A.OpenRoleSettings('bidder')end
 if key=='RightButton'and shift then return A.OpenOperations('requests')end
 if key=='LeftButton'and ctrl then return A.OpenCommandCenter('LEDGER')end
 if key=='RightButton'and ctrl then return A.OpenOperations('finance')end
 if key=='MiddleButton'or key=='LeftButton'and shift then return A.OpenCommandCenter('RL')end
 if key=='RightButton'then return A.OpenCommandCenter('LM')end
 if key=='LeftButton'then return A.TogglePlayer()end
end
function A.LauncherTooltip(self)
 GameTooltip:SetOwner(self,'ANCHOR_LEFT');GameTooltip:SetText(__m("|cff76b8e7Mortoize's|r |cffd7b56dGuildDKP|r · v")..(A.version or ''),215/255,181/255,109/255)
 local buttons={LeftButton=T('Bal katt','Left click'),RightButton=T('Jobb katt','Right click'),MiddleButton=T('Középső katt','Middle click')}
 for _,row in ipairs(gestures)do local key=(row[2]and row[2]..' + 'or '')..buttons[row[1]];GameTooltip:AddLine(key..' · '..T(row[3],row[4]),.85,.85,.85)end
 GameTooltip:AddLine(A.LauncherDocked()and T('A helyzetét a gombgyűjtő kezeli.','The button dock owns its position.')or T('Pozíció: ElvUI mozgatás vagy húzás.','Position: ElvUI movers or drag.'),118/255,184/255,231/255);GameTooltip:Show()
end
function A.InitializeMinimap()
 if A.minimapButton or not Minimap then return end
 local b=CreateFrame('Button','MortoizeGuildDKP_Minimap',Minimap);b.key='launcher';b:SetSize(32,32);b:SetMovable(true);b:SetClampedToScreen(true)
 local angle=math.rad(A.Prefs().minimapAngle or 220);b:SetPoint('CENTER',Minimap,'CENTER',math.cos(angle)*80,math.sin(angle)*80)
 b.icon=b:CreateTexture(nil,'ARTWORK');b.icon:SetAllPoints();b.icon:SetTexture(A.GuildDKPIcon('launcher'))
 b:SetNormalTexture(A.GuildDKPIcon('launcher'));b:SetPushedTexture(A.GuildDKPIcon('launcher'));b:SetHighlightTexture(A.GuildDKPIcon('launcher'),'ADD')
 b:RegisterForClicks('LeftButtonUp','RightButtonUp','MiddleButtonUp');b:RegisterForDrag('LeftButton');b:EnableMouse(true)
 b:SetScript('OnClick',function(_,key)A.LauncherClick(key)end)
 b:SetScript('OnEnter',A.LauncherTooltip);b:SetScript('OnLeave',function()GameTooltip:Hide()end)
 b:SetScript('OnDragStart',function(self)if A.BeginUIDrag(self)then return end;self:StartMoving()end)
 b:SetScript('OnDragStop',function(self)if A.EndUIDrag(self)then return end;self:StopMovingOrSizing()end)
 A.minimapButton=b;A.RegisterUIPosition(b,'launcher')
end
