local _,A=...
function A.CurrentRaidLockout(s)
 if A.sim then return 'SIM:'..s.id end
 if not GetNumSavedInstances or not GetSavedInstanceInfo then return end
 local zone,kind=GetInstanceInfo();if kind~='raid' then return end
 for i=1,GetNumSavedInstances() do
  local name,id,reset,diff,locked=GetSavedInstanceInfo(i)
  local size=diff==1 or diff==3 and 10 or 25
  if diff==1 or diff==3 then size=10 else size=25 end
  if name==zone and locked and tonumber(id) and tonumber(id)>0 and tostring(size)==s.size then return s.name..':'..s.size..':'..id end
 end
end
function A.RaidBossChoices()
 local s=A.Active();local out=A.EncounterChoices and s and A.EncounterChoices(s.name)or {};if not s or A.EncounterDefs and A.EncounterDefs[s.name]then return out end
 for _,row in ipairs(A.RaidCatalog(A.Prefs().catalog or 'Merfin',s.name,'ALL')or {})do if row.boss and row.boss~=''then out[row.boss]=row.boss end end
 for _,p in pairs(s.rewardPolicies or {})do for boss in pairs(p.bossValues or {})do out[boss]=boss end end
 if s.successBoss then out[s.successBoss]=s.successBoss end;return out
end
function A.RecordManualBoss(boss,mode,reason)
 local s=A.Active();if not s or s.protocol~=3 or not A.IsRL() or s.monitoringClosed then return nil,'NO_AUTHORITY' end
 local why,err=A.RequiredReason(reason);if not why then return nil,err end
 if not A.RaidBossChoices()[boss] or mode~='NM' and mode~='HC' then return nil,'INVALID_BOSS' end
 local original=A.LMInstance
 local previous=s.rewardState.bosses[boss..'/'..s.size]
 A.LMInstance=function()local raid,_,kind=original();return raid,s.size..' '..mode,kind end
 local ok,result=pcall(A.OnLMBossDefeated,boss,'RL_CONFIRM')
 A.LMInstance=original;if not ok then error(result)end
 result=result or not previous and s.rewardState.bosses[boss..'/'..s.size]~=nil
 if result then s.bossManualConfirmations=s.bossManualConfirmations or {};s.bossManualConfirmations[#s.bossManualConfirmations+1]={boss=boss,mode=mode,reason=why,actor=A.Viewer(),at=time()}end
 return result,result and nil or 'DUPLICATE_OR_DISABLED_REWARD'
end
local queue,kill=A.QueueRaidReward,A.OnLMBossDefeated
function A.QueueRaidReward(s,key,amount,reason,recipients,deferred)
 if s.protocol==3 and key:sub(1,5)=='BOSS/' and (#recipients>tonumber(s.size) or s.rewardPolicy.reviewBoss) then
  s.rewardReviews=s.rewardReviews or {}
  if s.rewardReviews[key] or s.rewardState.batches[key] then return false end
  s.rewardReviews[key]={key=key,amount=amount,reason=reason,rows=A.Copy(recipients),deferred=deferred,created=time(),state='PENDING'}
  A.Touch(s);return true
 end
 return queue(s,key,amount,reason,recipients,deferred)
end
function A.ReviewBossReward(key,characters,reason)
 local s=A.Active();local review=s and s.rewardReviews and s.rewardReviews[key]
 if not review or review.state~='PENDING' or not A.IsRL() then return nil,'NO_AUTHORITY' end
 local why,err=A.RequiredReason(reason);if not why then return nil,err end
 local rows,seen={},{}
 for _,name in ipairs(characters or {}) do
  local original
  for _,r in ipairs(review.rows) do if A.Name(r.character)==A.Name(name) or r.bank==A.Name(name) then original=r;break end end
  if not original then return nil,'INVALID_RECIPIENT' end
  if not seen[original.bank] then seen[original.bank]=true;rows[#rows+1]=A.Copy(original) end
 end
 if #rows==0 or #rows>tonumber(s.size) then return nil,'INVALID_ROSTER_SIZE' end
 local ok=queue(s,key,review.amount,review.reason,rows,review.deferred and not s.monitoringClosed)
 if ok then review.state='APPROVED';review.actor=A.Viewer();review.reason=why;review.selected=rows end
 return ok
end
function A.OnLMBossDefeated(boss,source)
 local s=A.Active();if not s or s.protocol~=3 then return kill(boss,source) end
 if not A.IsRL() or s.monitoringClosed then return false end
 boss=A.CanonicalBoss and A.CanonicalBoss(s.name,boss)or boss
 local lock=A.CurrentRaidLockout(s);s.lockout=lock or s.lockout;s.dedupCoverage=lock and 'LOCKOUT' or 'SESSION_ONLY'
 local id=lock and lock..':'..tostring(boss)
 local book=A.ActiveBook();book.encounters=book.encounters or {}
 if id and book.encounters[id] and book.encounters[id].session~=s.id then s.lastEncounterError='DUPLICATE_LOCKOUT_KILL';return false end
 local result=kill(boss,source)
 if id and s.rewardState.bosses[boss..'/'..s.size] then book.encounters[id]={session=s.id,boss=boss,at=time(),source=source} end
 return result
end
local finalize=A.FinalizeRaidRewards
function A.FinalizeRaidRewards(s)
 if s.protocol==3 then
  for _,r in pairs(s.rewardReviews or {}) do if r.state=='PENDING' then s.closingRewards=true;return false end end
 end
 return finalize(s)
end
function A.CloseCompletedRaidView()
 local s=A.Active();if not s or s.protocol~=3 or not s.rewardsClosed or not (A.IsRL() or s.financeReleased and A.Name(s.roles.rl)==A.Name(A.Viewer())) then return nil,'BUSY' end
 if s.round then return nil,'BUSY' end
 for _,d in ipairs(s.drops) do if d.pending or d.custodyPending then return nil,'BUSY' end end
 s.active=false;A.Touch(s);A.book.live=s
 if A.IsHost() then A.Publish(nil,nil,true) end
 return true
end
function A.AutoRaidLifecycleTick()
 -- One owner chooses the matching profile, then starts or offers it.
 -- Independent entry latches used to consume mismatches before selection.
 if A.OfferInstanceRaid then return A.OfferInstanceRaid()end
end
