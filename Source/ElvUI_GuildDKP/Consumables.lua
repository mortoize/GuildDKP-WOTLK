local _,A=...
local bySpell={}
for item,row in pairs(A.ConsumableCatalog) do
 bySpell[row.spell]=bySpell[row.spell] or {};bySpell[row.spell][#bySpell[row.spell]+1]=item
end
function A.ValidateConsumableRule(item,stages)
 item=tonumber(item)
 if not A.ConsumableCatalog[item] or type(stages)~='table' or #stages==0 or #stages>30 then return nil,'INVALID_CONSUMABLE' end
 local result,seen={},{}
 for _,stage in ipairs(stages) do
  if not A.Number(stage.count,0) or not A.Number(stage.dkp,0) or seen[stage.count] then return nil,'INVALID_STAGES' end
  seen[stage.count]=true;result[#result+1]={count=stage.count,dkp=stage.dkp}
 end
 table.sort(result,function(a,b)return a.count<b.count end)
 return {item=item,category=A.ConsumableCatalog[item].category,enabled=true,stages=result}
end
function A.ConsumableReward(stages,count)
 local selected,threshold=0,-1
 for _,stage in ipairs(stages or {}) do
  if stage.count<=count and stage.count>threshold then selected=stage.dkp;threshold=stage.count end
 end
 return selected
end
local function selected(s,item)
 if s.policy and s.policy.schema==4 then return A.ProfileConsumableSelected(s,item)end
 local r=s.rewardPolicy and s.rewardPolicy.consumables and s.rewardPolicy.consumables[item]
 if r and r.enabled then return true end
 for _,p in pairs(s.rewardPolicies or {}) do if p.consumables and p.consumables[item] and p.consumables[item].enabled then return true end end
end
local function state(s)
 s.consumption=s.consumption or {players={},last={},unknown={},seen={}}
 return s.consumption
end
function A.RecordConsumable(character,item,stamp,source,eventID)
 local s=A.Active();item=tonumber(item)
 if not s or s.protocol~=3 or not A.IsRewardController() or s.monitoringClosed or not s.active or not selected(s,item) or not A.ConsumableCatalog[item] then return false end
 local name=A.Name(character);if not A.GetRoster()[name] then return false end
 local bankInfo=A.ResolveBank(character);if not bankInfo then return false end
 local st=state(s);local key=name..'/'..item
 if eventID and st.seen[eventID] then return false end
 local last=st.last[key]
 if last and (stamp and last.stamp and math.abs(stamp-last.stamp)<0.05 or GetTime()-last.at<2) then
  if eventID then st.seen[eventID]=true end;return false
 end
 if eventID then st.seen[eventID]=true end
 st.last[key]={at=GetTime(),stamp=stamp}
 local player=st.players[name] or {character=character,bank=bankInfo.bank,items={}};st.players[name]=player
 if player.bank~=bankInfo.bank then st.unknown[name]='BANK_CHANGED';return false end
 player.items[item]=(player.items[item] or 0)+1;player.source=source;player.last=time()
 st.unknown[name..'/'..A.ConsumableCatalog[item].spell]=nil
 A.Touch(s);return true
end
local inventory,recent,decreases={},{},{}
function A.InitializeConsumptionInventory()
 inventory={};recent={};decreases={}
 local s=A.Active();if not s or s.protocol~=3 then return end
 for item in pairs(A.ConsumableCatalog) do if selected(s,item) then inventory[item]=GetItemCount(item) or 0 end end
end
local function exactSelf(item,spell)
 local s=A.Active();if not s or s.protocol~=3 or s.monitoringClosed then return end
 A.saved.consumptionSerial=(A.saved.consumptionSerial or 0)+1
 local seq=A.saved.consumptionSerial;local id=s.id..':'..A.Name(A.Viewer())..':'..seq
 if A.IsRL() then A.RecordConsumable(A.Viewer(),item,time(),'SELF_INVENTORY',id)
 else A.Transmit('CONSUMABLE_USE',{session=s.id,epoch=s.roles.epoch,item=item,spell=spell,sequence=seq,at=time()},'WHISPER',s.roles.rl) end
end
local function reconcile()
 for spell,at in pairs(recent) do
  if GetTime()-at<=2 then
   local match,count=nil,0
   for _,item in ipairs(bySpell[spell] or {}) do
    if decreases[item] and math.abs(decreases[item]-at)<=2 then match=item;count=count+1 end
   end
   if count==1 then exactSelf(match,spell);recent[spell]=nil;decreases[match]=nil end
  else recent[spell]=nil end
 end
end
function A.ObserveConsumableSpell(character,spell,stamp)
 local s=A.Active();spell=tonumber(spell)
 if not s or s.protocol~=3 or not s.active or s.monitoringClosed or not bySpell[spell] then return false end
 local watching=false;for _,item in ipairs(bySpell[spell])do if selected(s,item)then watching=true;break end end;if not watching then return false end
 if A.Name(character)==A.Name(A.Viewer()) then recent[spell]=GetTime();reconcile() end
 if not A.IsRewardController() then return false end
 -- A shared cast identity cannot identify which item was consumed.
 if #bySpell[spell]~=1 then state(s).unknown[A.Name(character)..'/'..spell]='AMBIGUOUS_SPELL';return false end
 return A.RecordConsumable(character,bySpell[spell][1],stamp,'COMBAT_LOG')
end
function A.ConsumableInventoryChanged()
 local s=A.Active();if not s or s.protocol~=3 or s.monitoringClosed then return end
 for item in pairs(A.ConsumableCatalog) do if selected(s,item) then
  local count=GetItemCount(item) or 0
  if inventory[item]~=nil and inventory[item]-count==1 then decreases[item]=GetTime() end
  inventory[item]=count
 end end
 reconcile()
end
-- Observed counts are a lower bound: combat-log range and participant addon coverage vary.
function A.ConsumptionSummary(character,s)
 s=s or A.Active();local rows={};if not s then return rows end
 if s.policy and s.policy.schema==4 then return A.ProfileConsumptionSummary(character,s)end
 local key=A.Name(character);local player=s.consumption and s.consumption.players[key]
 local resolved=A.ResolveBank(character);local bank=player and player.bank or resolved and resolved.bank
 local rules={}
 for item,rule in pairs(s.rewardPolicy and s.rewardPolicy.consumables or {})do if rule.enabled then rules[item]=rule end end
 for _,policy in pairs(s.rewardPolicies or {})do for item,rule in pairs(policy.consumables or {})do if rule.enabled then rules[item]=rule end end end
 local mode=s.success and s.rewardPolicies and s.rewardPolicies[s.success.difficulty]
 if mode and mode.consumables then rules={};for item,rule in pairs(mode.consumables)do if rule.enabled then rules[item]=rule end end end
 for item,rule in pairs(rules)do
  local total,observed=0,false
  for _,other in pairs(s.consumption and s.consumption.players or {})do if other.bank==bank and other.items[item]~=nil then total=total+other.items[item];observed=true end end
  rows[#rows+1]={item=item,name=A.ConsumableCatalog[item] and A.ConsumableCatalog[item].name or 'item:'..item,count=player and player.items[item],bankCount=observed and total or nil,bank=bank}
 end
 table.sort(rows,function(a,b)return a.name<b.name end);return rows
end
function A.FinalizeModernBonuses(s)
 if s.policy and s.policy.schema==4 then return A.FinalizeProfileBonuses(s)end
 if s.bonusFinalized then return end
 if s.success and s.rewardPolicy and s.rewardPolicy.enabled and (not s.rewardPolicies[s.success.difficulty]or s.rewardPolicies[s.success.difficulty].enabled~=false)then
  local mode=s.rewardPolicies[s.success.difficulty] or {}
  local rules=mode.consumables or s.rewardPolicy.consumables or {}
  local counts={}
  for _,p in pairs(s.consumption and s.consumption.players or {}) do
   counts[p.bank]=counts[p.bank] or {}
   for item,count in pairs(p.items) do counts[p.bank][item]=(counts[p.bank][item] or 0)+count end
  end
  for bank,items in pairs(counts) do
   for item,count in pairs(items) do
    local rule=rules[item]
    if rule and rule.enabled then
     local amount=A.ConsumableReward(rule.stages,count)
     if amount>0 then A.QueueRaidReward(s,'CONSUMABLE/'..bank..'/'..item,amount,A.ConsumableCatalog[item].name..' · '..count,{{bank=bank,character=bank}},false) end
    end
   end
  end
  local bonus=mode.bonuses or s.rewardPolicy.bonuses or {}
  for bank,roles in pairs(s.bonusState and s.bonusState.roles or {}) do
   local amount=math.max(roles.TANK and bonus.tank or 0,roles.HEALER and bonus.healer or 0)
   if amount>0 then A.QueueRaidReward(s,'ROLE/'..bank,amount,A.Text('Raid szerepbónusz','Raid role bonus',true),{{bank=bank,character=bank}},false) end
  end
 end
 s.bonusFinalized=true
 local b=A.ActiveBook();b.raidBonusHistory=b.raidBonusHistory or {};b.raidBonusHistory[s.id]={raid=s.name,state=A.Copy(s.bonusState),consumption=A.Copy(s.consumption),success=A.Copy(s.success)}
end
local previous=A.HandleRoleProtocol
function A.HandleRoleProtocol(kind,d,channel,sender)
 if kind=='CONSUMABLE_USE' then
  local s=A.Active();local item=type(d)=='table' and tonumber(d.item);local row=item and A.ConsumableCatalog[item]
  if s and s.protocol==3 and A.IsRL() and channel=='WHISPER' and row and d.session==s.id and d.epoch==s.roles.epoch and d.spell==row.spell and A.GetRoster()[A.Name(sender)] and A.Number(d.sequence,1,1000000000) and type(d.at)=='number' and math.abs(time()-d.at)<=15 then
   A.RecordConsumable(sender,item,d.at,'SELF_INVENTORY',s.id..':'..A.Name(sender)..':'..d.sequence)
  end
  return true
 end
 return previous(kind,d,channel,sender)
end
local f=CreateFrame('Frame');f:RegisterEvent('BAG_UPDATE');f:RegisterEvent('COMBAT_LOG_EVENT_UNFILTERED')
f:SetScript('OnEvent',function(_,event,...)
 if A.sim then return end
 if event=='BAG_UPDATE' then A.ConsumableInventoryChanged()
 else local stamp,kind,_,name=...;if kind=='SPELL_CAST_SUCCESS' then A.ObserveConsumableSpell(name,select(9,...),stamp) end end
end)
