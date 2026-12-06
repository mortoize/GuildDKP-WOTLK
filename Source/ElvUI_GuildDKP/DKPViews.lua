local _,A=...
local cached,at
-- Read-only view of locally recorded raids, including pre-sampling roster
-- snapshots. A missing measurement is unknown, never invented attendance.
function A.AttendanceRows(filter)
 local book=A.ActiveBook();local raids,rows={},{};filter=(filter or ''):lower()
 for id,s in pairs(A.HistoryRaids and A.HistoryRaids()or book and book.raids or {})do raids[id]=s end
 local active=A.Active();if active and not A.HistoryRaids then raids[active.id]=active end
 for id,s in pairs(raids)do
  local members={};for key,m in pairs(s.members or s.roster or {})do members[key]=m end
  for key,m in pairs(s.participation or {})do members[key]=m end
  for key,m in pairs(members)do
   local name=m.name or key;local observed=s.participation and s.participation[key]
   local raid=s.templateName or s.name or '?';local bank=observed and observed.bank or '?'
   local stamp=s.startedAt and date('%Y-%m-%d %H:%M',s.startedAt)or '?'
   local text=stamp..' · '..raid..' · '..name..' · bank '..bank..' · '..
    (observed and A.Text('online megfigyelések: ','online observations: ')..tostring(observed.online or 0)or A.Text('névsor-pillanatkép; online adat nincs','roster snapshot; online unknown'))
   if filter==''or (text..' '..id):lower():find(filter,1,true)then rows[#rows+1]={text=stamp..' · '..name..' · '..raid,tip=text,stamp=s.startedAt or 0,raid=id,character=name,observed=observed~=nil}end
  end
 end
 table.sort(rows,function(a,b)if a.stamp~=b.stamp then return a.stamp>b.stamp end;if a.raid~=b.raid then return a.raid<b.raid end;return a.character<b.character end)
 return rows
end
function A.InvalidateDKPView() cached=nil end
function A.GuildDKPSnapshot(force)
 if cached and not force and GetTime()-(at or 0)<2 then return cached end
 local index,rows={},{}
 for i=1,GetNumGuildMembers(true) do
  local name,_,_,_,_,_,_,note=GetGuildRosterInfo(i)
  if name then index[A.Name(name)]={name=name,raw=note or ''} end
 end
 local view,mains=A.BankViewResolver(index)
 local function resolve(key)
  local r=view(key)
  if r then return r.bank,r.net,r.gross end
 end
 local banks,characters={},{}
 for key,row in pairs(index) do
  local bank,net,gross=resolve(key,{})
  if bank then
   if not banks[bank] then banks[bank]={bank=bank,name=index[bank] and index[bank].name or bank,net=net,gross=gross,characters={}} end
   banks[bank].characters[#banks[bank].characters+1]=row.name;characters[key]=banks[bank]
  end
 end
 local book=A.ActiveBook()or {}
 for key,binding in pairs(book.directory or {})do
  if binding.state=='APPROVED' and not characters[key]then
   local bank=resolve(key);local target=bank and banks[bank]
   if target then target.characters[#target.characters+1]=binding.character or key;characters[key]=target end
  end
 end
 for _,row in pairs(banks) do
  table.sort(row.characters)
  local names=A.PersonNames(row.name).names
  row.search=row.name..' '..table.concat(row.characters,' ')..' '..table.concat(names,' ')
  row.aliases=names;rows[#rows+1]=row
 end
 table.sort(rows,function(a,b) return a.net==b.net and a.bank<b.bank or a.net>b.net end)
 cached={rows=rows,index=index,banks=banks,characters=characters,mains=mains,resolve=view};at=GetTime();return cached
end
local function tableRow(r)
 return {bank=r.bank,characters=r.characters,text=r.name..' · nettó '..r.net..' / bruttó '..r.gross..' DKP',columns={r.name,tostring(r.gross),tostring(r.net)}}
end
function A.GuildDKPRows(filter)
 local out={};filter=(filter or ''):lower()
 for _,r in ipairs(A.GuildDKPSnapshot().rows) do
  if r.search:lower():find(filter,1,true) then out[#out+1]=tableRow(r) end
 end
 if #out==0 then out[1]={text='Nincs olvasható main DKP-adat / nincs keresési találat.'} end
 return out
end
function A.OwnDKPRow()
 local snapshot=A.GuildDKPSnapshot();local r=snapshot.characters[A.Name(A.Viewer())]
 if r then return tableRow(r) end
 local net,bank=A.MyBalance();r=bank and snapshot.banks[A.Name(bank)]
 if r then return tableRow(r) end
 local main=snapshot.mains[A.Name(A.Viewer())]
 if main then net=nil end
 local name=main or bank or A.Viewer()
 return {text=name..' · nettó '..(net~=nil and net or '?')..' DKP',columns={name,'?',net~=nil and tostring(net) or '?'}}
end
function A.OwnDKPRows() return {A.OwnDKPRow()} end
local f=CreateFrame('Frame');f:RegisterEvent('GUILD_ROSTER_UPDATE');f:RegisterEvent('PLAYER_GUILD_UPDATE')
f:SetScript('OnEvent',A.InvalidateDKPView)
