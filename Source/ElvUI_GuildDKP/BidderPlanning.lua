local function __m(value) local L=_G["ElvUI_GuildDKP_DocumentationLocale"];return L and L:Source(value)or value end
local _,A=...
local watchRows,editWatch={},nil
function A.BidItemIsBiS(id,profile)
 local gl=ElvUI[1].GearLens;local p=gl and gl.byID and gl.byID[profile]
 if not p or not gl.Claim then return false end
 -- Claim only needs the ID. Do not reread/score an item to look up its reference badge.
 local claim=gl:Claim({id=id},p)
 return type(claim)=='table' and claim[1]==1
end
function A.SuggestBidMax(id,spec,rule)
 if A.IsOtherRaidLoot(id) then return nil,'egyéb raidloot: állíts kézi MAX-ot, a nettó DKP-n belül' end
 local upgrade,why=A.BidUpgrade(id,spec,true)
 if not upgrade or not upgrade.good then return nil,why=='PENDING' and 'GLS számítás folyamatban' or 'csak upgrade-re' end
 local pct=upgrade.pct
 if type(pct)~='number' or pct~=pct or pct<=0 or pct==math.huge then return nil,'nincs pozitív százalékos összevetés' end
 local prefs=A.Prefs();local base=rule or prefs.bidder[spec]
 local session=A.PlayerSession()
 local balance=session and session.legacy and A.BidderBalance(session,false) or A.MyBalance()
 if type(balance)~='number' or balance~=balance or math.abs(balance)==math.huge then
  return nil,'a nettó DKP még ismeretlen'
 end
 balance=math.floor(math.max(0,balance))
 if balance<base.min then return nil,'a nettó DKP a minimum alatt van' end
 local gl=ElvUI[1].GearLens
 local profile=upgrade.profile or (spec=='OS' and prefs.osProfile or gl and gl.context and gl.context.activeProfile)
 if A.BidItemIsBiS(id,profile) then
  local format='BiS · ALL-IN · nettó %d DKP · %+.1f%% upgrade';return balance,string.format(A.LocalizeText and A.LocalizeText(format)or format,balance,pct)
 end
 local threshold=prefs.bidRecommendationPct or 20
 if threshold<=0 then threshold=20 end
 local fraction=0.8*math.min(1,pct/threshold)
 if base.min>math.floor(balance*0.8) then return nil,'a MIN meghaladja a nem BiS nettó DKP-keretet (80%)' end
 local raw=balance*fraction
 local amount=math.min(balance,math.max(base.min,math.floor(raw/base.step)*base.step))
 local format='%+.1f%% upgrade · nettó %d DKP %.0f%%-a · BiS: teljes nettó DKP';return amount,string.format(A.LocalizeText and A.LocalizeText(format)or format,pct,balance,100*fraction)
end
function A.NormalizeBidWatches()
 local prefs=A.Prefs();local list=prefs.wishlist;local keys={}
 for key in pairs(list) do keys[#keys+1]=key end
 table.sort(keys,function(a,b) return (type(a)=='number' and '0' or '1')..tostring(a)<(type(b)=='number' and '0' or '1')..tostring(b) end)
 local canonical={}
 for _,key in ipairs(keys) do
  local id=A.ItemID(key);local rules=list[key]
  if id and type(rules)=='table' then
   canonical[id]=canonical[id] or {}
   for spec,rule in pairs(rules) do
    local old=canonical[id][spec]
    if not old then canonical[id][spec]=rule
    elseif old~=rule and type(old)=='table' and type(rule)=='table' and
     (old.min~=rule.min or old.max~=rule.max or old.step~=rule.step or old.auto~=rule.auto) then
     prefs.watchKeyConflicts=prefs.watchKeyConflicts or {}
     prefs.watchKeyConflicts[#prefs.watchKeyConflicts+1]={key=key,spec=spec,rule=A.Copy(rule)}
    end
   end
  else canonical[key]=rules end
 end
 for key in pairs(list) do list[key]=nil end
 for key,rules in pairs(canonical) do list[key]=rules end
end
function A.SaveBidWatch(id,spec,rule)
 id=A.ItemID(id)
 if not id or (spec~='MS' and spec~='OS') or not A.ValidBidRule(rule) then return nil,'1 ≤ MIN ≤ MAX; STEP ≥ 1. A szabály nincs mentve.' end
 A.NormalizeBidWatches()
 local saved=A.Copy(rule);saved.spec=spec
 local list=A.Prefs().wishlist;list[id]=list[id] or {};list[id][spec]=saved
 A.SetWatchAuto(id,spec,saved.auto,true)
 A.watchInlineEditor=nil
 if A.BidWatchChanged then A.BidWatchChanged(id,spec) end
 A.NotifyBidderConfiguration(true)
 return true
end
function A.RemoveBidWatch(id,spec,silent)
 id=A.ItemID(id);if not id then return end
 A.NormalizeBidWatches()
 local list=A.Prefs().wishlist;local rules=list[id]
 if rules then
  for _,kind in ipairs({'MS','OS'}) do if not spec or spec==kind then A.SetWatchAuto(id,kind,false,true);rules[kind]=nil end end
  if not spec or not next(rules) then list[id]=nil end
 end
 if A.watchInlineEditor and A.watchInlineEditor.id==id then A.watchInlineEditor=nil end
 if A.BidWatchChanged then A.BidWatchChanged(id,spec or A.Prefs().bidderEditSpec or 'MS') end
 if not silent then A.NotifyBidderConfiguration(true) end
end
function A.OpenInlineWatch(id,spec)
 A.watchInlineEditor={id=id,spec=spec,rule=A.Copy(A.BidRule(id,spec))}
end
function A.SetWatchAuto(id,spec,enabled,silent)
 id=A.ItemID(id);if not id or (spec~='MS' and spec~='OS') then return end
 local rules=A.Prefs().wishlist[id];local rule=rules and rules[spec]
 if not rule then
  if not enabled then return end
  rule=A.Copy(A.BidRule(id,spec));rule.spec=spec
  rules=rules or {};A.Prefs().wishlist[id]=rules;rules[spec]=rule
 end
 rule.auto=enabled==true
 local editing=A.watchInlineEditor
 if editing and editing.id==id and editing.spec==spec then editing.rule.auto=rule.auto end
 if A.BidWatchChanged then A.BidWatchChanged(id,spec) end
 local session=A.PlayerSession();local round=session and session.round
 if round and round.item==id and round.spec==spec then
  -- Explicit checkbox permission; normal upgrade/funds/round gates still apply.
  local active=A.BidRule(id,spec)
  active.id=round.id;active.auto=enabled==true;A.roundAuto=active
 end
 if not silent and A.NotifyBidderConfiguration then A.NotifyBidderConfiguration(true) end
end
function A.BidWatchSummary(id,spec)
 local rules=A.Prefs().wishlist[id];local rule=rules and rules[spec]
 local effective=A.BidRule(id,spec)
 return spec..' '..effective.min..' / '..effective.max..' / '..effective.step..(not rule and ' (új)' or '')
end
function A.EditBidWatch(id,spec) if editWatch then editWatch(id,spec) end end
function A.RefreshBidWatchOptions()
 A.NormalizeBidWatches()
 for k in pairs(watchRows) do watchRows[k]=nil end
 watchRows.columns={type='description',dialogControl='MortoizeGuildDKPWatchHeader',name=function() return __m('Columns') end,order=0,width='full'}
 local ids={};for id,rules in pairs(A.Prefs().wishlist or {}) do
  if rules.MS or rules.OS then ids[#ids+1]=id end
 end
 table.sort(ids,function(a,b) return A.Label(a)<A.Label(b) end)
 for n,id in ipairs(ids) do
  watchRows[tostring(id)]={type='description',dialogControl='MortoizeGuildDKPWatchRow',
   name=tostring(id),order=n,width='full'}
 end
 if #ids==0 then watchRows.empty={type='description',name=function() return __m('Még nincs mentett figyelés. Válassz upgrade-et, állítsd a MAX-ot és mentsd.') end,order=1} end
end
function A.BidWatchOptions(edit)
 editWatch=edit;A.RefreshBidWatchOptions();return watchRows
end
function A.ShowBidItemTooltip(frame,id)
 if not id or not GameTooltip then return end
 GameTooltip:SetOwner(frame,'ANCHOR_RIGHT');GameTooltip:SetHyperlink('item:'..id);GameTooltip:Show()
end
function A.BidItemSelectorOpen()
 return A.bidItemSelector and A.bidItemSelector.open==true or false
end
function A.BidDropdownOpen()
 if A.BidItemSelectorOpen() then return true end
 local gui=LibStub and LibStub('AceGUI-3.0',true)
 local focused=gui and gui.FocusedWidget
 return focused and focused.open==true or false
end
function A.BidderUIBusy()
 if A.ConfigurationHasFocus and A.ConfigurationHasFocus()then return true end
 if A.BidDropdownOpen() then return true end
 local gui=LibStub and LibStub('AceGUI-3.0',true)
 local focused=gui and gui.FocusedWidget
 if focused and focused.editbox and focused.editbox:HasFocus() then return true end
 return A.watchInlineEditor~=nil and A.watchEditorWidget~=nil and A.watchEditorWidget.frame:IsShown()
end
function A.RegisterBidItemWidgets()
 if A.RegisterWatchRowWidget then A.RegisterWatchRowWidget() end
 local gui=LibStub and LibStub('AceGUI-3.0',true)
 if not gui then return end
 if not gui:GetWidgetVersion('MortoizeGuildDKPItem') then
  gui:RegisterWidgetType('MortoizeGuildDKPItem',function()
   local w=gui:Create('Dropdown-Item-Toggle');w.type='MortoizeGuildDKPItem'
   w.frame:HookScript('OnEnter',function() A.ShowBidItemTooltip(w.frame,A.ItemID(w.userdata.value)) end)
   w.frame:HookScript('OnLeave',function() GameTooltip:Hide() end)
   w.frame:HookScript('OnHide',function() GameTooltip:Hide() end)
   return w
  end,1)
 end
 if not gui:GetWidgetVersion('MortoizeGuildDKPItemSelect') then
  gui:RegisterWidgetType('MortoizeGuildDKPItemSelect',function()
   local w=gui:Create('Dropdown')
   -- The wrapper's outer Create calls OnAcquire again; release the first pullout.
   if w.OnRelease then w:OnRelease() end
   w.type='MortoizeGuildDKPItemSelect'
   local acquire,release=w.OnAcquire,w.OnRelease
   w.OnAcquire=function(self)
    acquire(self);A.bidItemSelector=self
    self.text:SetJustifyH('LEFT')
   end
   w.OnRelease=function(self)
    if A.bidItemSelector==self then A.bidItemSelector=nil end
    release(self)
   end
   local function enter() A.ShowBidItemTooltip(w.frame,A.ItemID(w:GetValue())) end
   -- Only the native click surfaces receive mouse input. Mouse-enabled parent
   -- frames can cover the skin-reparented arrow/button cover without an OnClick.
   for _,frame in ipairs({w.button,w.button_cover}) do
    frame:HookScript('OnEnter',enter)
    frame:HookScript('OnLeave',function() GameTooltip:Hide() end)
   end
   return w
  end,1)
 end
 if not gui:GetWidgetVersion('MortoizeGuildDKPItemLink') then
  gui:RegisterWidgetType('MortoizeGuildDKPItemLink',function()
   local w=gui:Create('Label');w.type='MortoizeGuildDKPItemLink'
   local release=w.OnRelease
   w.frame:HookScript('OnShow',function()
    local parent=w.parent;local title=parent and parent.titletext and parent.titletext:GetText()
    if title and title:find('Figyelés beállítása',1,true) and parent.content then
     local border=parent.content:GetParent()
     A.AcquireSectionBorder(w,border)
    end
   end)
   w.OnRelease=function(self)
    A.ReleaseSectionBorder(self)
    if release then release(self) end
   end
   local set=w.SetText
   w.SetText=function(self,text) self.bidItem=A.ItemID(text);set(self,text) end
   w.frame:EnableMouse(true)
   w.frame:HookScript('OnEnter',function() A.ShowBidItemTooltip(w.frame,w.bidItem) end)
   w.frame:HookScript('OnLeave',function() GameTooltip:Hide() end)
   w.frame:HookScript('OnHide',function() GameTooltip:Hide();A.ReleaseSectionBorder(w)end)
   return w
  end,1)
 end
end
