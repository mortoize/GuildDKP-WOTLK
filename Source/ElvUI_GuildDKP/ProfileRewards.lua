local _,A=...
-- Curated high-end elixir classification; item names remain English.
local battle={[39666]=true,[40068]=true,[40070]=true,[40073]=true,[44325]=true,[44327]=true,[44329]=true,[44330]=true,[44331]=true}
local guardian={[40072]=true,[40078]=true,[40097]=true,[40109]=true,[44328]=true,[44332]=true}
function A.ConsumableUnitType(item)
 local row=A.ConsumableCatalog[item];if not row then return end
 if row.category=='POTION'then return 'POTION'end
 if row.category=='FLASK'then return 'FLASK'end
 if battle[item]then return 'BATTLE'end;if guardian[item]then return 'GUARDIAN'end
end
function A.ProfileConsumableSelected(s,item)
 local p=s.policy and s.policy.consumables;if not p or not p.enabled then return false end
 for _,group in pairs(p.groups)do if group.items[item]then return true end end;return false
end
function A.ProfileConsumableCounts(s)
 local profile=s.policy and s.policy.consumables;local banks,characters={},{}
 if not profile then return banks,characters end
 for key,p in pairs(s.consumption and s.consumption.players or {})do
  local c={POTION=0,FLASK=0,BATTLE=0,GUARDIAN=0,observed=false,bank=p.bank}
  for item,count in pairs(p.items)do
   local kind=A.ConsumableUnitType(item);local group=kind=='POTION'and profile.groups.POTION or profile.groups.FLASK_ELIXIR
   if kind and group.items[item]then c[kind]=c[kind]+count;c.observed=true end
  end
  c.FLASK_ELIXIR=c.FLASK+math.min(c.BATTLE,c.GUARDIAN);characters[key]=c
  local b=banks[p.bank]or {POTION=0,FLASK_ELIXIR=0,observed=false};banks[p.bank]=b
  b.POTION=b.POTION+c.POTION;b.FLASK_ELIXIR=b.FLASK_ELIXIR+c.FLASK_ELIXIR;b.observed=b.observed or c.observed
 end
 return banks,characters
end
function A.ProfileConsumptionSummary(character,s)
 local banks,chars=A.ProfileConsumableCounts(s);local p=chars[A.Name(character)];local resolved=A.ResolveBank(character)
 local bank=p and p.bank or resolved and resolved.bank;local b=bank and banks[bank];local rows={}
 for _,key in ipairs({'POTION','FLASK_ELIXIR'})do rows[#rows+1]={name=key=='POTION'and 'Potion'or 'Flask / Elixir',bank=bank,count=p and p.observed and p[key]or nil,bankCount=b and b.observed and b[key]or nil}end
 return rows
end
function A.FinalizeProfileBonuses(s)
 if s.bonusFinalized then return end
 if s.success then
  local profile=s.policy.consumables;local mode=s.success.difficulty:match(' (NM)$')or s.success.difficulty:match(' (HC)$')
  if profile and profile.enabled and profile.modes[mode]then
   local banks=A.ProfileConsumableCounts(s)
   for bank,counts in pairs(banks)do for _,key in ipairs({'POTION','FLASK_ELIXIR'})do
    local amount=A.ConsumableReward(profile.groups[key].stages,counts[key])
    if amount>0 and counts.observed then A.QueueRaidReward(s,'CONSUMABLE_GROUP/'..bank..'/'..key,amount,key..' · '..counts[key],{{bank=bank,character=bank}},false)end
   end end
  end
  local role=s.policy.roles
  if role then for bank,roles in pairs(s.bonusState and s.bonusState.roles or {})do
   local amount=math.max(role.tankEnabled and roles.TANK and role.tank or 0,role.healerEnabled and roles.HEALER and role.healer or 0)
   if amount>0 then A.QueueRaidReward(s,'ROLE/'..bank,amount,A.Text('Raid szerepbónusz','Raid role bonus',true),{{bank=bank,character=bank}},false)end
  end end
 end
 s.bonusFinalized=true
 local book=A.ActiveBook();book.raidBonusHistory=book.raidBonusHistory or {};book.raidBonusHistory[s.id]={raid=s.name,state=A.Copy(s.bonusState),consumption=A.Copy(s.consumption),success=A.Copy(s.success),schema=4}
end
function A.ProfileNeedsFinance(bundle)
 local r=bundle.raid
 for _,p in pairs(r.modes or {})do if p.enabled then if(tonumber(p.boss)or 0)>0 then return true end;for _,n in pairs(p.bossValues or {})do if(tonumber(n)or 0)>0 then return true end end end end
 if r.common.completionEnabled and((tonumber(r.modes.NM.finish)or 0)>0 or(tonumber(r.modes.HC.finish)or 0)>0)then return true end
 local c=bundle.consumables;if c and c.enabled then for _,g in pairs(c.groups)do for _,s in ipairs(g.stages)do if s.dkp>0 then return true end end end end
 local roles=bundle.roles;if roles and(roles.tankEnabled and roles.tank>0 or roles.healerEnabled and roles.healer>0)then return true end
 if bundle.loot and bundle.loot.nativeMethod=='group'and bundle.loot.groupDistribution=='NATIVE_NEED'then return false end
 for _,row in pairs(bundle.loot and bundle.loot.matrix or {})do if row.NM=='DKP'or row.HC=='DKP'then return true end end
 return false
end
function A.InstallRaidProfileSnapshot(s,bundle)
 s.policy=A.Copy(bundle);s.configVersion=4;s.financial=A.ProfileNeedsFinance(bundle)
 s.lm=A.NormalizeLMPolicy(A.Copy(bundle.loot));s.lm.routingVersion=4;s.lm.flow='DEFER';s.lm.manualAuction=s.lm.auctionStart=='MANUAL'
 s.lootPolicyABI=A.HasLootPolicy(s)and 1 or nil
 s.lm.opening=bundle.dkp and bundle.dkp.opening or 0;s.lm.step=bundle.dkp and bundle.dkp.step or 0;s.lm.maximum=bundle.dkp and bundle.dkp.maximum or 0
 s.rewardPolicy=A.Copy(bundle.raid.common);s.rewardPolicies={}
 for _,m in ipairs({'NM','HC'})do local p=A.Copy(bundle.raid.modes[m]);p.consumables={};p.bonuses={tank=0,healer=0};s.rewardPolicies[s.size..' '..m]=p end
 s.rewardPolicy.consumables=nil;s.rewardPolicy.bonuses={tank=0,healer=0}
 s.auctionQueue={mode=s.lm.auctionStart,running=s.lm.auctionStart=='AFTER_BOSS',paused=false,completed={},batches={}}
 s.nativeLootSetup={state=s.lm.nativeMethod=='KEEP'and 'UNCHANGED'or 'PENDING'}
end
local netCap=A.NetCap
function A.NetCap()
 local s=A.Active();if s and s.policy and s.policy.schema==4 and s.policy.dkp then return s.policy.dkp.netCap end
 local db=A.Prefs().policyProfiles;local p=db and db.useDefaultDKP and db.dkp[db.defaultDKP or ''];if p then return p.netCap end
 return netCap()
end
