local _,A=...
local function b() return A.ActiveBook() end
local function nextID(kind)
 b().adminSerial=(b().adminSerial or 0)+1
 return kind..':'..A.Name(A.Viewer())..':'..time()..':'..b().adminSerial
end
function A.IsGuildMaster(name)
 if A.sim then return A.Name(name or A.Viewer())==A.Name(A.sim.viewer) end
 for i=1,GetNumGuildMembers(true) do local n,_,rank=GetGuildRosterInfo(i);if A.Name(n)==A.Name(name or A.Viewer()) then return rank==0 end end
 return false
end
local authority,canWrite=A.Authority,A.CanWrite
function A.Authority()
 local s=A.Active();if s and s.active and GetNumRaidMembers()>0 then return authority() end
 local grant=b() and b().guildWriter
 if grant and A.IsGuildMember(grant.name) and A.IsGuildMaster(grant.by) then return grant.name end
 local saved=b() and b().live;if saved and saved.protocol==3 and saved.rolesAccepted and saved.rewardsClosed then return saved.roles.rl end
 return authority()
end
function A.CanWrite()
 if A.sim then return true end
 local s=A.Active();local live=b() and b().live
 if s and live and s.id~=live.id and s.roles and live.roles and A.Name(s.roles.rl)~=A.Name(live.roles.rl) then return false end
 if s and s.active and GetNumRaidMembers()>0 then return not s.financeReleased and canWrite() end
 local grant=b() and b().guildWriter
 if grant and A.IsGuildMaster(grant.by) and A.IsGuildMember(grant.name) then return A.Name(grant.name)==A.Name(A.Viewer()) and A.OfficerEditable() end
 local saved=b() and b().live
 if saved and saved.protocol==3 and saved.rolesAccepted and saved.rewardsClosed then return not saved.financeReleased and A.Name(saved.roles.rl)==A.Name(A.Viewer()) and A.OfficerEditable() end
 return canWrite()
end
-- Manual corrections are an Officer Note capability, independent of creating
-- an addon raid. Automatic rewards/loot/query authority still use CanWrite.
function A.CanManageFinance(kind)
 if A.CanWrite()then return true end
 if kind and kind~='MANUAL'then return false end
 local s=A.Active();if s and s.active and not s.rewardsClosed then return false end
 return A.OfficerEditable()and A.IsGuildMember(A.Viewer())or false
end
function A.CanProcessMoney(op)
 if A.CanWrite()then return true end
 return op and op.kind=='MANUAL'and op.manualFinance==true and
  A.Name(op.actor)==A.Name(A.Viewer())and A.CanManageFinance('MANUAL')or false
end
function A.AssignGuildWriter(name,reason)
 if not A.IsGuildMaster() or not A.OfficerEditable() then return nil,'GM_REQUIRED' end
 if A.PendingIdentityWork and A.PendingIdentityWork()then return nil,'BUSY'end
 local s=A.Active();if s and s.active then return nil,'RAID_ACTIVE' end
 for _,hold in pairs(b().fundReservations or {}) do if hold.state=='HELD' then return nil,'BUSY' end end
 local f=A.FinanceState();for _,op in pairs(f.operations)do if op.state~='DONE' and op.state~='CANCELLED'then return nil,'BUSY'end end
 local key=A.CharacterName(name);if not key or not A.IsGuildMember(key) then return nil,'INVALID_NAME' end
 local previous=b().live
 if previous and previous.protocol==3 and previous.roles and A.Name(previous.roles.rl)~=key and not previous.financeReleased and A.IsGuildMember(previous.roles.rl) then return nil,'FINANCE_RELEASE_REQUIRED' end
 local why,err=A.RequiredReason(reason);if not why then return nil,err end
 local grant={name=key,by=A.Viewer(),reason=why,id=nextID('GUILD_WRITER'),at=time()}
 b().guildWriter=grant
 if not A.sim then A.Transmit('GUILD_WRITER',grant,'GUILD') end
 return grant
end
local roleHandler=A.HandleRoleProtocol
function A.HandleRoleProtocol(kind,d,channel,sender)
 if kind=='GUILD_WRITER' then
  local s=A.Active()
  if channel=='GUILD' and type(d)=='table' and A.IsGuildMaster(sender) and A.Name(d.by)==A.Name(sender) and
   A.CharacterName(d.name) and A.IsGuildMember(d.name) and type(d.at)=='number' and (not s or not s.active or s.rewardsClosed) and
   (not b().guildWriter or d.at>=b().guildWriter.at) then b().guildWriter=A.Copy(d) end
  return true
 end
 return roleHandler(kind,d,channel,sender)
end
function A.NetCap() return math.max(0,tonumber(b().netCap~=nil and b().netCap or A.Prefs().netCap) or 0) end
function A.SetNetCap(value,reason)
 local amount=A.Number(value,0,1000000000);if not amount then return nil,'INVALID_AMOUNT' end
 if not A.CanWrite() then return nil,'NO_WRITE' end
 local why,err=A.RequiredReason(reason);if not why then return nil,err end
 b().policyHistory=b().policyHistory or {};b().policyHistory[#b().policyHistory+1]={id=nextID('CAP'),before=A.NetCap(),after=amount,reason=why,actor=A.Viewer(),at=time()}
 b().netCap=amount;return true
end
function A.FinanceTargets()
 local rows={}
 for i=1,GetNumGuildMembers(true) do
  local name,_,_,_,_,_,_,raw=GetGuildRosterInfo(i);local n,g=A.OfficerFields(raw)
  if n~=nil and g and g>=0 then
   local resolved=A.ResolveBank(name)
   if resolved and resolved.bank==A.Name(name) then rows[#rows+1]={bank=A.Name(name),net=n,gross=g,flag=raw:match('[Gg]%s*$')~=nil,expected=raw} end
  end
 end
 if A.sim then
  rows={};for bank,net in pairs(b().balance) do rows[#rows+1]={bank=bank,net=net,gross=b().gross and b().gross[bank] or net,flag=false} end
 end
 table.sort(rows,function(x,y)return x.bank<y.bank end);return rows
end
function A.PreviewFinanceChange(kind,targets)
 if not A.CanManageFinance(kind) then return nil,'NO_WRITE' end
 if kind=='RESET' and (not A.IsGuildMaster() or not A.OfficerEditable() and not A.sim) then return nil,'GM_REQUIRED' end
 local p={id=nextID(kind),kind=kind,created=time(),actor=A.Viewer(),rows={}}
 local seen={}
 for _,target in ipairs(targets or {}) do
  local key=A.CharacterName(target.bank)
  if not key or seen[key] or not A.Number(target.net,-1000000000,1000000000) or not A.Number(target.gross,0,1000000000) then return nil,'INVALID_AMOUNT' end
  seen[key]=true
  local row=A.OfficerRow(key);local net,gross
  if row then net,gross=A.OfficerFields(row.raw) end
  if A.sim then net=b().balance[key];gross=b().gross and b().gross[key] or net end
  local init=row and A.Trim(row.raw)=='' and target.initialize==true
  if init then net,gross=0,0 end
  if net==nil or gross==nil or gross<0 or A.FinancialBusy(key) then return nil,'CONFLICT' end
  local available,held=A.AvailableDKP(key,net)
  if held>0 then return nil,'BUSY' end
  local newN,newB=kind=='RESET' and 0 or target.net,kind=='RESET' and 0 or target.gross
  if not A.Number(newN-net,-1000000000,1000000000) or not A.Number(newB-gross,-1000000000,1000000000) then return nil,'INVALID_AMOUNT' end
  p.rows[#p.rows+1]={bank=key,beforeN=net,beforeB=gross,net=newN,gross=newB,deltaN=newN-net,deltaB=newB-gross,
   flag=target.flag,initialize=init,expected=row and row.raw}
 end
 if #p.rows==0 then return nil,'EMPTY' end
 b().adminPreviews=b().adminPreviews or {};b().adminPreviews[p.id]=p;return p
end
function A.InvalidateFinanceDraft()
 local form=A.AdminForm;if not form then return end
 for _,key in ipairs({'preview','decay','compensation'})do
  local p=form[key];if p and not p.batch then p.invalidated=true end;form[key]=nil
 end
end
function A.PrepareManualAdjustment(characters,amount,reason)
 A.InvalidateFinanceDraft()
 if not A.Number(amount,-1000000000,1000000000) or amount==0 then return nil,'INVALID_AMOUNT' end
 local why,err=A.RequiredReason(reason);if not why then return nil,err end
 local targets,seen={},{}
 for _,name in ipairs(characters or {}) do
  local r,e=A.ResolveManualBank(name);if not r then return nil,e end
  if not seen[r.bank] then
   seen[r.bank]=true
   local delta=amount
   if delta>0 and A.NetCap()>0 then delta=math.min(delta,math.max(0,A.NetCap()-r.net)) end
   targets[#targets+1]={bank=r.bank,net=r.net+delta,gross=r.gross+(amount>0 and amount or 0),initialize=r.initialize}
  end
 end
 local p,e=A.PreviewFinanceChange('MANUAL',targets)
 if p then p.requested=amount;p.reason=why;p.cap=A.NetCap();if A.AdminForm then A.AdminForm.preview=p;A.AdminForm.decay=nil;A.AdminForm.compensation=nil end end
 return p,e
end
function A.ApplyFinancePreview(id,reason)
 local p=b().adminPreviews and b().adminPreviews[id]
 if not p or not A.CanManageFinance(p.kind) or A.Name(p.actor)~=A.Name(A.Viewer()) then return nil,'NO_WRITE' end
 if p.kind=='RESET' and (not A.IsGuildMaster() or not A.sim and not A.OfficerEditable()) then return nil,'GM_REQUIRED' end
 if p.batch then return p.batch end
 if p.invalidated then return nil,'CONFLICT'end
 if p.kind=='MANUAL' and p.cap~=A.NetCap() then return nil,'CONFLICT' end
 if p.import and A.ImportLinksUnchanged then local ok,e=A.ImportLinksUnchanged(p);if not ok then return nil,e end end
 local why,err=A.RequiredReason(reason);if not why then return nil,err end
 for _,r in ipairs(p.rows) do
  if r.initialize then local resolved=A.ResolveManualBank(r.bank);if not resolved or not resolved.initialize or resolved.bank~=r.bank then return nil,'CONFLICT'end end
  local row=A.OfficerRow(r.bank)
  if not A.sim and (not row or row.raw~=r.expected) or A.FinancialBusy(r.bank) then return nil,'CONFLICT' end
  local _,held=A.AvailableDKP(r.bank,r.beforeN);if held>0 then return nil,'BUSY' end
 end
 local snap=A.CreateFinanceSnapshot(why);snap.pinned=true
 local batch={id=p.id,kind=p.kind,reason=why,snapshot=snap.id,rows={},expectedCount=#p.rows,state='PROCESSING',created=time()}
 local f=A.FinanceState();f.batches[batch.id]=batch;p.batch=batch
 for _,r in ipairs(p.rows) do
  local op,e=A.QueueMoney(p.kind,r.bank,r.deltaN,r.deltaB,why,{id=p.id..':'..r.bank,batch=batch.id,expected=r.expected,allowNegative=true,bankFlag=r.flag,initialize=r.initialize,directBank=true,manualFinance=p.kind=='MANUAL'})
  if not op then batch.error=e;return batch,e end
  batch.rows[#batch.rows+1]=op.id
 end
 return batch
end
function A.PreviewRestore(snapshotID)
 local f=A.FinanceState()
 for _,snap in ipairs(f.snapshots) do if snap.id==snapshotID then
  local targets={};for bank,r in pairs(snap.banks) do targets[#targets+1]={bank=bank,net=r.net,gross=r.gross,flag=r.flag} end
  local p,err=A.PreviewFinanceChange('RESTORE',targets);if p then p.snapshot=snapshotID end;return p,err
 end end
 return nil,'UNKNOWN_SNAPSHOT'
end
function A.CompensationPreview(batchID)
 local result={id=nextID('UNDO'),kind='COMPENSATE',source=batchID,rows={}}
 local remaining={}
 for _,e in ipairs(b().events) do
  if e.id==batchID or e.batch==batchID or e.reward==batchID then
   if e.undoOf or e.compensatedBy then return nil,'ALREADY_COMPENSATED' end
   local n,_,g=A.OfficerBalance(e.bank);if n==nil or g==nil or g-(e.grossDelta or 0)<0 then return nil,'INVALID_GROSS' end
   remaining[e.bank]=(remaining[e.bank] or g)-(e.grossDelta or 0);if remaining[e.bank]<0 then return nil,'INVALID_GROSS' end
   result.rows[#result.rows+1]={source=e.id,bank=e.bank,deltaN=-e.delta,deltaB=-(e.grossDelta or 0),beforeN=n,afterN=n-e.delta,delivered=e.loot~=nil}
  end
 end
 if #result.rows==0 then return nil,'EMPTY' end
 return result
end
function A.ApplyCompensation(preview,reason)
 if not A.CanWrite() or not preview or preview.kind~='COMPENSATE' then return nil,'NO_WRITE' end
 local why,err=A.RequiredReason(reason);if not why then return nil,err end
 local fresh,e=A.CompensationPreview(preview.source);if not fresh then return nil,e end
 if #fresh.rows~=#preview.rows then return nil,'CONFLICT' end
 for i,r in ipairs(fresh.rows)do if r.source~=preview.rows[i].source or r.beforeN~=preview.rows[i].beforeN then return nil,'CONFLICT' end end
 for _,r in ipairs(fresh.rows) do if A.FinancialBusy(r.bank) then return nil,'BUSY' end end
 A.CreateFinanceSnapshot(why);local out={}
 for _,r in ipairs(fresh.rows) do
  local op,x=A.QueueMoney('COMPENSATE',r.bank,r.deltaN,r.deltaB,why,{id=r.source..':UNDO',undoOf=r.source,batch=preview.id,allowNegative=true})
  if not op then return nil,x end;out[#out+1]=op
 end
 return out
end
function A.RetryFinanceOperation(id,reason)
 local why,err=A.RequiredReason(reason);if not why then return nil,err end
 local f=A.FinanceState();local op=f.operations[id]
 if not A.CanProcessMoney(op)then return nil,'NO_WRITE'end
 if not op or op.state~='CONFLICT' then return nil,'INVALID_OPERATION' end
 local row=A.OfficerRow(op.bank)
 if not row or op.note and row.raw~=op.note.before and row.raw~=op.note.after or not op.note and op.expected and row.raw~=op.expected then return nil,'CONFLICT' end
 if op.note then op.note.attempts=0;op.note.sent=0 end
 op.review={actor=A.Viewer(),reason=why,at=time()};op.state='QUEUED';op.error=nil;return op
end
function A.SetDKPBankFlag(name,enabled,reason)
 if type(enabled)~='boolean' then return nil,'INVALID_OPERATION' end
 local r,err=A.ResolveBank(name);if not r then return nil,err end
 if A.LinkBankBusy(name,r.bank) then return nil,'BUSY' end
 A.CreateFinanceSnapshot(reason)
 return A.QueueMoney('BANK_FLAG',r.bank,0,0,reason,{bankFlag=enabled})
end
function A.PreviewBankMerge(source,target,clearSourceFlag)
 if not A.CanWrite() then return nil,'NO_WRITE' end
 local sk,tk=A.CharacterName(source),A.CharacterName(target)
 if not sk or not tk or sk==tk then return nil,'INVALID_NAME' end
 local sr,tr=A.OfficerRow(sk),A.OfficerRow(tk);local sn,sg,tn,tg
 if sr then sn,sg=A.OfficerFields(sr.raw) end;if tr then tn,tg=A.OfficerFields(tr.raw) end
 if sn==nil or sg==nil or sg<0 or tn==nil or tg==nil or tg<0 then return nil,'INVALID_NOTE' end
 if sr.raw:match('[Gg]%s*$') and not clearSourceFlag then return nil,'BANK_FLAG_REQUIRES_REVIEW' end
 if A.LinkBankBusy(sk,tk) then return nil,'BUSY' end
 local p,err=A.PreviewFinanceChange('MERGE',{{bank=tk,net=tn+sn,gross=tg+sg},{bank=sk,net=0,gross=0,flag=false}})
 if p then p.merge={source=sk,target=tk} end;return p,err
end
function A.FinanceJournalRows(filter)
 local rows={};filter=A.Trim(filter):lower()
 for i=#b().events,1,-1 do
  local e=b().events[i]
  local text=table.concat({e.id or '',e.bank or '',e.actor or '',e.reason or '',e.kind or '',e.batch or '',e.undoOf or '',e.compensatedBy or ''},' ')
  if text:lower():find(filter,1,true)then rows[#rows+1]=e end
 end
 return rows
end
function A.Diagnostics()
 local rows={};local function add(code,id,detail)rows[#rows+1]={code=code,id=id,detail=detail}end
 local seen={}
 for _,e in ipairs(b().events) do if seen[e.id] then add('DUPLICATE_EVENT',e.id) end;seen[e.id]=true end
 seen={};for _,e in ipairs(b().loot) do if seen[e.id] then add('DUPLICATE_LOOT',e.id) end;seen[e.id]=true end
 for i=1,GetNumGuildMembers(true) do
  local name,_,_,_,_,_,_,raw=GetGuildRosterInfo(i);local r,err=A.ResolveBank(name)
  if not r and A.Trim(raw)~='' then add(err or 'UNKNOWN_BANK',name)
  elseif r then local _,held=A.AvailableDKP(r.bank,r.net);if held>math.max(0,r.net) then add('FUNDS_OVERHELD',r.bank) end;if r.net<0 then add('DEBT',r.bank,tostring(r.net)) end end
 end
 local f=A.FinanceState();for _,id in ipairs(f.order) do local op=f.operations[id];if op.state~='DONE' and op.state~='CANCELLED' then add(op.error or 'FINANCE_PENDING',id,op.bank) end end
 for _,s in pairs(b().raids or {}) do
  if s.roles and (not A.GetRoster()[A.Name(s.roles.rl)] or not A.GetRoster()[A.Name(s.roles.lm)]) then add('ROLE_OFFLINE',s.id) end
  for _,d in ipairs(s.drops) do if d.pending or d.custodyPending then add('DELIVERY_PENDING',d.id) end end
  for key,why in pairs(s.consumption and s.consumption.unknown or {})do add('CONSUMABLE_UNCERTAIN',key,why)end
  for key in pairs(s.bonusState and s.bonusState.unknownRoles or {})do add('ROLE_UNKNOWN',key)end
 end
 return {schema=1,version=A.version,at=time(),rows=rows}
end
function A.AdministrationTick()
 if not A.CanManageFinance() then return end
 local f=A.FinanceState()
 for _,batch in pairs(f.batches) do if batch.state~='DONE'and(A.CanWrite()or batch.kind=='MANUAL')then
  local done=#batch.rows==(batch.expectedCount or #batch.rows)
  for _,id in ipairs(batch.rows) do local op=f.operations[id];if not op or op.state~='DONE' then done=false end end
  local p=b().adminPreviews and b().adminPreviews[batch.id]
  if done and p and p.merge then
   if not p.merge.request then local req,err=A.RequestMain(p.merge.source,p.merge.target);if req then p.merge.request=req.id else done=false;batch.error=err end end
   if p.merge.request then local req,err=A.ApproveMain(p.merge.request,batch.reason);if not req then done=false;batch.error=err end end
  end
  if done then
   batch.state='DONE';batch.completed=time();batch.error=nil
   if not p or not p.import or p.import.done then for _,snap in ipairs(f.snapshots) do if snap.id==batch.snapshot then snap.pinned=nil end end end
  end
  if A.FinanceBatchSummary then
   local summary=A.FinanceBatchSummary(batch);local signature=summary.done..'/'..summary.failed
   if (done or summary.failed>0)and batch.summaryNotice~=signature then
    batch.summaryNotice=signature;A.Message(summary.text..' · '..batch.reason)
   end
  end
 end end
 for _,op in pairs(f.operations) do if op.state=='DONE' and op.undoOf then
  for _,e in ipairs(b().events) do if e.id==op.undoOf then e.compensatedBy=op.id end end
 end end
end
local timer=CreateFrame('Frame');local last=0
timer:SetScript('OnUpdate',function()if A.book and GetTime()-last>=1 then last=GetTime();A.AdministrationTick() end end)
