local function __m(value)local L=_G["ElvUI_GuildDKP_DocumentationLocale"];return L and L:Source(value)or value end
local _,A=...
local function blank() return {enabled=false,timing='BOSS',boss=0,finish=0,bossValues={},onlineOnly=true} end
function A.RewardRaidTemplates(raid)
 local p=A.Prefs();p.rewardTemplates=p.rewardTemplates or {};p.rewardTemplates[raid]=p.rewardTemplates[raid] or {}
 local t=p.rewardTemplates[raid]
 for _,diff in ipairs(A.Difficulties) do t[diff]=t[diff] or blank() end
 return t
end
function A.RewardTemplate(raid,diff) return A.RewardRaidTemplates(raid)[diff] or blank() end
function A.RewardRaidTemplate(raid,size)
 local p=A.Prefs();p.rewardRaidTemplates=p.rewardRaidTemplates or {};p.rewardRaidTemplates[raid]=p.rewardRaidTemplates[raid] or {}
 local t=p.rewardRaidTemplates[raid];size=tostring(size)
 if not t[size] then
  local nm=A.RewardTemplate(raid,size..' NM');local hc=A.RewardTemplate(raid,size..' HC')
  t[size]={enabled=nm.enabled or hc.enabled,timing=nm.timing==hc.timing and nm.timing or 'END',finish=nm.finish==hc.finish and nm.finish or 0,onlineOnly=nm.onlineOnly~=false or hc.onlineOnly~=false}
  if nm.finish~=hc.finish then t[size].finishMigration={NM=nm.finish or 0,HC=hc.finish or 0} end
 end
 if not t[size].splitPosting then
  for _,suffix in ipairs({' NM',' HC'}) do A.RewardTemplate(raid,size..suffix).timing=t[size].timing or 'BOSS' end
  t[size].splitPosting=true
 end
 return t[size]
end
function A.OfficerCredit(bank,amount,pending)
 local row=A.OfficerRow(bank);if not row then return nil,'Nem olvasható DKP-bank: '..bank end
 local n=pending.note
 if n and row.raw==n.after then return A.OfficerFields(row.raw) end
 if n then
  if row.raw~=n.before then return nil,'Officer note ütközés · kézi ellenőrzés kell: '..bank end
  if time()-n.sent<8 then return nil,'Visszaigazolásra vár: '..bank end
 end
 if not A.OfficerEditable() then return nil,'Nincs officer note írási jog.' end
 local head,net,middle,gross,tail=row.raw:match('^(%s*[Nn]%s*:%s*)(%-?%d+)(%s+[Bb]%s*:%s*)(%-?%d+)(%s*[Gg]?%s*)$')
 if not net or not A.Number(amount,1) then return nil,'Érvénytelen DKP-formátum vagy jutalom: '..bank end
 local after=head..(tonumber(net)+amount)..middle..(tonumber(gross)+amount)..tail
 local name,_,_,_,_,_,_,current=GetGuildRosterInfo(row.index)
 if A.Name(name)~=A.Name(row.name) or current~=row.raw or #after>31 then return nil,'A guildlista megváltozott vagy a note túl hosszú.' end
 if A.InvalidateFinanceBlockers then A.InvalidateFinanceBlockers() end
 pending.note={before=row.raw,after=after,sent=time()}
 local ok=A.SubmitOfficerNote(row.index,bank,row.raw,after)
 if not ok then pending.note=nil;return nil,'A kliens elutasította a jóváírást.' end
 if GuildRoster then GuildRoster() end
 row=A.OfficerRow(bank);if row and row.raw==after then return A.OfficerFields(row.raw) end
 return nil,'Jóváírás visszaigazolására vár: '..bank
end
function A.RewardParticipants(policy)
 local rows={};local seen={};A.lastRewardExcluded={}
 for _,r in pairs(A.GetRoster()) do
  local online=not r.unit or not UnitIsConnected or UnitIsConnected(r.unit)
  if not policy.onlineOnly or online then
   local _,bank=A.OfficerBalance(r.name)
   if A.sim then bank=A.Bank(r.name) end
   if bank and not seen[bank] then seen[bank]=true;rows[#rows+1]={bank=bank,character=r.name}
   elseif not bank then A.lastRewardExcluded[#A.lastRewardExcluded+1]=r.name end
  end
 end
 table.sort(rows,function(a,b) return a.bank<b.bank end)
 return rows
end
local function rewardState(s)
 s.rewardState=s.rewardState or {bosses={},deferred={},batches={}}
 s.rewardState.bosses=s.rewardState.bosses or {};s.rewardState.deferred=s.rewardState.deferred or {};s.rewardState.batches=s.rewardState.batches or {}
 return s.rewardState
end
function A.QueueRaidReward(s,key,amount,reason,recipients,deferred)
 if not (A.IsRewardController and A.IsRewardController() or not A.IsRewardController and A.IsHost()) or not A.Number(amount,1) then return false end
 local st=rewardState(s)
 if st.batches[key] then return false end
 local batch={key=key,amount=amount,reason=reason,rows=A.Copy(recipients),deferred=deferred==true,at=time(),cap=A.NetCap and A.NetCap() or A.Prefs().netCap or 0}
 st.batches[key]=batch
 if deferred then st.deferred[#st.deferred+1]=key end
 A.Touch(s);return true
end
function A.RewardBankBusy(bank)
 local s=A.Active();local st=s and s.rewardState
 for _,b in pairs(st and st.batches or {}) do
  if not b.done and not b.deferred then for _,r in ipairs(b.rows) do if r.bank==bank and r.note and not r.done then return true end end end
 end
 return false
end
function A.OnLMBossDefeated(boss,source)
 local s=A.Active();if not s or not s.active or not (A.IsRewardController and A.IsRewardController() or not A.IsRewardController and A.IsHost()) or not A.LMContextValid(s) or type(boss)~='string' or #boss>150 then return false end
 local raid,diff=A.LMInstance();diff=A.sim and s.difficulty or diff
 if not diff then return false end
 local st=rewardState(s);local key=boss..'/'..(diff:match('^%d+') or '')
 if st.bosses[key] then return false end
 st.bosses[key]={name=boss,difficulty=diff,at=time(),source=source};A.Touch(s)
 local p=s.rewardPolicies and s.rewardPolicies[diff] or s.rewardPolicy
 if not p or not p.enabled or s.mixedDifficulty and not s.rewardPolicy.enabled then return false end
 local amount=p.bossValues and p.bossValues[boss] or p.boss or 0
 local common=s.mixedDifficulty and s.rewardPolicy or p
 local roster=s.combatRewardRoster or A.RewardParticipants(common);s.combatRewardRoster=nil
 st.excluded=A.Copy(A.lastRewardExcluded or {})
 return A.QueueRaidReward(s,'BOSS/'..key,amount,boss..' · '..diff,roster,(s.configVersion and s.configVersion>=2 and p.timing or common.timing)=='END')
end
function A.FinalizeRaidRewards(s)
 local st=rewardState(s);local p=s.rewardPolicy
 if p and p.enabled and (p.finish or 0)>0 then A.QueueRaidReward(s,'RAID_END',p.finish,'Raid vége · '..s.name,A.RewardParticipants(p),false) end
 for _,key in ipairs(st.deferred) do if st.batches[key] then st.batches[key].deferred=false end end
 st.deferred={}
 for _,b in pairs(st.batches) do if not b.done then s.closingRewards=true;A.Message('Raid végi DKP könyvelése folyamatban; a raid utána automatikusan lezárul.');return false end end
 return true
end
local nextReward=0
function A.RewardTick()
 if GetTime()<nextReward then return end;nextReward=GetTime()+0.3
 local s=A.Active();if not s or not s.active or not (A.IsRewardController and A.IsRewardController() or not A.IsRewardController and A.IsHost()) then return end
 if s.protocol~=3 then for _,d in ipairs(s.drops) do if d.pending then return end end end
 local st=rewardState(s);local keys={};for k in pairs(st.batches) do keys[#keys+1]=k end;table.sort(keys)
 for _,key in ipairs(keys) do local b=st.batches[key]
  if not b.done and not b.deferred then
   for _,r in ipairs(b.rows) do if not r.done then
    r.cap=b.cap
    local id=s.id..':REWARD:'..key..':'..r.bank
    local book=A.ActiveBook()
    if book.seen[id] then r.done=true;return end
    local balance,err
    if A.sim then balance=(book.balance[r.bank] or 0)+b.amount else balance,err=A.OfficerCredit(r.bank,b.amount,r) end
    if balance==nil then r.error=err;return end
    local entry=A.Adjust(book,id,r.bank,r.netDelta or b.amount,b.reason,A.Viewer(),time(),{kind='REWARD',raid=s.id,reward=key,grossDelta=b.amount,
     beforeN=r.beforeN,beforeB=r.beforeB,afterN=balance,afterB=r.afterB},A.sim and nil or balance)
    if entry then r.done=true;r.error=nil;A.Touch(s);if A.BroadcastPersonal then A.BroadcastPersonal(r.bank) end end
    return
   end end
   b.done=true;if A.sim or not A.QueueFinanceAnnouncement then A.AnnounceLM(b.reason..' · +'..b.amount..' DKP · '..#b.rows..' bank')end;A.Touch(s);return
  end
 end
 if s.closingRewards then s.closingRewards=nil;A.EndRaid() end
end
function A.RewardStatus()
 local s=A.Active();local lines={}
 for key,b in pairs(s and s.rewardState and s.rewardState.batches or {}) do
  local done=0;local err
  for _,r in ipairs(b.rows) do if r.done then done=done+1 end;err=err or r.error end
  lines[#lines+1]=key..' · '..b.amount..' DKP · '..done..'/'..#b.rows..(b.deferred and ' · raid végén' or '')..(err and ' · '..err or '')
 end
 if s and s.rewardState and s.rewardState.excluded and #s.rewardState.excluded>0 then lines[#lines+1]='DKP-bank nélkül kimaradt: '..table.concat(s.rewardState.excluded,', ') end
 table.sort(lines);return #lines>0 and table.concat(lines,'\n') or 'Nincs függő DKP-jóváírás.'
end
-- Same original 3.3.5 combat-log signature and victory yells as GuildDKP 1.7.78.
local aliases={['Prince Valanar']='Blood Prince Council'}
local known={['Lord Marrowgar']=true,['Lady Deathwhisper']=true,['Deathbringer Saurfang']=true,Festergut=true,Rotface=true,['Professor Putricide']=true,['Blood-Queen Lana\'thel']=true,Sindragosa=true,['The Lich King']=true,Halion=true}
local watcher=CreateFrame('Frame')
for _,e in ipairs({'ADDON_LOADED','PLAYER_ENTERING_WORLD','PLAYER_REGEN_DISABLED','COMBAT_LOG_EVENT_UNFILTERED','CHAT_MSG_MONSTER_YELL','RAID_ROSTER_UPDATE'}) do watcher:RegisterEvent(e) end
local installedDBM
function A.InstallLMDBM()
 if DBM and DBM.RegisterCallback and installedDBM~=DBM then
  installedDBM=DBM
  DBM:RegisterCallback('DBM_Kill',function(_,mod)
   local name=mod and mod.localization and mod.localization.general and mod.localization.general.name
   if name then A.OnLMBossDefeated(aliases[name] or name,'DBM_Kill') end
  end)
 end
end
watcher:SetScript('OnEvent',function(_,event,...)
 if A.sim then return end
 if event=='ADDON_LOADED' or event=='PLAYER_ENTERING_WORLD' then A.InstallLMDBM()
 elseif event=='PLAYER_REGEN_DISABLED' then
  local s=A.Active();if s and s.rewardPolicy and (A.IsRewardController and A.IsRewardController() or not A.IsRewardController and A.IsHost()) then s.combatRewardRoster=A.RewardParticipants(s.rewardPolicy) end
 elseif event=='RAID_ROSTER_UPDATE' then
  local s=A.Active()
  if s and s.combatRewardRoster and (A.IsRewardController and A.IsRewardController() or not A.IsRewardController and A.IsHost()) then
   local seen={};for _,r in ipairs(s.combatRewardRoster) do seen[r.bank]=true end
   for _,r in ipairs(A.RewardParticipants(s.rewardPolicy)) do if not seen[r.bank] then s.combatRewardRoster[#s.combatRewardRoster+1]=r;seen[r.bank]=true end end
  end
 elseif event=='COMBAT_LOG_EVENT_UNFILTERED' then
  local _,kind,_,_,_,_,name=...
  if kind=='UNIT_DIED'then
   local s=A.Active();local boss=A.BossFromDeath and s and A.BossFromDeath(s.name,name)or not A.BossFromDeath and (known[name]or aliases[name])and (aliases[name]or name)
   if boss then A.OnLMBossDefeated(boss,'UNIT_DIED')end
  end
 elseif event=='CHAT_MSG_MONSTER_YELL' then
  local text=tostring((...)):lower()
  if text:find('the alliance falter',1,true) or text:find("don't say i didn't warn ya",1,true) then A.OnLMBossDefeated(__m('Gunship Battle'),'YELL')
  elseif text:find('i am renewed',1,true) then A.OnLMBossDefeated(__m('Valithria Dreamwalker'),'YELL') end
 end
end)
A.InstallLMDBM()

function A.PendingRewardRows()
 local s=A.Active();local rows={}
 for key,b in pairs(s and s.rewardState and s.rewardState.batches or {}) do
  if not b.done then for _,r in ipairs(b.rows) do if not r.done and r.note and r.error then rows[key..'|'..r.bank]={key=key,batch=b,row=r} end end end
 end
 return rows
end
function A.ResolveRewardConflict(selected,alreadyApplied,reason)
 local modern=A.Active() and A.Active().protocol==3
 if modern and not A.IsRL() or not modern and not A.IsHost() then return false end
 if modern then local why,err=A.RequiredReason(reason);if not why then return nil,err end;reason=why end
 local item=A.PendingRewardRows()[selected];if not item then return false end
 local r,b=item.row,item.batch
 if time()-r.note.sent<10 then return A.Message('Előbb várd meg a guildlista visszaigazolását.') end
 local officer=A.OfficerRow(r.bank);local balance=officer and A.OfficerFields(officer.raw)
 if balance==nil then return A.Message('Érvényes DKP-note kell a kézi rendezéshez.') end
 if alreadyApplied then
  local s=A.Active();local id=s.id..':REWARD:'..item.key..':'..r.bank
  local entry=A.Adjust(A.ActiveBook(),id,r.bank,r.netDelta or b.amount,b.reason,A.Viewer(),time(),{raid=s.id,reward=item.key,grossDelta=b.amount,manualCreditConfirmed=true,
   beforeN=r.beforeN,beforeB=r.beforeB,afterN=r.afterN,afterB=r.afterB,recoveryReason=reason},balance)
  if not entry then return false end
  r.done=true;r.error=nil;r.manualCreditConfirmed=true
 else
  r.note=nil;r.error=nil;r.manualRetryConfirmed=true
 end
 if modern then r.recovery={actor=A.Viewer(),at=time(),reason=reason,alreadyApplied=alreadyApplied} end
 A.Touch(A.Active());return true
end
