local _,A=...

A.WotLKPotionChoices={
 [43185]={item=33447,name='Runic Healing Potion'},[43186]={item=33448,name='Runic Mana Potion'},
 [53750]={item=40077,name='Crazy Alchemist’s Potion'},[53753]={item=40081,name='Potion of Nightmares'},
 [53761]={item=40087,name='Powerful Rejuvenation Potion'},[53762]={item=40093,name='Indestructible Potion'},
 [53908]={item=40211,name='Potion of Speed'},[53909]={item=40212,name='Potion of Wild Magic'},
 [53910]={item=40213,name='Mighty Arcane Protection Potion'},[53911]={item=40214,name='Mighty Fire Protection Potion'},
 [53913]={item=40215,name='Mighty Frost Protection Potion'},[53914]={item=40216,name='Mighty Nature Protection Potion'},
 [53915]={item=40217,name='Mighty Shadow Protection Potion'},[61371]={item=44728,name='Endless Rejuvenation Potion'},
 [67489]={item=41166,name='Runic Healing Injector'},[67490]={item=42545,name='Runic Mana Injector'}}

function A.RaidBonusPolicy(policy)
 policy.bonuses=policy.bonuses or {mode='PRE',stages={CLASSIC={},TBC={},WOTLK={}},tank=0,healer=0,roles={}}
 local b=policy.bonuses;b.stages=b.stages or {};b.roles=b.roles or {}
 for _,g in ipairs({'CLASSIC','TBC','WOTLK'}) do b.stages[g]=b.stages[g] or {} end
 if b.items==nil then b.items={};for spell in pairs(A.WotLKPotionChoices) do b.items[spell]=true end end
 return b
end
local function session()
 local s=A.Active()
 if not s or not s.active or not (A.IsRewardController and A.IsRewardController() or not A.IsRewardController and A.IsHost()) or s.bonusFinalized or not A.LMContextValid(s) then return end
 s.bonusState=s.bonusState or {counts={},roles={},last={},unknownRoles={},seen={}}
 return s,s.bonusState
end
function A.ObserveRaidPotion(name,spell,pre,stamp,duration)
 local active=A.Active()
 if active and active.protocol==3 and A.ObserveConsumableSpell then
  if pre then return false end
  return A.ObserveConsumableSpell(name,spell,stamp)
 end
 spell=tonumber(spell);local p=A.WotLKPotionChoices[spell];if not p then return false end
 local s,state=session();if not s then return false end
 local member=A.GetRoster()[A.Name(name)];if not member then return false end
 local _,bank=A.OfficerBalance(member.name);if A.sim then bank=A.Bank(member.name) end
 if not bank then return false end
 local grade='WOTLK'
 state.potions=state.potions or {};state.potions[bank]=state.potions[bank] or {}
 local detail=state.potions[bank][spell] or {pre=0,all=0};state.potions[bank][spell]=detail
 local now=GetTime();local key=A.Name(name)..'/'..spell
 local last=state.last[key];local same=last and (stamp and last.stamp and stamp==last.stamp or math.abs(now-last.at)<(pre and math.max(2,last.window or 0,duration or 0) or 2))
 local counts=state.counts[bank] or {};state.counts[bank]=counts
 local c=counts[grade] or {pre=0,all=0};counts[grade]=c
 if same then
  if pre and not last.pre then c.pre=c.pre+1;detail.pre=detail.pre+1;last.pre=true end
  return false
 end
 c.all=c.all+1;detail.all=detail.all+1;if pre then c.pre=c.pre+1;detail.pre=detail.pre+1 end
 state.last[key]={at=now,pre=pre==true,stamp=stamp,window=duration or 0};A.Touch(s)
 return true
end
function A.DetectRaidRole(name,unit)
 local function valid(v) return v=='TANK' or v=='HEALER' or v=='DAMAGER' end
 if unit and type(UnitGroupRolesAssigned)=='function' then
  local ok,v=pcall(UnitGroupRolesAssigned,unit);if ok and valid(v) then return v,'unit' end
 end
 local E=ElvUI[1];local gl=E.GearLens;local ctx
 if gl then
  if A.Name(name)==A.Name(UnitName('player')) then ctx=gl.context
  elseif E.InspectData and E.InspectData.GetCharacter and gl.ObservedProfile then
   local ok,r=pcall(E.InspectData.GetCharacter,E.InspectData,name)
   if ok and r then local good,v=pcall(gl.ObservedProfile,gl,r);if good and v then ctx={activeProfile=v} end end
  end
  local p=ctx and ctx.activeProfile;if type(p)=='string' then p=gl.byID and gl.byID[p] end
  local role=type(p)=='table' and ({TANK='TANK',HEAL='HEALER',DPS='DAMAGER'})[p.role]
  if role then return role,'GearLens' end
 end
 if unit and Skada and Skada.GetUnitRole then
  local ok,v=pcall(function() return Skada.GetUnitRole(UnitGUID(unit)) end)
  if ok and valid(v) then return v,'Skada' end
 end
end
function A.CaptureRaidRoles()
 local s,state=session();if not s then return end
 if state.roleSample and math.abs(GetTime()-state.roleSample)<1 then return end
 state.roleSample=GetTime();local p=A.RaidBonusPolicy(s.rewardPolicy or {})
 for _,m in pairs(A.GetRoster()) do
  if not m.unit or not UnitIsConnected or UnitIsConnected(m.unit) then
  local role=A.DetectRaidRole(m.name,m.unit)
  local _,bank=A.OfficerBalance(m.name);if A.sim then bank=A.Bank(m.name) end
  state.seen=state.seen or {};if bank then state.seen[bank]=true end
  if bank and (role=='TANK' or role=='HEALER') then
   state.roles[bank]=state.roles[bank] or {};state.roles[bank][role]=true;state.unknownRoles[A.Name(m.name)]=nil
  elseif not role or role=='NONE' then state.unknownRoles[A.Name(m.name)]=true else state.unknownRoles[A.Name(m.name)]=nil end
  end
 end
 A.Touch(s)
end
function A.RaidBonusValue(stages,count)
 local reward,threshold=0,0
 for _,r in ipairs(stages or {}) do
  if A.Number(r.count,1) and A.Number(r.dkp,1) and count>=r.count and (r.dkp>reward or r.dkp==reward and r.count>threshold) then reward=r.dkp;threshold=r.count end
 end
 return reward,threshold
end
local finalize=A.FinalizeRaidRewards
function A.FinalizeRaidRewards(s)
 if not s.bonusFinalized then
  local state=s.bonusState or {counts={},roles={}};local p=A.RaidBonusPolicy(s.rewardPolicy or {})
  if s.rewardPolicy and s.rewardPolicy.enabled then
   for bank,spells in pairs(state.potions or {}) do
    local count=0
    for spell,c in pairs(spells) do if p.items[spell] and A.WotLKPotionChoices[spell] then count=count+(p.mode=='ALL' and c.all or c.pre) end end
    local amount=A.RaidBonusValue(p.stages.WOTLK,count)
    if amount>0 then A.QueueRaidReward(s,'POTION/'..bank,amount,'Potion · WOTLK · '..count..' db · '..p.mode,{{bank=bank,character=bank}},false) end
   end
   local resolved=A.Copy(state.roles)
   for bank,roles in pairs(resolved) do
    local amount=math.max(roles.TANK and p.tank or 0,roles.HEALER and p.healer or 0)
    if amount>0 then A.QueueRaidReward(s,'ROLE/'..bank,amount,'Raid szerepbónusz',{{bank=bank,character=bank}},false) end
   end
  end
  s.bonusFinalized=true
  if not A.sim then
   local book=A.ActiveBook();book.raidBonusHistory=book.raidBonusHistory or {};book.raidBonusOrder=book.raidBonusOrder or {}
   if not book.raidBonusHistory[s.id] then book.raidBonusOrder[#book.raidBonusOrder+1]=s.id end
   book.raidBonusHistory[s.id]={raid=s.name,state=A.Copy(state)}
   while #book.raidBonusOrder>20 do book.raidBonusHistory[table.remove(book.raidBonusOrder,1)]=nil end
  end
 end
 return finalize(s)
end
function A.RaidBonusStatus()
 local s=A.Active();local st=s and s.bonusState;local lines={}
 for bank,grades in pairs(st and st.counts or {}) do
  for grade,c in pairs(grades) do lines[#lines+1]=bank..' · '..grade..' · pre-poti '..c.pre..' / összes '..c.all end
 end
 for bank,roles in pairs(st and st.roles or {}) do lines[#lines+1]=bank.." · szerep: "..(roles.TANK and "tank " or "")..(roles.HEALER and "heal" or "") end
 local policy=s and s.rewardPolicy and s.rewardPolicy.bonuses
 table.sort(lines)
 return #lines>0 and table.concat(lines,'\n') or (Skada and 'Még nincs megfigyelt potionhasználat.' or 'Skada nem elérhető; pre-poti megfigyelés nincs. A felismert potionfogyasztás külön számlálható.')
end
local listener={}
function listener:Buffs(_,args)
 if type(args)~='table' or args.owner or not args.auras then return end
 A.CaptureRaidRoles()
 for _,aura in pairs(args.auras) do A.ObserveRaidPotion(args.dstName,aura.id,true,args.timestamp,aura.duration) end
end
function listener:Pull() A.CaptureRaidRoles() end
local installed
function A.InstallRaidSkada()
 if Skada and installed~=Skada and Skada.RegisterCallback and Skada.RegisterForCL then
  installed=Skada
  Skada.RegisterCallback(listener,'Skada_UnitBuffs','Buffs')
  Skada:RegisterForCL(function(t) A.ObserveRaidPotion(t.srcName,t.spellid,false,t.timestamp) end,{src_is_interesting_nopets=true},'SPELL_CAST_SUCCESS')
  if Skada.RegisterMessage then Skada.RegisterMessage(listener,'COMBAT_PLAYER_ENTER','Pull') end
 end
end
local f=CreateFrame('Frame');f:RegisterEvent('ADDON_LOADED');f:RegisterEvent('PLAYER_ENTERING_WORLD');f:RegisterEvent('PLAYER_REGEN_DISABLED');f:RegisterEvent('COMBAT_LOG_EVENT_UNFILTERED')
f:SetScript('OnEvent',function(_,event,...)
 if event=='COMBAT_LOG_EVENT_UNFILTERED' then local stamp,kind,_,name=...;if kind=='SPELL_CAST_SUCCESS' then A.ObserveRaidPotion(name,select(9,...),false,stamp) end
 elseif event=='PLAYER_REGEN_DISABLED' then A.CaptureRaidRoles() else A.InstallRaidSkada() end
end)
A.InstallRaidSkada()
