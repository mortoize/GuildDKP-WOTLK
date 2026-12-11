local _,A=...
local oldFinal,oldEnd,oldKill=A.FinalizeRaidRewards,A.EndRaid,A.OnLMBossDefeated
local function modern() local s=A.Active();return s and s.protocol==3 and s end
local function phaseMessage(s)
 if not A.sim then A.Transmit('RAID_PHASE',{session=s.id,epoch=s.roles.epoch,phase=s.phase,success=s.success and {boss=s.success.boss,difficulty=s.success.difficulty,at=s.success.at,source=s.success.source},rewardsClosed=s.rewardsClosed},'RAID') end
end
function A.MarkRaidSuccess(source,boss,difficulty,reason)
 local s=modern();if not s or not A.IsRL() or s.monitoringClosed then return nil,'NO_AUTHORITY' end
 if s.success then return s.success end
 if source=='MANUAL' then local why,err=A.RequiredReason(reason);if not why then return nil,err end;reason=why end
 if not difficulty or difficulty:match('^(%d+)')~=s.size or not s.rewardPolicies[difficulty] then return nil,'INVALID_DIFFICULTY' end
 if source~='MANUAL' and boss~=s.successBoss then return nil,'WRONG_TARGET' end
 s.success={boss=boss or s.successBoss,difficulty=difficulty,source=source,reason=reason,actor=A.Viewer(),at=time(),roster=A.RewardParticipants({onlineOnly=true})}
 s.phase='SUCCESS';s.monitoringClosed=true;s.endedAt=time();A.Touch(s)
 A.FinalizeRaidRewards(s);phaseMessage(s);return s.success
end
function A.OnLMBossDefeated(boss,source)
 local s=modern()
 if s and (s.monitoringClosed or not A.IsRL()) then return false end
 local result=oldKill(boss,source)
 if s and s.autoSuccess and boss==s.successBoss and s.rewardState.bosses[boss..'/'..s.size] then
  local _,difficulty=A.LMInstance();A.MarkRaidSuccess(source,boss,difficulty)
 end
 return result
end
function A.FinalizeRaidRewards(s)
 if s.protocol~=3 then return oldFinal(s) end
 if not A.IsRL() then return false end
 local st=s.rewardState;local common=s.rewardPolicy
 if s.success and common and (s.policy and s.policy.schema==4 and common.completionEnabled or not s.policy and common.enabled)then
  local mode=s.rewardPolicies[s.success.difficulty] or {}
  local amount=mode.finish
  if amount==nil then amount=common.finish or 0 end
  s.completionGate=A.CompletionGate and A.CompletionGate(s)or {met=true,minimum=0}
  if amount>0 and (s.policy or mode.enabled~=false)and s.completionGate.met then A.QueueRaidReward(s,'RAID_END',amount,A.Text('Sikeres raidbefejezés','Successful raid completion',true)..' · '..s.success.difficulty,s.success.roster,false) end
 end
 A.FinalizeModernBonuses(s)
 for _,key in ipairs(st.deferred) do if st.batches[key] then st.batches[key].deferred=false end end
 st.deferred={}
 for _,b in pairs(st.batches) do if not b.done then s.closingRewards=true;return false end end
 s.closingRewards=nil;s.rewardsClosed=true;s.monitoringClosed=true;s.phase=s.success and 'SUCCESS' or 'ABORTED';s.rewardEndedAt=time()
 if A.InvalidateFinanceBlockers then A.InvalidateFinanceBlockers() end
 A.ActiveBook().raids=A.ActiveBook().raids or {};A.ActiveBook().raids[s.id]=s;phaseMessage(s);return true
end
function A.AbortRaid(reason)
 local s=modern();if not s or not A.IsRL() or s.success then return nil,'NO_AUTHORITY' end
 s.abortReason=A.Trim(reason or '');s.monitoringClosed=true;s.endedAt=time();s.phase='ABORTED'
 A.FinalizeRaidRewards(s);phaseMessage(s);return true
end
function A.EndRaid()
 local s=modern();if not s then return oldEnd() end
 if not A.IsRL() then return nil,'NO_AUTHORITY' end
 if s.success then return A.FinalizeRaidRewards(s) end
 return A.AbortRaid(A.Text('RL által lezárva','Ended by RL'))
end
function A.SetObservedRaidRole(character,role,reason)
 local s=modern();if not s or not A.IsRL() or s.monitoringClosed or role~='TANK' and role~='HEALER' then return nil,'NO_AUTHORITY' end
 local why,err=A.RequiredReason(reason);if not why then return nil,err end
 local r=A.ResolveBank(character);if not r then return nil,'UNKNOWN_BANK' end
 s.bonusState=s.bonusState or {counts={},roles={},last={},unknownRoles={},seen={}}
 s.bonusState.roles[r.bank]=s.bonusState.roles[r.bank] or {};s.bonusState.roles[r.bank][role]=true
 s.roleCorrections=s.roleCorrections or {};s.roleCorrections[#s.roleCorrections+1]={bank=r.bank,character=character,role=role,reason=why,actor=A.Viewer(),at=time()};return true
end
local previous=A.HandleRoleProtocol
function A.HandleRoleProtocol(kind,d,channel,sender)
 if kind=='RAID_PHASE' then
  local s=modern()
  if channel=='RAID' and s and type(d)=='table' and d.session==s.id and d.epoch==s.roles.epoch and A.TrustedRolePeer(sender,'rl') then
   s.phase=d.phase;s.success=d.success;s.monitoringClosed=true;s.rewardsClosed=d.rewardsClosed
   if A.Refresh then A.Refresh() end
  end
  return true
 end
 return previous(kind,d,channel,sender)
end
local sampled=0
function A.RaidLifecycleTick()
 local s=modern();if not s or not A.IsRL() or GetTime()-sampled<1 then return end;sampled=GetTime()
 if not s.monitoringClosed then
  A.CaptureRaidRoles();s.participation=s.participation or {}
  local roster=A.GetRoster()
  s.members=s.members or A.Copy(roster);for key,m in pairs(roster)do s.members[key]=A.Copy(m)end
  for key,m in pairs(roster) do
   local r=s.participation[key] or {name=m.name,joined=time(),online=0};s.participation[key]=r
   local resolved=A.ResolveBank(m.name)
   if resolved then if r.bank and r.bank~=resolved.bank then r.bankChanged=true else r.bank=resolved.bank end end
   if not UnitIsConnected or UnitIsConnected(m.unit) then r.online=r.online+1;r.lastSeen=time() end
  end
 end
 if s.closingRewards then A.FinalizeRaidRewards(s) end
end
