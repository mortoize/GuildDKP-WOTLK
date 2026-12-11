local _,A=...
local rewardKinds={BONUS=true,BOSS=true,RAID_BONUS=true,FINISH=true,CONSUMABLE=true,ROLE=true,REWARD=true}
local function integer(v) return A.Number(v,-1000000000,1000000000) end
local function store()
 local b=A.ActiveBook and A.ActiveBook() or A.book
 if not b then return end
 b.finance=b.finance or {operations={},order={},serial=0,batches={},snapshots={}}
 b.finance.operations=b.finance.operations or {};b.finance.order=b.finance.order or {};b.finance.batches=b.finance.batches or {};b.finance.snapshots=b.finance.snapshots or {}
 return b.finance,b
end
function A.FinanceState() return store() end
-- Session-only index: retain the complete financial journal in SavedVariables.
-- Historical entries are indexed once; subsequent work follows only pending
-- operations and completed deliveries still waiting for their announcement.
local pendingIndexes=setmetatable({},{__mode='k'})
function A.PendingFinanceOperations()
 local f=store();if not f then return {} end
 local index=pendingIndexes[f];local count=#f.order
 if not index or index.operations~=f.operations or index.order~=f.order or count<index.scanned or f.order[index.scanned]~=index.tail then
  index={operations=f.operations,order=f.order,scanned=0,ids={}};pendingIndexes[f]=index
 end
 local function needed(op)return op and(op.state~='DONE'and op.state~='CANCELLED'or op.state=='DONE'and op.delivery and not op.delivery.announced)end
 for i=index.scanned+1,count do local id=f.order[i];if needed(f.operations[id])then index.ids[#index.ids+1]=id end end
 index.scanned=count;index.tail=f.order[count]
 local write=1
 for read=1,#index.ids do local id=index.ids[read];if needed(f.operations[id])then index.ids[write]=id;write=write+1 end end
 for i=#index.ids,write,-1 do index.ids[i]=nil end
 return index.ids
end
-- Discover note-bearing references lazily, stopping at the first blocker.
-- Never cache a negative result until every row has actually been examined.
-- Lifecycle writers invalidate both RAM indexes; saved journals stay intact.
local dropIndexes,rewardIndexes=setmetatable({},{__mode='k'}),setmetatable({},{__mode='k'})
local nameOwner=A.Name
local nilBank={}
function A.InvalidateFinanceBlockers()
 dropIndexes,rewardIndexes=setmetatable({},{__mode='k'}),setmetatable({},{__mode='k'})
end
local function dropRows(s)return s.drops end
local function rewardRows(batch)return batch.rows or {} end
local function dropBank(d)
 local p=d.pending;if p and p.note then return true,A.Name(p.bank) end
end
local function rewardBank(r)
 if r.note and not r.done then return true,r.bank end
end
local function indexedBlocker(indexes,owner,root,bank,except,rows,classify)
 if not owner then return false end
 if A.Name~=nameOwner then
  -- Unknown normalization hooks retain a fresh read of their original input.
  indexes[owner]=nil
  for _,group in pairs(root or {})do for _,record in ipairs(rows(group))do
   local active,key=classify(record);if active and key==bank and record~=except then return true end
  end end
  return false
 end
 local index=indexes[owner]
 if not index or index.root~=root then
  local iter,state,key=pairs(root or {})
  index={root=root,banks={},groupIter=iter,groupState=state,groupKey=key};indexes[owner]=index
 end
 for _,record in ipairs(index.banks[bank==nil and nilBank or bank]or {})do
  local active,key=classify(record);if active and key==bank and record~=except then return true end
 end
 while not index.complete do
  if index.rowIter then
   local key,record=index.rowIter(index.rowState,index.rowKey)
   if key~=nil then
    -- Read/classify before advancing: a failed row remains the next row on
    -- retry, rather than turning a partial failed scan into a clean negative.
    local active,recordBank=classify(record)
    if active then
     local bucketKey=recordBank==nil and nilBank or recordBank
     local bucket=index.banks[bucketKey]or {};index.banks[bucketKey]=bucket;bucket[#bucket+1]=record
    end
    index.rowKey=key
    if active and recordBank==bank and record~=except then return true end
   else index.rowIter,index.rowState,index.rowKey=nil,nil,nil end
  else
   local key,group=index.groupIter(index.groupState,index.groupKey)
   if key==nil then index.complete=true
   else
    local iter,state,first=ipairs(rows(group))
    index.rowIter,index.rowState,index.rowKey=iter,state,first;index.groupKey=key
   end
  end
 end
 return false
end
local function storedDropBlocked(book,bank)
 return indexedBlocker(dropIndexes,book,book.raids,bank,nil,dropRows,dropBank)
end
local function activeRewardBlocked(s,bank,except)
 return indexedBlocker(rewardIndexes,s,s and s.rewardState and s.rewardState.batches,bank,except,rewardRows,rewardBank)
end
function A.FinancialBusy(bank,except)
 local f=store();bank=A.Name(bank)
 for _,id in ipairs(A.PendingFinanceOperations()) do
  local op=f.operations[id]
  if id~=except and op and op.bank==bank and op.state~='DONE' and op.state~='CANCELLED' then return true end
 end
 local s=A.Active and A.Active()
 for _,d in ipairs(s and s.drops or {}) do
  local n=d.pending and d.pending.note
  if n and A.Name(d.pending.bank or d.winner and d.winner.bank)==bank then return true end
 end
 return activeRewardBlocked(s,bank,except)
end
function A.WriteMoneyNote(bank,deltaN,deltaB,pending,options)
 options=options or {};bank=A.Name(bank)
 if not pending or not integer(deltaN) or not integer(deltaB) then return nil,'INVALID_AMOUNT' end
 if not(A.CanProcessMoney and A.CanProcessMoney(options)or not A.CanProcessMoney and A.CanWrite())or not A.OfficerEditable()then return nil,'NO_WRITE'end
 local row=A.OfficerRow(bank);if not row then return nil,'UNKNOWN_BANK' end
 local n=pending.note
 if n and row.raw==n.after then
  local net,gross=A.OfficerFields(row.raw)
  return net,nil,gross
 end
 if n then
  if row.raw~=n.before then return nil,'CONFLICT' end
  if time()-(n.sent or 0)<8 then return nil,'WAIT_ACK' end
 end
 if options.initialize and A.Trim(row.raw)==''then
  local candidate=A.ResolveManualBank(bank)
  if not candidate or not candidate.initialize or candidate.bank~=bank then return nil,'IDENTITY_CHANGED'end
 end
 -- Acknowledgements above stay idempotent. Every new send/retry rechecks the
 -- original character, rather than trusting a cached person or only a bank name.
 local character=pending.character or pending.target
 if character and not options.directBank and A.ResolveBank then
  local resolved,identityError=A.ResolveBank(character,true)
  local initializing=not resolved and options.initialize and identityError~='IDENTITY_CHANGED'
   and A.CharacterName(character)==bank and A.Trim(row.raw)==''
  if not initializing and (not resolved or resolved.bank~=bank)then return nil,'IDENTITY_CHANGED'end
 end
 local head,net,middle,gross,tail=row.raw:match('^(%s*[Nn]%s*:%s*)(%-?%d+)(%s+[Bb]%s*:%s*)(%-?%d+)(%s*[Gg]?%s*)$')
 if not net then
  if options.initialize and A.Trim(row.raw)=='' then head,net,middle,gross,tail='N:',0,' B:',0,''
  else return nil,'INVALID_NOTE' end
 end
 net,gross=tonumber(net),tonumber(gross)
 if gross<0 then return nil,'INVALID_GROSS' end
 if not n then
  local applied=deltaN
  if rewardKinds[options.kind] and deltaN>0 and (options.cap or 0)>0 then applied=math.min(deltaN,math.max(0,options.cap-net)) end
  local newN,newB=net+applied,gross+deltaB
  if not integer(newN) or not integer(newB) or newB<0 then return nil,'INVALID_AMOUNT' end
  if options.kind=='LOOT' then
   local available=A.AvailableDKP(bank,net,options.reservation)
   if deltaN>0 or -deltaN>available then return nil,'NO_FUNDS' end
  elseif newN<net and newN<0 and options.kind~='PENALTY' and not options.allowNegative then return nil,'NEGATIVE' end
  if options.bankFlag~=nil then tail=options.bankFlag and ' G' or '' end
  local after=head..newN..middle..newB..tail
  if #after>31 then return nil,'NOTE_TOO_LONG' end
  A.InvalidateFinanceBlockers()
  pending.note={before=row.raw,after=after,sent=0};n=pending.note
  pending.netDelta,pending.grossDelta,pending.beforeN,pending.beforeB,pending.afterN,pending.afterB=applied,deltaB,net,gross,newN,newB
 end
 local name,_,_,_,_,_,_,raw=GetGuildRosterInfo(row.index)
 if A.Name(name)~=bank or raw~=n.before then return nil,'CONFLICT' end
 if (n.attempts or 0)>=3 then return nil,'RETRY_REQUIRED' end
 n.attempts=(n.attempts or 0)+1
 n.sent=time()
 local ok=A.SubmitOfficerNote(row.index,bank,n.before,n.after)
 if not ok then n.sent=0;return nil,'WRITE_REJECTED' end
 if GuildRoster then GuildRoster() end
 row=A.OfficerRow(bank)
 if row and row.raw==n.after then return A.OfficerFields(row.raw),nil,pending.afterB end
 return nil,'WAIT_ACK'
end
local errors={
 IDENTITY_CHANGED={'A GRM-azonosság vagy DKP-bank megváltozott; ellenőrizd a bankkötést.','GRM identity or DKP bank changed; review the bank link.'},
 NO_AUTHORITY={'Ehhez a művelethez a kijelölt szerep szükséges.','This action requires the designated role.'},
 GM_REQUIRED={'Ehhez a művelethez GM és aktuális Officer Note írási jog szükséges.','This action requires the GM and current Officer Note write access.'},
 BUSY={'Előbb rendezd az érintett licitet, átadást vagy pénzügyi műveletet.','Resolve the related auction, delivery or finance operation first.'},
 FINANCE_RELEASE_REQUIRED={'Az előző RL előbb adja át a pénzügyi írói szerepet a lezárt raid után.','The previous RL must release finance authority after closing the raid.'},
 RAID_ACTIVE={'Előbb zárd le a futó raid megfelelő folyamatait.','Close the current raid workflows first.'},
 INVALID_ROLES={'Az RL és LM jelenlévő raidtag legyen; indítani a kijelölt RL tud.','RL and LM must be raid members; the designated RL starts the session.'},
 ROLE_GRANT_REQUIRED={'Raid controller jóváhagyása szükséges a kijelölt RL-hez.','A raid controller must approve the designated RL.'},
 WRONG_INSTANCE={'A kiválasztott sablon raidje vagy létszáma eltér az aktuális instance-től.','The template raid or size does not match the current instance.'},
 INVALID_AMOUNT={'Érvényes, megengedett tartományú egész DKP szükséges.','Enter integer DKP within the permitted range.'},
 INVALID_STAGES={'A lépcsők egyedi minimum darabszámot és nemnegatív egész DKP-t tartalmazzanak.','Thresholds need unique minimum counts and nonnegative integer DKP.'},
 INVALID_CONSUMABLE={'Válassz potion, elixir vagy flask itemet és érvényes lépcsőket.','Select a potion, elixir or flask with valid thresholds.'},
 MERGE_REQUIRED={'Meglévő numerikus banknál külön, ellenőrzött bankösszevonás szükséges.','An existing numeric bank requires a separate reviewed bank merge.'},
 RECEIPT_REQUIRED={'Előbb igazold a nyertesnek történő tényleges átadást.','Confirm physical delivery to the winner first.'},
 NO_CUSTODY={'A kijelölt példány nincs igazoltan az LM-nél.','The selected copy is not confirmed in LM custody.'},
 NO_RECIPIENT={'Nincs megerősített átvevő ehhez a példányhoz.','This copy has no confirmed recipient.'},
 AMBIGUOUS_COPY={'Több azonos item van: válaszd a pontos dropot a raidloot listából.','Multiple identical items exist: select the exact drop in the raid ledger.'},
 USE_ARCHIVED_DROP={'Válaszd a tárgy eredeti raidjét és pontos példányát a raidloot listából.','Select the original raid and exact copy in the raid ledger.'},
 WAIT_RL={'Az átadás igazolt; az RL könyvelési visszaigazolására várunk.','Delivery is confirmed; waiting for the RL finance acknowledgement.'},
 WAIT_FUNDING={'Az RL DKP-fedezetigazolására várunk; a tárgy átadása még nem indul.','Waiting for RL funding approval; item delivery has not started.'},
 RETRY_RL={'Az RL válaszára várunk. Ellenőrzés után újrapróbálható az elszámolás.','Waiting for RL. Review and retry settlement.'},
 RETRY_REQUIRED={'Az automatikus próbák elfogytak; ellenőrzött újrapróbálás szükséges.','Automatic retries are exhausted; a reviewed retry is required.'},
 IMPORT_SIZE={'A backup hiányos vagy meghaladja a 2 MiB-os korlátot.','The backup is incomplete or exceeds 2 MiB.'},
 INVALID_BACKUP={'A backup szerkezete vagy adatai hibásak.','The backup structure or data is invalid.'},
 UNSUPPORTED_SCHEMA={'Válaszd ki a backup megfelelő formátumát és támogatott verzióját.','Select the correct backup format and a supported version.'},
 WRONG_GUILD={'A backup másik realm/guild adatait tartalmazza.','The backup belongs to another realm/guild.'},
 INVALID_LINK={'Hibás, körkörös vagy bankkal ütköző kapcsolat van a backupban.','The backup contains an invalid, circular or conflicting bank link.'},
 INVALID_BALANCE={'Hibás vagy ismétlődő bankegyenleg van a backupban.','The backup contains an invalid or duplicate bank balance.'},
 ALREADY_COMPENSATED={'Az eredeti esemény már kompenzált.','The original event has already been compensated.'},
 EMPTY={'Nincs feldolgozható kijelölt tétel.','No selected entries can be processed.'},
 INVALID_OPERATION={'Ez a művelet ebben az állapotban nem végezhető el.','This action is not available in the current state.'},
 NO_WRITE={'Az RL-nek aktuális Officer Note írási jog szükséges.','The RL needs current Officer Note write access.'},
 CONFLICT={'Officer note ütközés. Ellenőrzés szükséges.','Officer note conflict. Review is required.'},
 WAIT_ACK={'Officer Note visszaigazolására vár.','Waiting for Officer Note acknowledgement.'},
 NO_FUNDS={'Nincs elég elkölthető DKP.','Insufficient available DKP.'},
 NEGATIVE={'Ez a művelet nem hozhat létre DKP-tartozást.','This operation cannot create DKP debt.'},
}
function A.FinanceError(code)
 local m=errors[code];return m and A.Text(m[1],m[2]) or A.BankError(code)
end
function A.CreateFinanceSnapshot(label)
 local f=store();if not f then return end
 f.snapshotSerial=(f.snapshotSerial or 0)+1
 local snap={id='SNAP:'..time()..':'..f.snapshotSerial,at=time(),label=label,banks={},directory=A.Copy(A.ActiveBook().directory or {}),schema=1,
  operations=A.Copy(f.order),pendingLoot={}}
 for _,s in pairs(A.ActiveBook().raids or {}) do for _,d in ipairs(s.drops) do if d.pending or d.custody or d.custodyPending then snap.pendingLoot[#snap.pendingLoot+1]={raid=s.id,drop=d.id} end end end
 local view=A.GuildDKPSnapshot and A.GuildDKPSnapshot(true)
 for bank,row in pairs(view and view.banks or {}) do
  local note=A.OfficerRow(bank)
  snap.banks[bank]={net=row.net,gross=row.gross,flag=note and note.raw:match('[Gg]%s*$')~=nil}
 end
 if A.sim and A.FinanceTargets then snap.banks={};for _,r in ipairs(A.FinanceTargets()) do snap.banks[r.bank]={net=r.net,gross=r.gross,flag=r.flag} end end
 table.insert(f.snapshots,1,snap)
 for i=#f.snapshots,4,-1 do if not f.snapshots[i].pinned then table.remove(f.snapshots,i) end end
 return snap
end
function A.QueueMoney(kind,character,deltaN,deltaB,reason,options)
 options=options or {}
 if not A.CanWrite()and not(options.manualFinance and kind=='MANUAL'and A.CanManageFinance(kind))then return nil,'NO_WRITE'end
 local why,err=A.RequiredReason(reason);if not why then return nil,err end
 if not integer(deltaN) or not integer(deltaB) then return nil,'INVALID_AMOUNT' end
 local r,resolveError=A.ResolveBank(character,true)
 if options.directBank and options.expected then
  local key=A.CharacterName(character);local row=key and A.OfficerRow(key);local n,g
  if row then n,g=A.OfficerFields(row.raw) end
  if n~=nil and g and g>=0 and row.raw==options.expected then r={bank=key,net=n,gross=g}
  elseif row and row.raw==options.expected and options.initialize and A.Trim(row.raw)==''then
   local candidate=A.ResolveManualBank(character);if not candidate or not candidate.initialize or candidate.bank~=key then return nil,'CONFLICT'end;r=candidate
  else return nil,'CONFLICT'end
 end
 if not r and options.initialize and resolveError~='IDENTITY_CHANGED' then
  local key=A.CharacterName(character);local row=key and A.OfficerRow(key)
  if row and A.Trim(row.raw)=='' then r={bank=key,net=0,gross=0} end
 end
 if not r then return nil,resolveError end
 if options.requiredBank and r.bank~=A.Name(options.requiredBank)then return nil,'IDENTITY_CHANGED'end
 local f=store();if not f then return nil,'UNKNOWN_BANK' end
 if options.id and f.operations[options.id] then return f.operations[options.id] end
 f.serial=(f.serial or 0)+1
 local id=options.id or ('FIN:'..A.Name(A.Viewer())..':'..time()..':'..f.serial)
 local p=A.Prefs();local cap=A.NetCap and A.NetCap() or math.max(0,tonumber(p.netCap) or 0)
 local op={id=id,bank=r.bank,character=A.Name(character),kind=kind,requestedN=deltaN,requestedB=deltaB,
  reason=why,actor=A.Viewer(),created=time(),state='QUEUED',cap=cap,allowNegative=options.allowNegative,
  initialize=options.initialize,bankFlag=options.bankFlag,batch=options.batch,undoOf=options.undoOf,reservation=options.reservation,
  requiredBank=options.requiredBank,directBank=options.directBank,manualFinance=options.manualFinance==true,
  expected=options.expected,metadata=A.Copy(options.metadata)}
 f.operations[id]=op;f.order[#f.order+1]=id
 return op
end
function A.FinanceTick()
 local f,b=store();if not f or not(A.CanManageFinance and A.CanManageFinance()or not A.CanManageFinance and A.CanWrite())then return end
 local first={}
 for _,id in ipairs(A.PendingFinanceOperations()) do
  local op=f.operations[id]
  if op and op.state~='DONE' and op.state~='CANCELLED' and not first[op.bank] then
   first[op.bank]=true
   if op.state~='CONFLICT'and(A.CanProcessMoney and A.CanProcessMoney(op)or not A.CanProcessMoney and A.CanWrite())then
   local s=A.Active()
   if storedDropBlocked(b,op.bank) or activeRewardBlocked(s,op.bank)then return end
   if op.expected and not op.note then
    local row=A.OfficerRow(op.bank)
    if not row or row.raw~=op.expected then op.state='CONFLICT';op.error='CONFLICT';return end
   end
   if op.requiredBank and not op.note then local resolved=A.ResolveBank(op.character,true);if not resolved or resolved.bank~=op.bank then op.state='CONFLICT';op.error='IDENTITY_CHANGED';return end end
   local net,err,gross
   if A.sim then
    local old=b.balance[op.bank] or 0;local oldB=b.gross and b.gross[op.bank] or old
    local applied=op.requestedN
    if rewardKinds[op.kind] and applied>0 and op.cap>0 then applied=math.min(applied,math.max(0,op.cap-old)) end
    net,gross=old+applied,oldB+op.requestedB
    if gross<0 then op.state='CONFLICT';op.error='INVALID_GROSS';return end
    op.netDelta,op.grossDelta,op.beforeN,op.beforeB,op.afterN,op.afterB=applied,op.requestedB,old,oldB,net,gross
    b.balance[op.bank]=net;b.gross=b.gross or {};b.gross[op.bank]=gross
   else net,err,gross=A.WriteMoneyNote(op.bank,op.requestedN,op.requestedB,op,op) end
   if net==nil then op.error=err;op.state=err=='WAIT_ACK' and 'SENT' or 'CONFLICT';return end
   if not b.seen[id] then
    local entry=A.Adjust(b,id,op.bank,op.netDelta or op.requestedN,op.reason,op.actor,time(),{
     kind=op.kind,grossDelta=op.grossDelta or op.requestedB,batch=op.batch,undoOf=op.undoOf,
     beforeN=op.beforeN,beforeB=op.beforeB,afterN=net,afterB=gross,metadata=op.metadata,
     raid=op.metadata and op.metadata.raid,loot=op.kind=='LOOT' and op.metadata and op.metadata.drop and op.metadata.drop..':AWARD' or nil,
    },net)
    if not entry then op.state='CONFLICT';op.error='JOURNAL';return end
   end
   op.state='DONE';op.completed=time();op.error=nil
   if op.undoOf and f.operations[op.undoOf] then f.operations[op.undoOf].compensatedBy=id end
   if op.reservation and b.fundReservations and b.fundReservations[op.reservation] then b.fundReservations[op.reservation].state='ACCOUNTED' end
   if A.InvalidateDKPView then A.InvalidateDKPView() end
   if A.BroadcastPersonal then A.BroadcastPersonal(op.bank) elseif A.PublishFinanceSnapshot then A.PublishFinanceSnapshot() end
   return op
   end
  end
 end
end
function A.ManualAdjustment(characters,amount,reason)
 if not integer(amount) or amount==0 then return nil,'INVALID_AMOUNT' end
 local why,err=A.RequiredReason(reason);if not why then return nil,err end
 if not A.CanWrite() then return nil,'NO_WRITE' end
 local targets,seen={},{}
 for _,name in ipairs(characters or {}) do
  local r,e=A.ResolveBank(name,true);if not r then return nil,e end
  if not seen[r.bank] then seen[r.bank]=true;r.identityCharacter=name;targets[#targets+1]=r end
 end
 if #targets==0 then return nil,'EMPTY' end
 local f=store();A.CreateFinanceSnapshot(why)
 local batch='MANUAL:'..time()..':'..(f.serial or 0);local result={}
 for _,r in ipairs(targets) do result[#result+1]=A.QueueMoney(amount>0 and 'BONUS' or 'PENALTY',r.identityCharacter,amount,amount>0 and amount or 0,why,{batch=batch,requiredBank=r.bank}) end
 return result,batch
end
function A.DecayPreview(percent,minimum)
 percent=tonumber(percent);minimum=tonumber(minimum)
 if not percent or percent<=0 or percent>100 or not A.Number(minimum,0) then return nil,'INVALID_AMOUNT' end
 local rows={};local view=A.GuildDKPSnapshot(true)
 for _,r in ipairs(view.rows) do
  if r.net>0 and r.net>=minimum then
   local row=A.OfficerRow(r.bank)
   local value=math.floor(r.net*(1-percent/100)+0.5)
   rows[#rows+1]={bank=r.bank,old=r.net,new=value,gross=r.gross,delta=value-r.net,expected=row and row.raw}
  end
 end
 local f=store();f.previewSerial=(f.previewSerial or 0)+1
 return {id='DECAY:'..A.Name(A.Viewer())..':'..time()..':'..f.previewSerial,rows=rows,percent=percent,minimum=minimum,created=time()}
end
function A.ApplyDecay(preview,reason)
 local why,err=A.RequiredReason(reason);if not why then return nil,err end
 if not A.CanWrite() or not preview or not preview.rows then return nil,'NO_WRITE' end
 if preview.applied then return preview.applied end
 for _,r in ipairs(preview.rows) do
  local row=A.OfficerRow(r.bank)
  if not row or row.raw~=r.expected or A.FinancialBusy(r.bank) then return nil,'CONFLICT' end
 end
 A.CreateFinanceSnapshot(why);local result={};preview.applied=result
 for _,r in ipairs(preview.rows) do
  if r.delta~=0 then result[#result+1]=A.QueueMoney('DECAY',r.bank,r.delta,0,why,{id=preview.id..':'..r.bank,expected=r.expected,batch=preview.id}) end
 end
 return result
end
function A.CompensateMoney(id,reason)
 local f=store();local op=f and f.operations[id]
 if not op or op.state~='DONE' or op.compensatedBy then return nil,'INVALID_OPERATION' end
 return A.QueueMoney('COMPENSATE',op.bank,-op.netDelta,-op.grossDelta,reason,{id=id..':UNDO',undoOf=id,allowNegative=true,batch=op.batch and op.batch..':UNDO'})
end
function A.OfficerCredit(bank,amount,pending)
 if not A.Number(amount,1) then return nil,'INVALID_AMOUNT' end
 local f=store()
 if storedDropBlocked(A.ActiveBook(),A.Name(bank))then return nil,A.Text('Átadás könyvelésére vár.','Waiting for delivery accounting.')end
 for _,id in ipairs(A.PendingFinanceOperations()) do local op=f.operations[id];if op and op.bank==bank and op.state~='DONE' and op.state~='CANCELLED' then return nil,'WAIT_FINANCE' end end
 local n,err,g=A.WriteMoneyNote(bank,amount,amount,pending,{kind='REWARD',cap=pending.cap or (A.NetCap and A.NetCap() or A.Prefs().netCap) or 0})
 return n,err and A.FinanceError(err),g
end
function A.OfficerDebit(bank,cost,pending)
 if not A.Number(cost,0) then return nil,'INVALID_AMOUNT' end
 if cost==0 then return A.BankBalance(bank) end
 local f=store()
 for _,id in ipairs(A.PendingFinanceOperations()) do local op=f.operations[id];if op and op.bank==bank and op.state~='DONE' and op.state~='CANCELLED' then return nil,'WAIT_FINANCE' end end
 local n,err,g=A.WriteMoneyNote(bank,-cost,0,pending,{kind='LOOT',reservation=pending.reservation})
 return n,err and A.FinanceError(err),g
end
