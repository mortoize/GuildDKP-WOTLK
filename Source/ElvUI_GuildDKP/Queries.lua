local _,A=...
local served={}
local function data()
 local b=A.ActiveBook();if not b then return end
 b.linkRequests=b.linkRequests or {};b.linkHistory=b.linkHistory or {};b.directory=b.directory or {};b.directoryRevision=b.directoryRevision or 0
 return b
end
local function display(key) local row=A.OfficerRow(key);return row and row.name or key end
function A.QueryReply(target,message)
 if A.sim then A.sim.queryReply=message;return end
 if target and target~='' and message then SendChatMessage(message,'WHISPER',nil,target) end
end
function A.ParseQuery(message)
 local command,arg=A.Trim(message):match('^(%S+)%s*(.-)$')
 command=command and command:lower()
 if command~='?dkp' and command~='?main' then return end
 return command,arg
end
function A.RequestMain(character,target)
 local b=data();if not b or not A.CanWrite() then return nil,'NO_WRITE' end
 local alt=A.CharacterName(character);local requested=A.CharacterName(target)
 if not alt or not requested then return nil,'INVALID_NAME' end
 local resolved,err=A.ResolveBank(target);if not resolved then return nil,err end
 if alt==resolved.bank then return nil,'CYCLE' end
 for _,req in pairs(b.linkRequests) do
  if req.character==alt and req.state=='WRITING' then if req.bank==resolved.bank then return req,nil,true else return nil,'BUSY' end end
  if req.character==alt and req.state=='PENDING' then
   if req.bank==resolved.bank then return req,nil,true end
   req.state='SUPERSEDED';req.updated=time()
  end
 end
 b.directoryRevision=b.directoryRevision+1
 local id='LINK:'..A.Name(A.Viewer())..':'..time()..':'..b.directoryRevision
 local req={id=id,character=alt,requested=requested,bank=resolved.bank,state='PENDING',created=time(),grmMain=A.PersonMain(alt) or false}
 b.linkRequests[id]=req;return req
end
function A.LinkBankBusy(character,bank)
 local b=data();if not b then return true end
 if A.FinancialBusy(bank) or A.FinancialBusy(character) then return true end
 for _,hold in pairs(b.fundReservations or {}) do
  if hold.state=='HELD' and (hold.bank==bank or hold.bank==character) then return true end
 end
 local s=A.Active();local round=s and s.round
 if s and s.protocol==3 and not s.rewardsClosed then
  local resolved=A.ResolveBank(character);local previous=resolved and resolved.bank or b.directory[character]and b.directory[character].bank or character
  for key,row in pairs(s.consumption and s.consumption.players or {}) do if key==character or row.bank==previous then return true end end
  if s.bonusState and s.bonusState.roles and s.bonusState.roles[previous]and next(s.bonusState.roles[previous])then return true end
 end
 if round and round.phase~='CANCELLED' then
  for k,bid in pairs(round.bids or {}) do if k==bank or k==character or A.Name(bid.character)==character then return true end end
 end
 for _,drop in ipairs(s and s.drops or {}) do
  if drop.pending and (A.Name(drop.pending.target)==character or drop.pending.bank==bank or drop.pending.bank==character) then return true end
 end
 for _,raid in pairs(b.raids or {}) do
  for _,drop in ipairs(raid.drops)do
   if drop.pending and (A.Name(drop.pending.target)==character or drop.pending.bank==bank or drop.pending.bank==character)then return true end
  end
 end
end
function A.PendingIdentityWork()
 local b=data();for _,r in pairs(b and b.linkRequests or {})do if r.state=='PENDING'or r.state=='WRITING'then return true end end
 for _,r in pairs(b and b.directory or {})do if r.unlinkNote and r.state~='REMOVED'then return true end end
end
local function commit(req,b)
 b.directoryRevision=b.directoryRevision+1
 b.directory[req.character]={bank=req.bank,state='APPROVED',revision=b.directoryRevision,actor=A.Viewer(),at=time(),grmMain=req.grmMain,request=req.id}
 req.state='APPROVED';req.actor=A.Viewer();req.completed=time();req.error=nil
 b.linkHistory[#b.linkHistory+1]={id=req.id,character=req.character,bank=req.bank,state='APPROVED',reason=req.reason,actor=req.actor,at=time(),revision=b.directoryRevision}
 if A.InvalidateDKPView then A.InvalidateDKPView() end
 if A.NotifyDirectoryChange then A.NotifyDirectoryChange(req.character)end
 if A.WhisperMainOutcome then A.WhisperMainOutcome(req,true) end
end
function A.ApproveMain(id,reason)
 local b=data();local req=b and b.linkRequests[id]
 if not A.CanWrite() or not req then return nil,'NO_WRITE' end
 if req.state=='APPROVED' then return req end
 if req.state~='PENDING' and req.state~='WRITING' then return nil,'INVALID_OPERATION' end
 local why,err=A.RequiredReason(reason);if not why then return nil,err end
 local currentMain,identityState=A.PersonMain(req.character,true)
 if req.grmMain~=nil and (currentMain and currentMain~=req.grmMain or req.grmMain and identityState=='MISSING') then return nil,'IDENTITY_CHANGED' end
 if A.LinkBankBusy(req.character,req.bank) then return nil,'BUSY' end
 local target=A.OfficerRow(req.bank)
 local n=target and A.OfficerFields(target.raw)
 if n==nil then return nil,'UNKNOWN_BANK' end
 local alt=A.OfficerRow(req.character)
 if alt then
  local old=A.Trim(alt.raw);local net,gross=A.OfficerFields(old)
  if net~=nil and (net~=0 or gross~=0 or old:match('[Gg]%s*$')) then return nil,'MERGE_REQUIRED' end
  if old~='' and net==nil and not A.CharacterName(old) and not old:match('^[Mm][Aa][Ii][Nn]%s*:') and not old:match('^[Aa][Ll][Tt]%s*:') then return nil,'INVALID_NOTE' end
  local expected=req.note
  if expected and alt.raw~=expected.before and alt.raw~=expected.after then return nil,'CONFLICT' end
  if not expected then req.note={before=alt.raw,after=display(req.bank)};expected=req.note end
  if alt.raw~=expected.after then
   local name,_,_,_,_,_,_,raw=GetGuildRosterInfo(alt.index)
   if A.Name(name)~=req.character or raw~=expected.before or not A.OfficerEditable() then return nil,'CONFLICT' end
   if expected.sent and time()-expected.sent<8 then return nil,'WAIT_ACK' end
   if (expected.attempts or 0)>=3 then return nil,'RETRY_REQUIRED' end
   expected.attempts=(expected.attempts or 0)+1
   expected.sent=time();req.state='WRITING';req.reason=why
   local ok=A.SubmitOfficerNote(alt.index,req.character,expected.before,expected.after)
   if not ok then return nil,'WRITE_REJECTED' end
   if GuildRoster then GuildRoster() end
   alt=A.OfficerRow(req.character)
   if not alt or alt.raw~=expected.after then return nil,'WAIT_ACK' end
  end
 end
 req.reason=why;commit(req,b);return req
end
function A.RejectMain(id,reason)
 local b=data();local req=b and b.linkRequests[id]
 if not A.CanWrite() or not req or req.state~='PENDING' then return nil,'NO_WRITE' end
 local why,err=A.RequiredReason(reason);if not why then return nil,err end
 req.state='REJECTED';req.reason=why;req.actor=A.Viewer();req.completed=time()
 b.directoryRevision=b.directoryRevision+1
 b.linkHistory[#b.linkHistory+1]={id=id,character=req.character,bank=req.bank,state='REJECTED',reason=why,actor=req.actor,at=time(),revision=b.directoryRevision}
 if A.WhisperMainOutcome then A.WhisperMainOutcome(req,false) end
 return req
end
function A.RemoveBankLink(character,reason)
 local b=data();local key=A.CharacterName(character);local binding=b and key and b.directory[key]
 if not binding or not A.CanWrite() then return nil,'NO_WRITE' end
 if binding.state=='REMOVED' then return true end
 if A.LinkBankBusy(key,binding.bank) then return nil,'BUSY' end
 local why,err=A.RequiredReason(reason);if not why then return nil,err end
 local row=A.OfficerRow(key)
 if row then
  local n=A.OfficerFields(row.raw);if n~=nil then return nil,'MERGE_REQUIRED' end
  local expected=binding.unlinkNote
  if not expected then
   local raw=A.Trim(row.raw);local alias=raw:match('^[Mm][Aa][Ii][Nn]%s*:%s*(.+)$') or raw:match('^[Aa][Ll][Tt]%s*:%s*(.+)$') or raw
   if A.CharacterName(alias)~=binding.bank then return nil,'CONFLICT' end
   expected={before=row.raw,after=''};binding.unlinkNote=expected
  end
  if row.raw~=expected.after then
   if row.raw~=expected.before then return nil,'CONFLICT' end
   if expected.sent and time()-expected.sent<8 then return nil,'WAIT_ACK' end
   if (expected.attempts or 0)>=3 then return nil,'RETRY_REQUIRED' end
   local name,_,_,_,_,_,_,raw=GetGuildRosterInfo(row.index)
   if A.Name(name)~=key or raw~=expected.before or not A.OfficerEditable() then return nil,'CONFLICT' end
   expected.sent=time();expected.attempts=(expected.attempts or 0)+1
   if not A.SubmitOfficerNote(row.index,key,expected.before,expected.after) then return nil,'WRITE_REJECTED' end
   if GuildRoster then GuildRoster() end
   row=A.OfficerRow(key);if not row or row.raw~=expected.after then return nil,'WAIT_ACK' end
  end
 end
 b.directoryRevision=b.directoryRevision+1
 binding.state='REMOVED';binding.revision=b.directoryRevision;binding.reason=why;binding.actor=A.Viewer();binding.at=time()
 b.linkHistory[#b.linkHistory+1]=A.Copy(binding)
 if A.NotifyDirectoryChange then A.NotifyDirectoryChange(key)end
 if A.InvalidateDKPView then A.InvalidateDKPView() end
 return true
end
function A.HandleQuery(event,message,sender,canonical)
 local command,arg=A.ParseQuery(message);if not command then return false end
 if A.sim or event~='CHAT_MSG_WHISPER' and event~='CHAT_MSG_GUILD' then return true end
 if command=='?main' and event=='CHAT_MSG_WHISPER' and canonical~=true then
  if A.whisper then A.whisper:Notice(sender,table.concat(A.whisper:Clarification(arg,A.whisper:Context(sender)),' '))
  else A.QueryReply(sender,'Whisper update requires a full client restart. Main/alt: ?grm main MainName | DKP-bank: ?dkp link MainName.') end
  return true
 end
 local key=A.CharacterName(sender)
 if not key then return true end
 if event=='CHAT_MSG_GUILD' and (not A.Authority() or A.Name(A.Authority())~=A.Name(A.Viewer())) then return true end
 if GetTime()-(served[key] or -100)<5 then return true,'COOLDOWN' end
 served[key]=GetTime()
 if command=='?dkp' then
  local target=arg~='' and A.CharacterName(arg) or key
  local r,err
  if target then r,err=A.ResolveBank(target) end
  if r then
   local message='Main/DKP bank: '..display(r.bank)..A.Text(', Nettó: ',', Net: ',true)..r.net..A.Text(', Bruttó: ',', Gross: ',true)..r.gross
   A.QueryReply(sender,message)
  else A.QueryReply(sender,A.Text('Nem található DKP egyenleg: ','DKP balance not found: ',true)..A.BankError(err or 'INVALID_NAME')) end
 elseif arg=='' then
  local r,err=A.ResolveBank(key)
  A.QueryReply(sender,r and (display(key)..' -> '..display(r.bank)) or A.BankError(err))
 else
  local req,err,existing=A.RequestMain(key,arg)
  if req and event=='CHAT_MSG_WHISPER' and canonical==true then req.whisperNotify=sender end
  if req then A.QueryReply(sender,existing and A.Text('Ez a DKP-bankkérelmed már jóváhagyásra vagy írás-visszaigazolásra vár. Nem indult új kérelem.','This DKP-bank request is already awaiting approval or write acknowledgement. No new request was created.',true) or
   A.Text('DKP-bank: ','DKP bank: ',true)..display(key)..' -> '..display(req.bank)..A.Text(' kapcsolási kérelme jóváhagyásra vár.',' link request is awaiting approval.',true))
  else A.QueryReply(sender,err=='NO_WRITE' and A.Text('Mainkötési kérelmet az RL-nek küldj, aki írhat Officer Note-ot.','Send link requests to the RL who can edit Officer Notes.',true) or A.BankError(err)) end
 end
 return true
end
function A.SendMainReminder()
 if not A.CanWrite() then return nil,'NO_WRITE' end
 local message=A.Text('Ellenőrizd a DKP-bankkötésed: ?dkp. Kérelem: ?dkp link Mainnév. Súgó: ?help dkp.','Check your DKP bank: ?dkp. Link request: ?dkp link MainName. Help: ?help dkp.',true)
 if A.AnnounceLM then A.AnnounceLM(message) end
 local seen={}
 for _,r in pairs(A.GetRoster()) do
  local key=A.Name(r.name)
  if not seen[key] and not A.ResolveBank(r.name) then seen[key]=true;A.QueryReply(r.name,message) end
 end
 return true
end
