local _,A=...
local function book()
 local b=A.ActiveBook and A.ActiveBook() or A.book
 if b then b.directory=b.directory or {};b.directoryRevision=b.directoryRevision or 0 end
 return b
end
function A.PersonMain(character,fresh)
 local row=A.OfficerRow(character)
 local name=row and row.name or character
 if A.CharacterIdentity then
  local identity,supported=A.CharacterIdentity(name)
  if supported then
   if identity and identity.mainKey then return A.Name(tostring(identity.mainKey):match(':([^:]+)$')or identity.mainKey),'CONFIRMED' end
   return nil,'MISSING'
  end
 end
 local ok,p=pcall(A.Person,name,fresh)
 if not ok or not p or not p.mainKey then return nil,GRM335_API and 'MISSING'or 'UNAVAILABLE' end
 for _,c in ipairs(p.characters or {}) do
  if c.key==p.mainKey and c.record and c.record.name then return A.Name(c.record.name) end
 end
 return A.Name(tostring(p.mainKey):match(':([^:]+)$') or p.mainKey)
end
local function resolve(character,freshIdentity,officerRow,personMain,allowEmpty)
 local key=A.sim and A.Name(character) or A.CharacterName(character)
 if not key then return nil,'INVALID_NAME' end
 if not A.sim and A.TrustedBalance and not A.OfficerEditable() then
  local trusted=A.TrustedBalance(character);if trusted then return trusted end
 end
 local b=book()
 if A.sim then
  local bank=b and b.banks[key] or key
  local n=b and b.balance[bank]
  return n~=nil and {bank=bank,character=key,net=n,gross=b.gross and b.gross[bank] or n,source='SIM'} or nil,'UNKNOWN'
 end
 local seen={};local current=key;local source='NOTE';local firstBinding
 for _=1,20 do
  if seen[current] then return nil,'CYCLE' end
  seen[current]=true
  local approved=b and b.directory[current]
  local grm,identityState=personMain(current,freshIdentity)
  if approved and approved.state=='APPROVED' then
   firstBinding=firstBinding or approved
   if approved.grmMain~=nil and (grm and grm~=approved.grmMain or approved.grmMain and identityState=='MISSING') then return nil,'IDENTITY_CHANGED' end
   local bank=A.CharacterName(approved.bank)
   local row=bank and officerRow(bank)
   local n,g
   if row then n,g=A.OfficerFields(row.raw) end
   if n~=nil and g~=nil and g>=0 then return {bank=bank,character=key,net=n,gross=g,row=row,source='APPROVED',binding=firstBinding} end
   if not row then return nil,'UNKNOWN_BANK'end
   current=bank;source='APPROVED'
  elseif grm and grm~='' and grm~=current then current=grm;if not firstBinding then source='GRM'end
  else
   local row=officerRow(current)
   if not row then return nil,'UNLINKED' end
   local n,g=A.OfficerFields(row.raw)
   if n~=nil then
    if g==nil or g<0 then return nil,'INVALID_GROSS' end
    return {bank=current,character=key,net=n,gross=g,row=row,source=source,binding=firstBinding}
   end
   local raw=A.Trim(row.raw)
   if allowEmpty and raw==''and(not grm or grm==current)and A.OfficerEditable()then
    local ok,readable=pcall(CanViewOfficerNote)
    if not ok or not(readable==true or readable==1)then return nil,'UNKNOWN'end
    return {bank=current,character=key,net=0,gross=0,row=row,source='MANUAL_INIT',initialize=true}
   end
   local alias=raw:match('^[Mm][Aa][Ii][Nn]%s*:%s*(.+)$') or raw:match('^[Aa][Ll][Tt]%s*:%s*(.+)$') or raw
   local nextKey=A.CharacterName(alias)
   if not nextKey then return nil,raw=='' and 'UNKNOWN' or 'INVALID_NOTE' end
   current=nextKey
  end
 end
 return nil,'DEPTH'
end
function A.ResolveBank(character,freshIdentity)
 return resolve(character,freshIdentity,A.OfficerRow,A.PersonMain)
end
function A.ResolveManualBank(character)
 -- An explicitly selected guild character with an empty readable note can
 -- start its first bank. No pre-existing GRM main/alt link is required; any
 -- known main/directory link above is still followed, never overwritten.
 -- Auctions and ordinary balance reads continue to report unknown.
 return resolve(character,true,A.OfficerRow,A.PersonMain,true)
end
function A.BankViewResolver(index)
 -- A display snapshot reads the guild roster once. Financial callers above
 -- always use fresh OfficerRow/PersonMain checks and never this index.
 local known,mains,states={},{},{}
 local function main(character)
  local key=A.Name(character)
  if not known[key]then
   known[key]=true
   local identity,supported=A.CharacterIdentity(index[key]and index[key].name or character)
   local value=identity and identity.mainKey
   if not supported then value=A.PersonNames(index[key]and index[key].name or character).main end
   if value then mains[key]=A.Name(tostring(value):match(':([^:]+)$')or value);states[key]='CONFIRMED'
   else states[key]=supported and 'MISSING'or 'UNAVAILABLE'end
  end
  return mains[key],states[key]
 end
 return function(character,allowEmpty)return resolve(character,false,function(key)return index[A.Name(key)]end,main,allowEmpty)end,mains
end
function A.OfficerBalance(character)
 local r,err=A.ResolveBank(character)
 if r then return r.net,r.bank,r.gross end
 return nil,nil,nil,err
end
function A.BankError(code)
 local messages={
  INVALID_NAME={'Érvénytelen karakternév.','Invalid character name.'},
  CYCLE={'Körkörös main-alt kapcsolat.','Circular main-alt link.'},
  DEPTH={'Túl mély main-alt kapcsolat.','Main-alt link chain is too deep.'},
  IDENTITY_CHANGED={'A GRM-main megváltozott; a DKP-bankkötés ellenőrzésre vár.','GRM main changed; review the DKP bank link.'},
  UNLINKED={'A karakter nincs guildes DKP-bankhoz kötve.','The character is not linked to a guild DKP bank.'},
 }
 local m=messages[code] or {'A DKP-bank officer note-ja nem olvasható vagy nem érvényes.','The DKP bank officer note is unreadable or invalid.'}
 return A.Text(m[1],m[2],true)
end
function A.AvailableDKP(bank,net,except)
 if net==nil then net=A.BankBalance and A.BankBalance(bank) end
 if net==nil then return nil end
 local held=0;local b=book()
 for id,hold in pairs(b and b.fundReservations or {}) do
  if id~=except and hold.bank==A.Name(bank) and hold.state=='HELD' then held=held+(hold.cost or 0) end
 end
 return math.max(0,net-held),held
end
function A.SpendableBidderBalance(s,request)
 local net,bank,spent=A.BidderBalance(s,request)
 if not s or s.protocol~=3 or net==nil then return net,bank,spent end
 local available=A.AvailableDKP(bank,net,s.round and s.round.drop)
 local trusted=A.TrustedBalance and A.TrustedBalance(A.Viewer())
 if trusted and trusted.available then available=math.min(available,trusted.available) end
 return available,bank,spent
end
