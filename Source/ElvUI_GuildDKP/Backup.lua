local _,A=...
local header='MORTGDKP-BACKUP\t1\n'
local function safeTree(value,depth,state)
 state=state or {nodes=0,seen={}};depth=depth or 0;state.nodes=state.nodes+1
 if depth>16 or state.nodes>150000 then return false end
 local kind=type(value)
 if kind=='nil' or kind=='boolean' then return true end
 if kind=='number' then return value==value and value~=math.huge and value~=-math.huge end
 if kind=='string' then return #value<=2048 and not value:find('%z') end
 if kind~='table' or state.seen[value] then return false end
 state.seen[value]=true
 for k,v in pairs(value) do if type(k)~='string' and type(k)~='number' or not safeTree(k,depth+1,state) or not safeTree(v,depth+1,state) then return false end end
 state.seen[value]=nil;return true
end
function A.ExportGuildFinance()
 local data={schema=1,guild=A.key,at=time(),version=A.version,banks={},directory={},events=A.Copy(A.ActiveBook().events),loot=A.Copy(A.ActiveBook().loot),
  templates=A.Copy(A.RaidTemplates()),netCap=A.NetCap(),raids={}}
 for _,r in ipairs(A.FinanceTargets()) do data.banks[r.bank]={net=r.net,gross=r.gross,flag=r.flag} end
 for name,r in pairs(A.ActiveBook().directory or {}) do if r.state=='APPROVED' then data.directory[name]={bank=r.bank,grmMain=r.grmMain} end end
 for id,s in pairs(A.ActiveBook().raids or {}) do data.raids[id]={id=id,name=s.name,difficulty=s.difficulty,drops=A.EpicRows(id)} end
 return header..A.serializer:Serialize(data)
end
local function fields(line)
 local out={};for value in (line..'\t'):gmatch('(.-)\t') do
  if value:find('%%[^%x]') or value:find('%%$') or value:find('%%%x$') then return nil end
  out[#out+1]=(value:gsub('%%(%x%x)',function(code)return string.char(tonumber(code,16))end))
 end;return out
end
local function legacy(text)
 local out={schema=1,source='GuildDKP 1',banks={},directory={},archive={},settings={},bosses={}}
 local lineNo=0;local bankFlags={}
 for line in (text..'\n'):gmatch('([^\n]*)\n') do
  lineNo=lineNo+1
  if lineNo>1 and line~='' then
   local f=fields(line);if not f then return nil,'INVALID_ESCAPE' end
   local kind=f[1]
   if kind=='BAL' then
    local key=A.CharacterName(f[2]);local n,g=A.Number(f[3],-1000000000,1000000000),A.Number(f[4],0,1000000000)
    if not key or not n or not g or out.banks[key] or f[5]~='0' and f[5]~='1' then return nil,'INVALID_BALANCE' end
    out.banks[key]={net=n,gross=g,flag=f[5]=='1'}
   elseif kind=='LINK' or kind=='EXT' then
    local key,target=A.CharacterName(f[2]),A.CharacterName(f[3])
    if not key or not target or out.directory[key] then return nil,'INVALID_LINK' end
    out.directory[key]={bank=target,external=kind=='EXT'}
   elseif kind=='BANK' then local key=A.CharacterName(f[2]);if not key then return nil,'INVALID_NAME' end;bankFlags[key]=true
   elseif kind=='SET' then out.settings[f[2]]=f[3]
   elseif kind=='BOSS' then
    if not A.RaidDefs[f[2]] or not A.Number(f[5],0,1000000000) or not ({['10N']=true,['10H']=true,['25N']=true,['25H']=true})[f[4]] then return nil,'INVALID_POLICY' end
    out.bosses[#out.bosses+1]={raid=f[2],boss=f[3],mode=f[4],amount=tonumber(f[5])}
   elseif ({SREV=true,LREV=true,LTOMB=true,PREQ=true,PTOMB=true,TX=true,LOOT=true,LLOG=true,ATT=true,AE=true,TOTAL=true})[kind] then
    -- Historical rows are retained as inert text fields, never replayed as finance commands.
    out.archive[#out.archive+1]=f
   else return nil,'UNKNOWN_ROW:'..lineNo end
  end
 end
 for key in pairs(bankFlags) do if not out.banks[key] then return nil,'UNKNOWN_BANK' end;out.banks[key].flag=true end
 return out
end
function A.StageGuildImport(text,format)
 if type(text)~='string' or #text>2097152 or #text<10 then return nil,'IMPORT_SIZE' end
 text=text:gsub('\r','');local data,err
 if format=='LEGACY' and text:match('^GUILDDKP%-BACKUP\t1\t') then data,err=legacy(text)
 elseif format=='OWN' and text:sub(1,#header)==header then
  local ok,valid,result=pcall(A.serializer.Deserialize,A.serializer,text:sub(#header+1))
  if ok and valid and type(result)=='table' then data=result else return nil,'INVALID_BACKUP' end
 else return nil,'UNSUPPORTED_SCHEMA' end
 if not data then return nil,err end
 if not safeTree(data) or data.schema~=1 or type(data.banks)~='table' or type(data.directory)~='table' then return nil,'INVALID_BACKUP' end
 if data.guild and data.guild~=A.key then return nil,'WRONG_GUILD' end
 local targets,seen={},{}
 for name,r in pairs(data.banks) do
  local key=A.CharacterName(name)
  if not key or seen[key] or type(r)~='table' or not A.Number(r.net,-1000000000,1000000000) or not A.Number(r.gross,0,1000000000) or type(r.flag)~='boolean' then return nil,'INVALID_BALANCE' end
  local row=A.OfficerRow(key)
  if not row then return nil,'UNKNOWN_BANK' end
  local n=A.OfficerFields(row.raw)
  if n==nil and A.Trim(row.raw)~='' then return nil,'INVALID_NOTE' end
  seen[key]=true;targets[#targets+1]={bank=key,net=r.net,gross=r.gross,flag=r.flag,initialize=n==nil}
 end
 local linkKeys={}
 for name,r in pairs(data.directory) do
  local key,target=A.CharacterName(name),type(r)=='table' and A.CharacterName(r.bank)
  if not key or not target or linkKeys[key] or key==target or seen[key] or not seen[target] or data.directory[target] then return nil,'INVALID_LINK' end
  linkKeys[key]=true
  local row=A.OfficerRow(key)
  if row then
   local n,g=A.OfficerFields(row.raw)
   if n~=nil and (n~=0 or g~=0 or row.raw:match('[Gg]%s*$')) then return nil,'MERGE_REQUIRED' end
   if n==nil and A.Trim(row.raw)~='' then
    local raw=A.Trim(row.raw);local alias=raw:match('^[Mm][Aa][Ii][Nn]%s*:%s*(.+)$') or raw:match('^[Aa][Ll][Tt]%s*:%s*(.+)$') or raw
    if not A.CharacterName(alias) then return nil,'INVALID_NOTE' end
   end
  end
 end
 local p,e=A.PreviewFinanceChange('IMPORT',targets);if not p then return nil,e end
 p.import={format=format,data=A.Copy(data),sourceGuild=data.guild,links={},archiveOnlyPolicies=true}
 for name,r in pairs(data.directory)do
  local key=A.CharacterName(name);local row=A.OfficerRow(key);local binding=A.ActiveBook().directory and A.ActiveBook().directory[key]
  p.import.links[#p.import.links+1]={character=key,bank=A.CharacterName(r.bank),guard={note=row and row.raw or false,grm=A.PersonMain(key)or false,binding=binding and binding.revision or false}}
 end
 return p
end
function A.ImportLinkUnchanged(r)
 local row=A.OfficerRow(r.character);local binding=A.ActiveBook().directory and A.ActiveBook().directory[r.character];local g=r.guard
 return g and (row and row.raw or false)==g.note and (A.PersonMain(r.character,true)or false)==g.grm and (binding and binding.revision or false)==g.binding
end
function A.ImportLinksUnchanged(p)
 for _,r in ipairs(p.import and p.import.links or {})do if not r.request and not r.done and not A.ImportLinkUnchanged(r)then return nil,'CONFLICT'end end
 return true
end
local adminTick=A.AdministrationTick
function A.AdministrationTick()
 adminTick()
 if not A.CanWrite() then return end
 local book=A.ActiveBook();local f=A.FinanceState()
 for _,p in pairs(book.adminPreviews or {}) do
  if p.import and p.batch and p.batch.state=='DONE' and not p.import.done then
   local done=true
   for _,r in ipairs(p.import.links) do
    if not r.done then
     if not r.request and not A.ImportLinkUnchanged(r)then r.error='CONFLICT';done=false
     else
     if not r.request then local req,err=A.RequestMain(r.character,r.bank);if req then r.request=req.id else r.error=err;done=false end end
     if r.request then local req,err=A.ApproveMain(r.request,p.batch.reason);if req then r.done=true;r.error=nil else r.error=err;done=false end end
     end
    end
   end
   if done then
    p.import.done=true
    for _,snap in ipairs(f.snapshots) do if snap.id==p.batch.snapshot then snap.pinned=nil end end
    book.importArchive=book.importArchive or {};book.importArchive[p.id]={format=p.import.format,at=time(),actor=A.Viewer(),reason=p.batch.reason,data=p.import.data}
   else p.batch.state='LINKS_PENDING' end
  end
 end
end
