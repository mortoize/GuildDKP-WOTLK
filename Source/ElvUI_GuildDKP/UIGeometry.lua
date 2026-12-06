local _,A=...
local E=ElvUI[1];local T=A.Text
local registered,pending={},{}
local dragging,pendingStops={},{}
local previousLayers={}
A.UIPositions=registered
local function combat()return InCombatLockdown and InCombatLockdown()end
local labels={player={'Licitcsík','Bid strip'},management={'Raid vezérlő','Raid controls'},operations={'Raid és DKP kezelő','Raid and DKP operations'},history={'Előzmények','History'},catalog={'Lootkatalógus','Loot catalog'},lists={'Figyelések','Watches'},launcher={'GuildDKP ikon','GuildDKP launcher'}}
function A.LauncherDocked()
 local dock=MortoizeCarboniteRevisited and MortoizeCarboniteRevisited.MinimapDock
 if dock and dock.enabled and A.minimapButton and dock.items[A.minimapButton]then return true end
 local b=A.minimapButton;local parent=b and b.GetParent and b:GetParent()
 return parent~=nil and parent~=Minimap and parent~=UIParent
end
function A.UpdateMoverLayer(frame)
 local mover=frame and frame.mover;if not mover then return end
 if mover:IsShown()then
  if not previousLayers[frame]then previousLayers[frame]=frame.GetFrameStrata and frame:GetFrameStrata()or 'DIALOG'end
  -- Keep the drag surface above dialog windows and all preview controls.
  -- ElvUI's FULLSCREEN_DIALOG configuration popup still remains above it.
  mover:SetFrameStrata('FULLSCREEN');frame:SetFrameStrata('MEDIUM')
 elseif previousLayers[frame]then
  mover:SetFrameStrata('DIALOG')
  local layer=previousLayers[frame];previousLayers[frame]=nil
  if frame.key=='player'then layer=frame.preview and 'TOOLTIP'or 'DIALOG'end
  frame:SetFrameStrata(layer)
 end
end
function A.RegisterUIPosition(frame,key)
 if not frame or not E.CreateMover or key=='form'or key=='operationConfirmation'or key=='operationPicker'or key=='selectionSidekick'or key=='dkpSidekick'then return false end
 if combat()then pending[key]=frame;return false end
 if registered[key]then return true end
 if key=='launcher'and A.LauncherDocked()then pending[key]=frame;return false end
 if E.ConfigModeLayouts and E.ConfigModeLocalizedStrings then
  for key,label in pairs({GUILDDKP='GuildDKP',GUILDDKP_BIDDER=T('GuildDKP · Licitcsík','GuildDKP · Bid strip')})do
   local found;for _,v in ipairs(E.ConfigModeLayouts)do if v==key then found=true end end
   if not found then E.ConfigModeLayouts[#E.ConfigModeLayouts+1]=key end;E.ConfigModeLocalizedStrings[key]=label
  end
 end
 local name='MortoizeGuildDKP_'..key..'Mover';local title=labels[key]and T(unpack(labels[key]))or key
 local label='GuildDKP · '..title
 if key=='player'then frame.dirtyWidth=A.BidBarWidth()+34;frame.dirtyHeight=28 end
 local types='ALL,GENERAL,GUILDDKP'..(key=='player'and ',GUILDDKP_BIDDER'or '')
 E:CreateMover(frame,name,label,true,nil,nil,types,nil,'mortoizeGuildDKP,help,display')
 if not frame.mover then pending[key]=frame;return false end
 frame.mover:HookScript('OnShow',function()A.UpdateMoverLayer(frame)end)
 frame.mover:HookScript('OnHide',function()A.UpdateMoverLayer(frame)end)
 registered[key]={frame=frame,name=name,label=label};pending[key]=nil;return true
end
function A.BeginUIDrag(frame)
 if combat()then return true end
 if frame==A.minimapButton and A.LauncherDocked()then return true end
 if frame.mover then
  -- Native OnDragStart shows a coordinate updater that requires the lazy nudge UI.
  -- Direct title/strip/icon dragging can happen before ElvUI move mode was opened.
  if not _G.ElvUIMoverNudgeWindow and E.CreateMoverPopup then E:CreateMoverPopup()end
  if not _G.ElvUIMoverNudgeWindow then return true end
  if dragging[frame]then A.EndUIDrag(frame)end
  local mover=frame.mover;local fn=mover:GetScript('OnDragStart')
  if fn then
   if E.AssignFrameToNudge then E.AssignFrameToNudge(mover)end
   fn(mover);dragging[frame]=mover
  end
  return true
 end
 return false
end
function A.EndUIDrag(frame)
 local mover=dragging[frame]
 if mover then
  if combat()then pendingStops[frame]=true;return true end
  local fn=mover:GetScript('OnDragStop');if fn then fn(mover)end
  dragging[frame]=nil;pendingStops[frame]=nil
 end
 return frame.mover~=nil
end
function A.SetUIPosition(frame,point,x,y,relative)
 if combat()then return nil end
 if frame==A.minimapButton and A.LauncherDocked()then return nil end
 local target=frame.mover or frame;target:ClearAllPoints();target:SetPoint(point,UIParent,relative or point,x,y)
 if frame.mover and E.SaveMoverPosition then E:SaveMoverPosition(frame.mover.name or registered[frame.key or 'launcher']and registered[frame.key or 'launcher'].name)end
 return true
end
function A.MoveGuildDKPWindows()
 if combat()then return end
 for key,frame in pairs(A.UIFrames or {})do A.RegisterUIPosition(frame,key)end
 if A.minimapButton then A.RegisterUIPosition(A.minimapButton,'launcher')end
 if E.ToggleMoveMode then E:ToggleMoveMode('GUILDDKP')end
end
function A.MoveBidBar()
 if combat()then return end
 A.ShowBidBarTest();local frame=A.UIFrames and A.UIFrames.player;if not frame then return end
 A.RegisterUIPosition(frame,'player')
 if E.ToggleMoveMode then E:ToggleMoveMode('GUILDDKP_BIDDER')end
end
function A.CenterBidBar()
 if combat()then return nil end
 local f=A.UIFrames and A.UIFrames.player;if not f then A.ShowBidBarTest();f=A.UIFrames and A.UIFrames.player end
 if not f then return end
 return A.SetBidBarPosition('CENTER',0,0,'CENTER')
end
function A.BidBarWidth()return math.max(300,math.min(800,tonumber(A.Prefs().bidBarWidth)or 328))end
function A.LayoutBidBar(f)
 if combat()then return end
 local width=A.BidBarWidth();if f.layoutWidth==width then return end;f.layoutWidth=width
 f.dirtyWidth=width+34;f.dirtyHeight=28;f:SetWidth(width+34);f.bar:SetWidth(width);f.timer:SetWidth(width-2)
 f.item:SetWidth(width-178);f.info:SetWidth(width-120);f.time:ClearAllPoints();f.time:SetPoint('TOPLEFT',f.bar,'TOPLEFT',width-62,-3)
 f.status:SetWidth(width);f.details:SetWidth(width);f.testControls:SetWidth(width)
 if f.applyRules then f.applyRules:SetWidth(width-230)end
 local col=(width-8)/3
 for i,b in ipairs({f.testCountdown,f.testRival,f.testReset})do b:ClearAllPoints();b:SetPoint('TOPLEFT',f.testControls,'TOPLEFT',(i-1)*(col+4),0);b:SetWidth(col)end
 for i,b in ipairs({f.testMode,f.testHide})do b:ClearAllPoints();b:SetPoint('TOPLEFT',f.testControls,'TOPLEFT',(i-1)*(width+4)/2,-29);b:SetWidth((width-4)/2)end
 if f.mover then f.mover:SetSize(width+34,28)end
end
local barOptions=A.BidBarOptions
function A.BidBarOptions()
 local options=barOptions();local args=options.args
 args.help.name=T('A helyzetet az ElvUI mozgató kezeli. A tesztcsík a számláló indításáig teljes. A szélesség a valódi csíkra is érvényes.','ElvUI movers own position. The preview stays full until countdown starts. Width also applies to the live strip.')
 args.width={type='range',name=T('Licitcsík szélessége','Bid strip width'),order=4.1,min=300,max=800,step=1,get=A.BidBarWidth,set=function(_,v)A.Prefs().bidBarWidth=v;local f=A.UIFrames and A.UIFrames.player;if f then A.LayoutBidBar(f)end end}
 args.center={type='execute',name=T('Középre igazítás','Center on screen'),order=4.2,func=A.CenterBidBar}
 if E.CreateMover then
  args.anchor=nil;args.x=nil;args.y=nil;args.lock=nil
  args.move.name=T('Csak a licitcsík mozgatása','Move only the bid strip');args.move.func=A.MoveBidBar
 end
 return options
end
local reset=A.ResetBidBarPosition
function A.ResetBidBarPosition()
 if combat()then return end
 local item=registered.player;if item and E.ResetMovers and not combat()then E:ResetMovers(item.label);return true end
 return reset()
end
local resetAll=A.ResetWindows
function A.ResetWindows()
 if combat()then return end
 resetAll();if E.ResetMovers then for _,item in pairs(registered)do if item.frame~=A.minimapButton or not A.LauncherDocked()then E:ResetMovers(item.label)end end end
end
local last=0;local tick=CreateFrame('Frame');tick:SetScript('OnUpdate',function()
 if not A.settings or GetTime()-last<.3 then return end;last=GetTime()
 if not combat()then
  for frame in pairs(pendingStops)do A.EndUIDrag(frame)end
  for key,frame in pairs(pending)do A.RegisterUIPosition(frame,key)end
  for key,frame in pairs(A.UIFrames or {})do A.RegisterUIPosition(frame,key)end
  local item=registered.launcher
  if item and E.DisabledMovers and E.CreatedMovers then
   if A.LauncherDocked()and E.CreatedMovers[item.name]then E:DisableMover(item.name)
   elseif not A.LauncherDocked()and E.DisabledMovers[item.name]then E:EnableMover(item.name)end
  end
 end
 local f=A.UIFrames and A.UIFrames.player;if f then A.LayoutBidBar(f)end
end)
