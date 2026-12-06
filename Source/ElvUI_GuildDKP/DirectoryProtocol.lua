local _,A=...
local staged,serial,requested={},0,0
local function current()local s=A.Active();return s and s.protocol==3 and s end
local function row(name,r)
 return {character=name,bank=r.bank,state=r.state,grmMain=r.grmMain,request=r.request,actor=r.actor,at=r.at,revision=r.revision}
end
local function send(kind,data,target)if not A.sim then A.Transmit(kind,data,target and 'WHISPER'or 'RAID',target)end end
function A.RequestDirectory(force)
 local s=current();if A.sim or not s or A.Name(s.roles.rl)==A.Name(A.Viewer())then return end
 if not force and GetTime()-requested<2 then return end;requested=GetTime();serial=serial+1
 staged={id=A.Name(A.Viewer())..':'..serial,session=s.id,epoch=s.roles.epoch,after=0,rows={}}
 send('DIRECTORY_REQUEST',{session=s.id,epoch=s.roles.epoch,id=staged.id,after=0},s.roles.rl)
end
local function page(s,d,target)
 local names={};for name in pairs(A.book.directory or {})do names[#names+1]=name end;table.sort(names)
 local after=d.revision and d.revision~=(A.book.directoryRevision or 0)and 0 or d.after
 local rows={};for i=after+1,math.min(after+8,#names)do rows[#rows+1]=row(names[i],A.book.directory[names[i]])end
 send('DIRECTORY_PAGE',{session=s.id,epoch=s.roles.epoch,id=d.id,after=after,revision=A.book.directoryRevision or 0,rows=rows,more=after+#rows<#names},target)
end
local function valid(r)
 return type(r)=='table'and A.CharacterName(r.character)and A.CharacterName(r.bank)and (r.state=='APPROVED'or r.state=='REMOVED')and
  (r.grmMain==nil or r.grmMain==false or A.CharacterName(r.grmMain))
end
function A.NotifyDirectoryChange(character)
 local s=current();local r=A.book and A.book.directory and A.book.directory[A.Name(character)]
 if not s or not r or A.Name(s.roles.rl)~=A.Name(A.Viewer())then return end
 send('DIRECTORY_UPDATE',{session=s.id,epoch=s.roles.epoch,revision=A.book.directoryRevision or 0,row=row(A.Name(character),r)})
end
local previous=A.HandleRoleProtocol
function A.HandleRoleProtocol(kind,d,channel,sender)
 if kind=='DIRECTORY_REQUEST'or kind=='DIRECTORY_PAGE'or kind=='DIRECTORY_UPDATE'then
  local s=current();if not s or type(d)~='table'or d.session~=s.id or d.epoch~=s.roles.epoch then return true end
  if kind=='DIRECTORY_REQUEST'then
   if channel=='WHISPER'and A.Name(A.Viewer())==A.Name(s.roles.rl)and A.GetRoster()[A.Name(sender)]and type(d.id)=='string'and #d.id<=96 and A.Number(d.after,0,100000)then page(s,d,sender)end
   return true
  end
  if not A.TrustedRolePeer(sender,'rl')or not A.Number(d.revision,0,1000000000)then return true end
  if kind=='DIRECTORY_UPDATE'then
   if channel~='RAID'or not valid(d.row)or d.revision<(A.book.directoryAuthorityRevision or 0)then return true end
   local r=A.Copy(d.row);r.character=nil;A.book.directory=A.book.directory or {};A.book.directory[A.Name(d.row.character)]=r
   A.book.directoryAuthorityRevision=d.revision;A.book.directoryRevision=math.max(A.book.directoryRevision or 0,d.revision)
   if A.InvalidateDKPView then A.InvalidateDKPView()end;return true
  end
  if channel~='WHISPER'or d.id~=staged.id or type(d.rows)~='table'or #d.rows>8 or not A.Number(d.after,0,100000)then return true end
  if d.after==0 then staged.rows={};staged.after=0;staged.revision=d.revision end
  if d.after~=staged.after or d.revision~=staged.revision then return true end
  for _,r in ipairs(d.rows)do if not valid(r)then return true end end
  for _,r in ipairs(d.rows)do local copy=A.Copy(r);copy.character=nil;staged.rows[A.Name(r.character)]=copy end
  staged.after=staged.after+#d.rows
  if d.more then send('DIRECTORY_REQUEST',{session=s.id,epoch=s.roles.epoch,id=staged.id,after=staged.after,revision=staged.revision},s.roles.rl)
  elseif d.revision>=(A.book.directoryAuthorityRevision or 0)then
   A.book.directory=staged.rows;A.book.directoryRevision=math.max(A.book.directoryRevision or 0,d.revision);A.book.directoryAuthorityRevision=d.revision;staged={}
   if A.InvalidateDKPView then A.InvalidateDKPView()end
  end
  return true
 end
 local handled=previous(kind,d,channel,sender)
 if kind=='RAID_SESSION'and current()then A.RequestDirectory(true)end
 return handled
end
