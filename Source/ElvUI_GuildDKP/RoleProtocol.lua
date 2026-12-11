local _,A=...
local legacyAuthority,legacyWrite,legacyHost=A.Authority,A.CanWrite,A.CanHost
local oldCommit,oldBalance=A.Commit,A.BankBalance
local function me() return A.Name(A.Viewer()) end
local function current() local s=A.Active();return s and s.protocol==3 and s.roles and s end
function A.NativeLootMaster() return legacyAuthority() end
function A.VerifiedController(name)
 local key=A.Name(name);local r=A.GetRoster()[key]
 if not r then return false end
 if (r.rank or 0)>0 or key==A.Name(legacyAuthority()) then return true end
 for i=1,GetNumGuildMembers(true) do
  local n,_,rank=GetGuildRosterInfo(i);if A.Name(n)==key and rank==0 then return true end
 end
end
function A.Authority()
 local s=current();if s then return s.roles.rl end
 return legacyAuthority()
end
function A.CanWrite()
 if A.sim then return true end
 local s=current()
 if not s then return legacyWrite() end
 return s.rolesAccepted==true and not s.financeReleased and me()==A.Name(s.roles.rl) and A.GetRoster()[me()]~=nil and A.OfficerEditable()
end
function A.CanHost()
 if A.sim then return true end
 local s=current()
 if not s then return legacyHost() end
 return s.rolesAccepted==true and not s.financeReleased and not s.recoveryRequired and me()==A.Name(s.roles.lm) and A.GetRoster()[me()]~=nil
end
function A.IsRL()
 local s=current();return s and (A.CanWrite()or s.financial==false and s.rolesAccepted and me()==A.Name(s.roles.rl)and A.GetRoster()[me()]~=nil)or not s and A.IsHost()
end
function A.IsRewardController() return A.IsRL() end
function A.TrustedRolePeer(sender,role)
 local s=current();local key=A.Name(sender)
 return s and s.rolesAccepted and key==A.Name(s.roles[role]) and A.GetRoster()[key]~=nil
end
local function send(kind,data,target)
 if A.sim then return end
 if not target and GetNumRaidMembers()==0 and GetNumPartyMembers()==0 then return end
 A.Transmit(kind,data,target and 'WHISPER' or 'RAID',target)
end
function A.AssignRaidRoles(rl,lm)
 if not A.VerifiedController(A.Viewer()) then return nil,'NO_AUTHORITY' end
 local r,l=A.CharacterName(rl),A.CharacterName(lm)
 local roster=A.GetRoster();if not r or not l or not roster[r] or not roster[l] then return nil,'INVALID_ROLES' end
 local grant={rl=roster[r].name,lm=roster[l].name,by=A.Viewer(),at=time(),epoch=A.Name(A.Viewer())..':'..time()..':'..GetTime()}
 A.book.roleGrant=grant;send('ROLE_GRANT',grant);return grant
end
function A.RaidSessionDescriptor(s)
 local out={}
 for _,key in ipairs({'id','host','name','difficulty','protocol','configVersion','roles','size','mixedDifficulty','templateID','templateName',
  'lm','rewardPolicy','rewardPolicies','phase','successBoss','autoSuccess','startedAt','active','rewardsClosed','monitoringClosed','financeReleased','members','policy','financial','auctionQueue','nativeLootSetup','lootPolicyABI'}) do out[key]=A.Copy(s[key]) end
 out.roster=A.Copy(A.GetRoster());out.drops={};out.revision=s.revision;out.serial=s.serial or 0;out.lootPresent=#s.drops>0
 out.activeAuction=s.round and {id=s.round.id,phase=s.round.phase} or nil
 return out
end
function A.BeginRaidTemplate(id,roles,overrides,resolved)
 local bundle,why=resolved,nil
 if not bundle then bundle,why=A.ResolveRaidProfiles(id,overrides)end
 if not bundle then return nil,why end
 bundle,why=A.ValidateRaidBundle(bundle);if not bundle then return nil,why end
 local t=bundle.raid
 local active=A.Active();if active and active.active and not active.rewardsClosed then return nil,'RAID_ACTIVE' end
 if active and active.round and active.round.phase~='AWARD' then return nil,'BUSY' end
 if GetNumRaidMembers()==0 or A.ProfileNeedsFinance(bundle)and not A.OfficerEditable() then return nil,'NO_WRITE' end
 roles=roles or A.Prefs().roles or {}
 local rl=A.CharacterName(roles.rl or A.Viewer());local lm=A.CharacterName(roles.lm or A.NativeLootMaster() or A.Viewer())
 local roster=A.GetRoster();if not rl or not lm or not roster[rl] or not roster[lm] or rl~=me() then return nil,'INVALID_ROLES' end
 if active and active.roles then
  if A.Name(active.roles.rl)~=rl and not active.financeReleased then return nil,'FINANCE_RELEASE_REQUIRED' end
  if A.Name(active.roles.lm)~=lm then for _,old in pairs(A.book.raids or {})do for _,d in ipairs(old.drops)do if(d.quality==4 or old.policy and old.policy.schema==4)and d.status~='AWARDED'and d.status~='CLOSED'then return nil,'BUSY'end end end end
 end
 local grant=A.book.roleGrant
 if not A.VerifiedController(A.Viewer()) and not (grant and A.Name(grant.rl)==rl and A.Name(grant.lm)==lm and A.GetRoster()[A.Name(grant.by)]) then return nil,'ROLE_GRANT_REQUIRED' end
 local raid,size,kind=A.LMInstance();if kind=='raid'and(raid~=t.raid or not size or size:match('^%d+')~=t.size)then return nil,'WRONG_INSTANCE' end
 local ready,peerError=A.ProfilePeerReady(lm,A.HasLootPolicy({lm=bundle.loot}));if not ready then return nil,peerError end
 A.book.raidSerial=(A.book.raidSerial or 0)+1
 local epoch=grant and grant.epoch or rl..':'..time()..':'..A.book.raidSerial
 local s=A.Session('RAID:'..rl..':'..time()..':'..A.book.raidSerial,roster[lm].name,t.raid,t.size,roster)
 s.protocol=3;s.configVersion=3;s.roles={rl=roster[rl].name,lm=roster[lm].name,epoch=epoch};s.rolesAccepted=true
 s.members=A.Copy(roster)
 s.size=t.size;s.mixedDifficulty=true;s.templateID=id;s.templateName=t.name
 A.InstallRaidProfileSnapshot(s,bundle)
 s.rewardState={bosses={},batches={},deferred={}};s.phase='RUNNING'
 s.successBoss=t.common.successBoss or A.DefaultTargetBoss and A.DefaultTargetBoss(t.raid)or ({ICC='The Lich King',RS='Halion',NAXX="Kel'Thuzad",EOE='Malygos',OS='Sartharion',TOC="Anub'arak",ONY='Onyxia'})[t.raid]
 s.autoSuccess=t.common.autoSuccess~=false;s.startedAt=time()
 if A.InvalidateFinanceBlockers then A.InvalidateFinanceBlockers() end
 A.book.raids=A.book.raids or {};if active then A.book.raids[active.id]=active end
 A.session=s;A.book.live=s;A.book.raids[s.id]=s
 if A.InitializeConsumptionInventory then A.InitializeConsumptionInventory() end
 A.book.roleBalances={};A.reply=nil;A.pending=nil;A.roundAuto=nil
 send(s.lootPolicyABI==1 and 'LOOT_POLICY_SESSION'or'RAID_SESSION',A.RaidSessionDescriptor(s))
 A.PublishFinanceSnapshot()
 if A.IsHost() then A.Publish(nil,nil,true) end
 if A.Refresh then A.Refresh() end
 return s
end
local dirtyBanks={}
local spendCache
function A.CurrentRaidSpend(bank,id)
 local book=A.ActiveBook()
 if not spendCache or spendCache.book~=book or spendCache.id~=id or spendCache.serial~=book.lootSerial then
  spendCache={book=book,id=id,serial=book.lootSerial,banks={}}
  for _,row in ipairs(book.loot)do if row.session==id or row.auctionSession==id then spendCache.banks[row.bank]=(spendCache.banks[row.bank]or 0)+row.cost end end
 end
 return spendCache.banks[A.Name(bank)]or 0
end
function A.PublishFinanceSnapshot(target,filter)
 if A.sim then return end
 local s=current();if not s or not A.IsRL() then return end
 A.book.financeSnapshotSerial=(A.book.financeSnapshotSerial or 0)+1
 local full=not filter and (not target or A.Name(target)==A.Name(s.roles.lm))
 local roster=A.GetRoster()
 local data={session=s.id,epoch=s.roles.epoch,revision=A.book.revision,sequence=A.book.financeSnapshotSerial,rows={},complete=full,members=full and {}or nil}
 for key,m in pairs(roster) do
  if full then data.members[key]=true end
  if not target or full or A.Name(target)==key then
   local r=A.ResolveBank(m.name)
   if r and (not filter or filter[r.bank])then
    local available,held=A.AvailableDKP(r.bank,r.net)
    data.rows[key]={character=m.name,bank=r.bank,net=r.net,gross=r.gross,available=available,held=held,spent=A.CurrentRaidSpend(r.bank,s.id)}
   end
  end
 end
 if not target and A.Name(s.roles.lm)~=me() then send('FINANCE_SNAPSHOT',data,s.roles.lm) end
 local function own(targetName)
  local key=A.Name(targetName);local row=data.rows[key]
  if row then local packet={session=data.session,epoch=data.epoch,revision=data.revision,sequence=data.sequence,rows={[key]=row},complete=false};send('FINANCE_SNAPSHOT',packet,targetName)end
 end
 if target then
  if A.Name(target)==A.Name(s.roles.lm)then send('FINANCE_SNAPSHOT',data,target)else own(target)end
 else
  for key in pairs(A.book.addonPeers or {})do local member=roster[key];if member and key~=me()and key~=A.Name(s.roles.lm)then own(member.name)end end
 end
end
local broadcastPersonal=A.BroadcastPersonal
function A.BroadcastPersonal(bank)
 if A.sim then return end
 if current()then
  if bank then dirtyBanks[A.Name(bank)]=true else for _,r in pairs(A.GetRoster())do local resolved=A.ResolveBank(r.name);if resolved then dirtyBanks[resolved.bank]=true end end end
 else return broadcastPersonal()end
end
local function flushFinance()
 if A.sim then return end
 if next(dirtyBanks)and A.IsRL()then local filter=dirtyBanks;dirtyBanks={};A.PublishFinanceSnapshot(nil,filter)end
end
function A.TrustedBalance(character)
 local s=current();local r=A.book and A.book.roleBalances and A.book.roleBalances[A.Name(character)]
 if not s or not r or r.session~=s.id or r.epoch~=s.roles.epoch or GetTime()-r.received<0 or GetTime()-r.received>10 then return end
 return {character=A.Name(character),bank=r.bank,net=r.net,gross=r.gross,source='RL',available=r.available,spent=r.spent or 0,received=r.received}
end
function A.BankBalance(bank)
 local n=oldBalance(bank);if n~=nil then return n end
 local s=current();if not s then return end
 for _,r in pairs(A.book.roleBalances or {}) do
  if r.bank==A.Name(bank) and r.session==s.id and r.epoch==s.roles.epoch and GetTime()-r.received>=0 and GetTime()-r.received<=10 then return r.net end
 end
end
local requestSession,requestTimes
function A.RequestFinanceBalance(character)
 local s=current();if not s then return end
 if requestSession~=s.id then requestSession=s.id;requestTimes={}end
 local key=A.Name(character);if GetTime()-(requestTimes[key]or -100)<2 then return end;requestTimes[key]=GetTime()
 send('BALANCE_REQUEST',{session=s.id,epoch=s.roles.epoch,character=character},s.roles.rl)
end
local publishBalance=A.PublishBalance
function A.PublishBalance(target)
 local s=current();if not s then return publishBalance(target) end
 if not A.IsRL() then A.RequestFinanceBalance(target);return end
 A.PublishFinanceSnapshot(target)
end
function A.ObserveResultAuthorization(s,force)
 if not s or s.protocol~=3 or not A.RaidLootAuthority(s,'rl') or not A.CanWrite() then return end
 local book=A.ActiveBook()
 for _,drop in ipairs(s.drops) do
  local target,cost,mode,spec=A.AwardTarget(s,drop)
  local resolved=target and A.ResolveBank(target,true)
  if target and (resolved or cost==0) then
   book.awardAuthorizations=book.awardAuthorizations or {}
   local previous=book.awardAuthorizations[drop.id]
   local acceptedBank=s.round and s.round.drop==drop.id and s.round.winner and s.round.winner.bank
   local auth={session=s.id,epoch=s.roles.epoch,target=target,bank=acceptedBank or resolved and resolved.bank or A.Name(target),
    cost=cost,item=drop.item,mode=mode,spec=spec,round=s.round and s.round.id,revision=s.revision}
   local available=resolved and A.AvailableDKP(resolved.bank,resolved.net,drop.id)
   auth.funded=cost==0 or resolved and (not acceptedBank or resolved.bank==acceptedBank) and available>=cost and not A.FinancialBusy(auth.bank,drop.id..':AWARD:DKP') or false
   auth.error=not auth.funded and (acceptedBank and resolved and acceptedBank~=resolved.bank and 'IDENTITY_CHANGED' or 'NO_FUNDS') or nil
   auth.lastFunding=previous and previous.lastFunding
   book.awardAuthorizations[drop.id]=auth
   book.fundReservations=book.fundReservations or {}
   if cost>0 and auth.funded then book.fundReservations[drop.id]={session=s.id,bank=auth.bank,cost=cost,state='HELD',target=target}
   elseif book.fundReservations[drop.id] and not (drop.pending and drop.pending.note) then book.fundReservations[drop.id].state='RELEASED' end
   local signature=tostring(auth.funded)..':'..auth.bank..':'..target..':'..cost..':'..tostring(auth.round)
   if force or not previous or previous.signature~=signature or GetTime()-(auth.lastFunding or -100)>=8 then
    book.fundingSerial=(book.fundingSerial or 0)+1
    local packet={session=s.id,epoch=s.roles.epoch,drop=drop.id,target=target,cost=cost,round=auth.round,funded=auth.funded,error=auth.error,serial=book.fundingSerial}
    auth.lastFunding=GetTime();auth.signature=signature
    if me()==A.Name(s.roles.lm) then drop.funding=A.Copy(packet);drop.funding.received=GetTime()else send('RESULT_FUNDING',packet,s.roles.lm)end
   else auth.signature=previous.signature end
  elseif drop.status=='WAIT' or drop.status=='CANCELLED' then
   if book.awardAuthorizations then book.awardAuthorizations[drop.id]=nil end
   local hold=book.fundReservations and book.fundReservations[drop.id];if hold and hold.state=='HELD' then hold.state='RELEASED' end
  end
 end
end
function A.CheckDeliveryFunds(s,drop)
 if not drop then return nil,'NO_RECIPIENT'end
 local target,cost=A.AwardTarget(s,drop);if not target then return nil,'NO_RECIPIENT'end
 if cost==0 then return true end
 if me()==A.Name(s.roles.rl)then A.ObserveResultAuthorization(s,true)end
 local funding=drop.funding;local round=s.round and s.round.drop==drop.id and s.round.id
 if funding and funding.funded and funding.cost==cost and A.Name(funding.target)==A.Name(target)and funding.round==round and GetTime()-(funding.received or -100)>-1 and GetTime()-(funding.received or -100)<=10 then return true end
 if not drop.fundingRequested or GetTime()-drop.fundingRequested>=2 then drop.fundingRequested=GetTime();send('FUNDING_REQUEST',{session=s.id,epoch=s.roles.epoch,drop=drop.id},s.roles.rl)end
 return nil,funding and funding.error or 'WAIT_FUNDING'
end
function A.QueueUnfundedBid(character,kind,amount,channel,request)
 local s=current();if not s or A.IsRL() or kind=='ROLL' or kind=='PASS' then return false end
 local r=A.TrustedBalance(character)
 if r and GetTime()-r.received<=10 then return false end
 if A.book.financeSnapshotAt and GetTime()-A.book.financeSnapshotAt<10 and s.financeSnapshotMembers and s.financeSnapshotMembers[A.Name(character)]then return false end
 s.pendingBids=s.pendingBids or {}
 if #s.pendingBids>=80 then return true end
 s.pendingBids[#s.pendingBids+1]={character=character,kind=kind,amount=amount,channel=channel,request=request,round=s.round.id}
 if not s.balanceRequestedAt or GetTime()-s.balanceRequestedAt>=1 then s.balanceRequestedAt=GetTime();A.RequestFinanceBalance(character) end
 return true
end
local function drainBids()
 local s=current();if not s or not A.IsHost() then return end
 local pending=s.pendingBids or {};s.pendingBids={}
 for _,p in ipairs(pending) do if s.round and p.round==s.round.id then A.SubmitHost(p.character,p.kind,p.amount,p.channel,p.request) end end
end
local function finishOwnDelivery(s,drop,op)
 local book=A.ActiveBook();local entry
 if not book.seen[drop.id..':AWARD']then entry=A.RecordAward(s,book,drop,op.bank,A.Viewer(),time(),op.afterN)
 else for _,row in ipairs(book.loot)do if row.id==drop.id..':AWARD'then entry=row;break end end end
 if not entry then return nil,'WAIT_ACK'end
 drop.pending=nil;drop.deliveredAt=time();op.delivery.announced=true
 if book.heldLoot then book.heldLoot[drop.heldId or drop.id]=nil end
 A.RecordBidWin(drop.id,drop.item,entry.character)
 if s==A.Active()then A.Publish(drop)else A.SendLedgerPage(s)end
 send('AWARD',entry)
 A.BroadcastPersonal(op.bank);return entry
end
function A.Commit(drop,quiet)
 local s=current();if not s then return oldCommit(drop,quiet)end
 if not A.IsHost()then return end
 local target,cost,mode,spec,bank=A.AwardTarget(s,drop);if not target then return end
 if cost==0 then return oldCommit(drop,quiet)end
 drop.pending=drop.pending or {target=target,time=GetTime()};drop.pending.received=true
 if A.CanWrite()then
  bank=bank or A.Bank(target)
  local op,err=A.QueueMoney('LOOT',bank,-cost,0,'Loot delivery: '..drop.item,{id=drop.id..':AWARD:DKP',reservation=drop.id,requiredBank=bank,metadata={raid=drop.raidSession or s.id,auctionSession=s.id,drop=drop.id,target=target}})
  if not op then drop.pending.error=err;return nil,err end
  op.delivery=op.delivery or {request=drop.id..':DELIVERY',session=s.id,epoch=s.roles.epoch,drop=drop.id,target=target,cost=cost,mode=mode,spec=spec,lm=A.Viewer(),own=true}
  drop.pending.operation=op.id
  if op.state~='DONE'then A.FinanceTick()end
  if op.state=='DONE'then return finishOwnDelivery(s,drop,op)end
  drop.pending.error=op.error;return nil,op.error or 'WAIT_ACK'
 end
 drop.pending.remote=drop.pending.remote or {id=drop.id..':DELIVERY',session=s.id,epoch=s.roles.epoch,drop=drop.id,item=drop.item,target=target,cost=cost,mode=mode,spec=spec,bank=bank}
 if not drop.pending.lastSent or GetTime()-drop.pending.lastSent>=3 then
  if (drop.pending.attempts or 0)>=5 then drop.pending.error='RETRY_RL';return nil,'RETRY_RL'end
  drop.pending.attempts=(drop.pending.attempts or 0)+1
  drop.pending.lastSent=GetTime();A.Publish(drop,nil,true);send('DELIVERY_REQUEST',drop.pending.remote,s.roles.rl)
 end
 return nil,'WAIT_RL'
end
function A.RestoreModernSession()
 local saved=A.book and A.book.live
 if A.session or not saved or saved.protocol~=3 or not saved.active or not saved.roles then return end
 local roster=A.GetRoster();if not roster[A.Name(saved.roles.rl)] or not roster[A.Name(saved.roles.lm)] then return end
 if me()~=A.Name(saved.roles.rl) and me()~=A.Name(saved.roles.lm) then return end
 A.session=saved;saved.rolesAccepted=true;saved.roster=roster
 local r=saved.round
 if r and r.expiresAt and not r.paused then r.ends=GetTime()+math.max(0,r.expiresAt-time()) end
 if r and r.prepExpiresAt and not r.paused then r.prepEnds=GetTime()+math.max(0,r.prepExpiresAt-time()) end
 if A.IsHost() then A.Publish(nil,nil,true) end
end
local function context(d,s) return type(d)=='table' and s and d.session==s.id and d.epoch==s.roles.epoch end
local discoveries={}
local function discover(s,target)
 if not s or me()~=A.Name(s.roles.rl) or not A.GetRoster()[A.Name(target)] then return end
 local key=A.Name(target);if GetTime()-(discoveries[key] or -100)<1 then return end;discoveries[key]=GetTime();A.book.addonPeers[key]=true
 send(s.lootPolicyABI==1 and 'LOOT_POLICY_SESSION'or'RAID_SESSION',A.RaidSessionDescriptor(s),target)
 local grant=A.book.roleGrant
 if not A.VerifiedController(A.Viewer()) and grant and A.GetRoster()[A.Name(grant.by)] then
  send('ROLE_PROOF_REQUEST',{session=s.id,epoch=s.roles.epoch,requester=target},grant.by)
 end
 if A.IsHost() then A.Publish(nil,target,true)
 else send('SESSION_SNAPSHOT_REQUEST',{session=s.id,epoch=s.roles.epoch,requester=target},s.roles.lm) end
 A.PublishFinanceSnapshot(target)
end
function A.HandleRoleProtocol(kind,d,channel,sender)
 local s=current();local key=A.Name(sender)
 if kind=='FIND' and s then
  if A.GetRoster()[key] then
   if me()==A.Name(s.roles.rl) then discover(s,sender)
   elseif A.IsHost() then send('SESSION_REQUEST',{session=s.id,epoch=s.roles.epoch,requester=sender},s.roles.rl) end
  end
  return true
 elseif kind=='SESSION_REQUEST' then
  if channel=='WHISPER' and context(d,s) and A.IsRL() and A.GetRoster()[key] then
   if A.Name(d.requester)==key or key==A.Name(s.roles.lm) then discoveries[A.Name(d.requester)]=nil;discover(s,d.requester) end
  end
  return true
 elseif kind=='SESSION_SNAPSHOT_REQUEST' then
  if channel=='WHISPER' and context(d,s) and A.IsHost() and A.TrustedRolePeer(sender,'rl') and A.GetRoster()[A.Name(d.requester)] then A.Publish(nil,d.requester,true) end
  return true
 elseif kind=='ROLE_PROOF_REQUEST' then
  local grant=A.book.roleGrant
  if channel=='WHISPER' and type(d)=='table' and grant and grant.epoch==d.epoch and key==A.Name(grant.rl) and A.Name(grant.by)==me() and A.VerifiedController(A.Viewer()) and A.GetRoster()[A.Name(d.requester)] then local proof=A.Copy(grant);proof.session=d.session;send('ROLE_GRANT',proof,d.requester) end
  return true
 elseif kind=='ROLE_GRANT' then
  if (channel=='RAID' or channel=='WHISPER') and type(d)=='table' and A.VerifiedController(sender) and A.Name(d.by)==key and A.GetRoster()[A.Name(d.rl)] and A.GetRoster()[A.Name(d.lm)] then
   A.book.roleGrant=A.Copy(d)
   if channel=='WHISPER' then send('SESSION_REQUEST',{session=d.session,epoch=d.epoch,requester=A.Viewer()},d.rl) end
  end
  return true
 elseif kind=='RAID_SESSION' or kind=='LOOT_POLICY_SESSION' then
   if kind=='LOOT_POLICY_SESSION'and(type(d)~='table'or d.lootPolicyABI~=1)then return true end
   if kind=='RAID_SESSION'and type(d)=='table'and(d.lootPolicyABI==1 or s and s.lootPolicyABI==1)then return true end
  if channel~='RAID' and channel~='WHISPER' or type(d)~='table' or d.protocol~=3 or type(d.roles)~='table' or type(d.id)~='string' then return true end
  if key~=A.Name(d.roles.rl) or not A.GetRoster()[key] or not A.GetRoster()[A.Name(d.roles.lm)] or A.Name(d.host)~=A.Name(d.roles.lm) then return true end
  local grant=A.book.roleGrant
  if not A.VerifiedController(sender) and not (grant and grant.epoch==d.roles.epoch and A.Name(grant.rl)==key and A.Name(grant.lm)==A.Name(d.roles.lm)) then return true end
  if A.session and A.session.active and not A.session.rewardsClosed and A.session.id~=d.id then return true end
  if A.InvalidateFinanceBlockers then A.InvalidateFinanceBlockers() end
  if A.session then A.book.raids=A.book.raids or {};A.book.raids[A.session.id]=A.session end
  if s and s.id==d.id then return true end
  local saved=A.book.raids and A.book.raids[d.id]
  local restore=saved and saved.roles and saved.roles.epoch==d.roles.epoch and (me()==A.Name(d.roles.rl) or me()==A.Name(d.roles.lm))
  A.session=restore and saved or A.Copy(d)
  s=A.session;s.rolesAccepted=true;s.roster=A.GetRoster();s.received=GetTime()
  if not restore and me()==A.Name(s.roles.lm) and (s.activeAuction or s.lootPresent) then s.recoveryRequired=true end
  if A.InitializeConsumptionInventory then A.InitializeConsumptionInventory() end
  A.book.live=s;A.book.raids=A.book.raids or {};A.book.raids[s.id]=s;A.book.roleBalances={}
  if A.IsHost() then A.Publish(nil,nil,true) end
  if A.Refresh then A.Refresh() end
  return true
 elseif kind=='FUNDING_REQUEST' then
  s=type(d)=='table' and A.StoredRaid(d.session)or s
  if channel=='WHISPER' and context(d,s) and A.RaidRolePeer(s,sender,'lm') and me()==A.Name(s.roles.rl)then
   A.ObserveResultAuthorization(s,true)
   if not A.CanWrite()then
    local drop=A.FindDrop(s,d.drop);local target,cost;if drop then target,cost=A.AwardTarget(s,drop)end
    if target then A.book.fundingSerial=(A.book.fundingSerial or 0)+1;send('RESULT_FUNDING',{session=s.id,epoch=s.roles.epoch,drop=d.drop,target=target,cost=cost,round=s.round and s.round.id,funded=false,error='NO_WRITE',serial=A.book.fundingSerial},sender)end
   end
  end
  return true
 elseif kind=='RESULT_FUNDING' then
  s=type(d)=='table' and A.StoredRaid(d.session)or s
  if channel~='WHISPER' or not context(d,s)or not A.RaidRolePeer(s,sender,'rl')or not A.RaidLootAuthority(s,'lm')or type(d.funded)~='boolean'or not A.Number(d.serial,1,1000000000)then return true end
  local drop=A.FindDrop(s,d.drop);local target,cost;if drop then target,cost=A.AwardTarget(s,drop)end
  if drop and target and A.Name(target)==A.Name(d.target)and cost==d.cost and d.round==(s.round and s.round.id)and (not drop.funding or d.serial>=(drop.funding.serial or 0))then
   drop.funding=A.Copy(d);drop.funding.received=GetTime();if A.Refresh then A.Refresh()end
  end
  return true
 elseif kind=='FINANCE_RELEASE' then
  if channel=='RAID' and context(d,s) and A.TrustedRolePeer(sender,'rl') and s.rewardsClosed and type(d.id)=='string' then
   s.financeReleased=d.id;s.financeReleaseReason=d.reason
  end
  return true
 elseif kind=='LM_RECOVERY' then
  if channel~='WHISPER' or not context(d,s) or key~=A.Name(s.roles.rl) or not A.GetRoster()[key] or me()~=A.Name(s.roles.lm) or not s.recoveryRequired or type(d.drops)~='table' or not A.RequiredReason(d.reason) then return true end
  if A.InvalidateFinanceBlockers then A.InvalidateFinanceBlockers() end
  -- Prepare the complete recovery projection before publishing any field.
  -- In particular, a malformed later drop cannot replace the prior drop list
  -- or install only the first held item before failing.
  local drops=A.Copy(d.drops);local round=d.round and A.Copy(d.round) or nil
  local held={}
  for _,drop in ipairs(drops)do if drop.custody=='LM' and drop.status~='AWARDED'then drop.heldId=drop.id;held[drop.id]=A.Copy(drop)end end
  local serial=math.max(s.serial or 0,tonumber(d.serial) or 0)
  local revision=math.max(s.revision or 0,tonumber(d.revision)or 0)+1
  local loot={};for _,row in ipairs(d.loot or {})do loot[#loot+1]=row end
  local history=s.recoveryHistory or {}
  assert(type(history)=='table','Invalid recovery history')
  local entry={actor=sender,at=time(),reason=d.reason,round=round and round.id}
  local interrupted=round and round.phase~='AWARD'
  if interrupted then
   local drop=A.FindDrop({drops=drops},round.drop);if drop then drop.status='WAIT';drop.started=nil end
   round=nil
  end
  local heldLoot=A.book.heldLoot or {}
  if next(held)then assert(type(heldLoot)=='table','Invalid held loot')end
  s.drops,s.round,s.serial,s.revision=drops,round,serial,revision
  A.book.heldLoot=heldLoot;for id,drop in pairs(held)do heldLoot[id]=drop end
  s.recoveryHistory=history;history[#history+1]=entry
  s.recoveryRequired=nil;A.Touch(s)
  for _,row in ipairs(loot)do A.RememberPublicLoot(row)end
  if interrupted then A.AnnounceLM('[GuildDKP] '..A.Text('A licit megszakítva.','The auction was cancelled.',true))end
  A.Publish(nil,nil,true);return true
 elseif kind=='FINANCE_SNAPSHOT' then
  if channel~='WHISPER' or not context(d,s) or not A.TrustedRolePeer(sender,'rl') or type(d.rows)~='table' then return true end
  if not A.Number(d.sequence,1,1000000000) or d.sequence<=(s.financeSequence or 0) then return true end
  for character,r in pairs(d.rows) do
   if not A.GetRoster()[A.Name(character)] or type(r)~='table' or type(r.net)~='number' or type(r.gross)~='number' or type(r.available)~='number' or
    not A.Number(r.net,-1000000000,1000000000) or not A.Number(r.gross,0,1000000000) or not A.CharacterName(r.bank) or not A.Number(r.available,0,math.max(0,r.net)) or r.spent~=nil and not A.Number(r.spent,0,1000000000) then return true end
  end
  if d.complete then
   if type(d.members)~='table'then return true end
   for character,present in pairs(d.members)do if type(character)~='string'or present~=true or not A.GetRoster()[A.Name(character)]then return true end end
  end
  s.financeSequence=d.sequence
  A.book.roleBalances=A.book.roleBalances or {}
  if d.complete then A.book.financeSnapshotAt=GetTime();s.financeSnapshotMembers=A.Copy(d.members or {})end
  for character,r in pairs(d.rows) do
   if A.GetRoster()[A.Name(character)] and type(r)=='table' and A.Number(r.net,-1000000000,1000000000) and A.Number(r.gross,0,1000000000) and A.CharacterName(r.bank) and A.Number(r.available,0,math.max(0,r.net)) then
    if me()==A.Name(s.roles.lm) or A.Name(character)==me() then
     r=A.Copy(r);r.received=GetTime();r.session=s.id;r.epoch=s.roles.epoch;A.book.roleBalances[A.Name(character)]=r
     if A.Name(character)==me() then s.private={bank=r.bank,balance=r.net,gross=r.gross,available=r.available,spent=r.spent or 0,revision=d.revision} end
    end
   end
  end
  drainBids()
  if A.Refresh then A.Refresh() end
  return true
 elseif kind=='BALANCE_REQUEST' then
  if channel=='WHISPER' and context(d,s) and A.IsRL() and A.GetRoster()[key] then
   A.book.addonPeers[key]=true
   A.PublishFinanceSnapshot(sender)
   if d.character and A.GetRoster()[A.Name(d.character)] then A.book.addonPeers[A.Name(d.character)]=true;A.PublishFinanceSnapshot(d.character) end
  end
  return true
 elseif kind=='MY' and s then
  if d==s.id and A.GetRoster()[key] then
   if A.IsRL() then A.PublishBalance(sender) else A.RequestFinanceBalance(sender) end
  end
  return true
 elseif kind=='DELIVERY_REQUEST' then
  s=type(d)=='table' and A.StoredRaid and A.StoredRaid(d.session) or s
  if channel~='WHISPER' or not context(d,s) or not A.RaidLootAuthority(s,'rl') or not A.RaidRolePeer(s,sender,'lm') then return true end
  local auth=A.book.awardAuthorizations and A.book.awardAuthorizations[d.drop]
  local drop=A.FindDrop(s,d.drop)
  if not auth or not drop or auth.session~=s.id or auth.epoch~=s.roles.epoch or auth.item~=d.item or auth.cost~=d.cost or A.Name(auth.target)~=A.Name(d.target) then return true end
  if auth.cost>0 and not auth.funded then A.ObserveResultAuthorization(s,true);return true end
  if auth.cost>0 then
   local op=A.QueueMoney('LOOT',auth.bank,-auth.cost,0,'Loot delivery: '..drop.item,{id=drop.id..':AWARD:DKP',reservation=drop.id,requiredBank=auth.bank,metadata={raid=drop.raidSession or s.id,auctionSession=s.id,drop=drop.id,target=auth.target}})
   if op then op.delivery={request=d.id,session=s.id,epoch=s.roles.epoch,drop=drop.id,target=auth.target,mode=auth.mode,spec=auth.spec,cost=auth.cost,lm=sender} end
  else
   if not A.book.seen[drop.id..':AWARD'] then A.RecordAward(s,A.book,drop,auth.bank,A.Viewer(),time()) end
   local copy=A.Copy(d);copy.bank=auth.bank;send('DELIVERY_ACK',copy,sender)
  end
  return true
 elseif kind=='DELIVERY_STATUS' then
  s=type(d)=='table' and A.StoredRaid and A.StoredRaid(d.session) or s
  if channel~='WHISPER' or not context(d,s) or not A.RaidRolePeer(s,sender,'rl') then return true end
  local drop=A.FindDrop(s,d.drop)
  if drop and drop.pending and drop.pending.remote and d.id==drop.pending.remote.id then drop.pending.error=d.error;drop.pending.financeState=d.state end
  return true
 elseif kind=='AWARD' and type(d)=='table' and d.cost==0 then
  local source=A.StoredRaid(d.auctionSession or d.session)
  if not source or source.protocol~=3 then return false end
  if A.RaidRolePeer(source,sender,'lm')and type(d.id)=='string' then
   local drop=A.FindDrop(source,d.id:gsub(':AWARD$',''));local target,cost
   if drop then target,cost=A.AwardTarget(source,drop)end
   if drop and drop.item==d.item and ((cost==0 and A.Name(target)==A.Name(d.character))or drop.status=='AWARDED' and drop.cost==0 and A.Name(drop.winner)==A.Name(d.character))then
    A.RememberPublicLoot(d);A.RecordBidWin(drop.id,drop.item,d.character)
   end
  end
  return true
 elseif kind=='DELIVERY_ACK' then
  s=type(d)=='table' and A.StoredRaid and A.StoredRaid(d.session) or s
  if channel~='WHISPER' or not context(d,s) or not A.RaidLootAuthority(s,'lm') or not A.RaidRolePeer(s,sender,'rl') then return true end
  local drop=A.FindDrop(s,d.drop);local p=drop and drop.pending
  if not p or not p.remote or p.remote.id~=d.id or p.remote.cost~=d.cost or A.Name(p.target)~=A.Name(d.target) then return true end
  local entry
  if A.book.seen[drop.id..':AWARD'] then for _,row in ipairs(A.book.loot) do if row.id==drop.id..':AWARD' then entry=row;break end end
  else entry=A.RecordAward(s,A.book,drop,d.bank,A.Viewer(),time(),d.net) end
  if entry then
   if A.book.heldLoot then A.book.heldLoot[drop.heldId or drop.id]=nil end
   drop.pending=nil;drop.deliveredAt=time();A.RecordBidWin(drop.id,drop.item,entry.character)
   if s==A.Active() then A.Publish(drop) else A.SendLedgerPage(s) end
   send('AWARD',entry)
  end
  return true
 end
 return false
end
local last=0
function A.RoleProtocolTick()
 local s=current();if not A.ActiveBook()or GetTime()-last<1 then return end;last=GetTime()
  local finance=A.FinanceState()
  for _,id in ipairs(A.PendingFinanceOperations()) do local op=finance.operations[id]
   if op.delivery and op.state~='DONE' then
    local d=op.delivery;local raid=A.StoredRaid(d.session or s and s.id)
    if raid and me()==A.Name(raid.roles.rl) then
     local status=A.OfficerEditable() and op.state or 'NO_WRITE'
     if d.own then local drop=A.FindDrop(raid,d.drop);if drop and drop.pending then drop.pending.error=status=='NO_WRITE' and status or op.error;drop.pending.financeState=status end end
     if d.lastStatus~=status then
      send('DELIVERY_STATUS',{id=d.request,session=raid.id,epoch=raid.roles.epoch,drop=d.drop,state=status,error=status=='NO_WRITE' and status or op.error},d.lm)
      d.lastStatus=status
     end
    end
   end
   if op.delivery and op.state=='DONE' and not op.delivery.announced then
    local d=op.delivery
    local raid=A.StoredRaid(d.session or s and s.id)
    if A.RaidLootAuthority(raid,'rl') then
     local drop=A.FindDrop(raid,d.drop)
     if d.own and drop then finishOwnDelivery(raid,drop,op)
     else
     if drop and not A.ActiveBook().seen[drop.id..':AWARD'] then A.RecordAward(raid,A.ActiveBook(),drop,op.bank,A.Viewer(),time(),op.afterN);A.BroadcastPersonal(op.bank)end
     send('DELIVERY_ACK',{id=d.request,session=raid.id,epoch=raid.roles.epoch,drop=d.drop,target=d.target,cost=d.cost,bank=op.bank,net=op.afterN},d.lm)
     op.delivery.announced=true
     end
    end
   end
  end
 if s then A.ObserveResultAuthorization(s)end
 flushFinance()
 for _,raid in pairs(A.ActiveBook().raids or {}) do
  if A.RaidLootAuthority(raid,'lm') then
   for _,drop in ipairs(raid.drops) do
    if drop.pending and drop.pending.received and drop.pending.remote then A.WithRaidLootSession(raid.id,A.Commit,drop,true) end
   end
  end
 end
end
function A.RetryRemoteDelivery(drop)
 local p=drop and drop.pending
 if not A.IsHost() or not p or not p.remote or not p.received then return nil,'INVALID_OPERATION' end
 p.attempts=0;p.lastSent=nil;p.error=nil;return A.Commit(drop,true)
end
function A.RecoverLootMasterState(reason)
 local s=current();if not s or not A.IsRL() then return nil,'NO_AUTHORITY' end
 local why,err=A.RequiredReason(reason);if not why then return nil,err end
 local rows={};for _,d in ipairs(s.drops)do rows[#rows+1]=A.PublicEpicDrop(d)end
 local loot={};local wanted={};for _,d in ipairs(s.drops)do wanted[d.id..':AWARD']=true end
 for _,row in ipairs(A.book.loot)do if wanted[row.id]then loot[#loot+1]=A.Copy(row)end end
 send('LM_RECOVERY',{session=s.id,epoch=s.roles.epoch,drops=rows,round=A.PublicAuctionRound(s.round),serial=s.serial,revision=s.revision,loot=loot,reason=why},s.roles.lm)
 return true
end
function A.ReleaseFinanceAuthority(reason)
 local s=current();if not s or not A.IsRL() or not s.rewardsClosed or s.round then return nil,'BUSY' end
 local why,err=A.RequiredReason(reason);if not why then return nil,err end
 if A.PendingIdentityWork and A.PendingIdentityWork()then return nil,'BUSY'end
 local f=A.FinanceState()
 for _,op in pairs(f.operations)do if op.state~='DONE' and op.state~='CANCELLED'then return nil,'BUSY'end end
 for _,raid in pairs(A.book.raids or {})do for _,d in ipairs(raid.drops)do if d.quality==4 and d.status~='AWARDED' and d.status~='CLOSED'then return nil,'BUSY'end end end
 for _,hold in pairs(A.book.fundReservations or {})do if hold.state=='HELD'then return nil,'BUSY'end end
 local id='RELEASE:'..s.id..':'..time();s.financeReleased=id;s.financeReleaseReason=why
 send('FINANCE_RELEASE',{session=s.id,epoch=s.roles.epoch,id=id,reason=why});return true
end
