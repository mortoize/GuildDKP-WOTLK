local _,A=...
local T=A.Text
function A.FinanceAnnouncementSettings()
 local prefs=A.Prefs();prefs.financeAnnouncements=prefs.financeAnnouncements or {channels={GUILD=true}}
 local p=prefs.financeAnnouncements;p.channels=p.channels or {GUILD=true}
 if not p.channels.GUILD and not p.channels.RAID then p.channels.GUILD=true end
 return p
end
local function store()
 local b=A.ActiveBook();if not b then return end
 b.financeAnnouncements=b.financeAnnouncements or {schema=1,groups={},entries={},latest={},order={},serial=0,head=1}
 return b.financeAnnouncements
end
function A.FinanceAnnouncementKind(entry)
 local key=entry.reward or ''
 if key:match('^BOSS/')then return 'BOSS'end
 if key=='RAID_END'then return 'FINISH'end
 if key:match('^POTION/')or key:match('^CONSUMABLE_GROUP/.+/POTION$')then return 'POTION'end
 if key:match('^CONSUMABLE_GROUP/')then return 'FLASK_ELIXIR'end
 if key:match('^CONSUMABLE/')then
  local item=tonumber(key:match('/(%d+)$'));local c=item and A.ConsumableCatalog[item]
  return c and c.category=='POTION'and 'POTION'or 'FLASK_ELIXIR'
 end
 if key:match('^ROLE/')then return 'ROLE'end
 return entry.kind or(entry.loot and 'LOOT'or entry.reward and 'REWARD'or 'ADJUST')
end
function A.QueueFinanceAnnouncement(book,entry)
 if A.sim or book~=A.ActiveBook()or A.Name(entry.actor)~=A.Name(A.Viewer())then return end
 if entry.kind=='BANK_FLAG'and entry.delta==0 and(entry.grossDelta or 0)==0 then return end
 local db=store();if db.entries[entry.id]then return end
 local kind=A.FinanceAnnouncementKind(entry);local scope=entry.batch or entry.reward and entry.raid or entry.id
 local key=kind..'/'..scope;local g=db.groups[db.latest[key]or '']
 if not g or g.messages or g.completed then
  db.serial=db.serial+1;local id='NOTICE:'..db.serial
  g={id=id,key=key,kind=kind,batch=entry.batch,raid=entry.raid,actor=entry.actor,rows={},sent={},created=time()}
  if g.batch then
   local f=A.FinanceState();local batch=f.batches[g.batch]
   g.memberIDs={};g.expectedCount=batch and batch.expectedCount
   local ids=batch and batch.rows or A.PendingFinanceOperations()
   for _,opID in ipairs(ids)do local op=f.operations[opID]
    if op and op.batch==g.batch and A.FinanceAnnouncementKind(op)==kind then g.memberIDs[#g.memberIDs+1]=opID end
   end
  end
  db.groups[id]=g;db.latest[key]=id;db.order[#db.order+1]=id
 end
 local row={id=entry.id,group=g.id,bank=entry.bank,actor=entry.actor,kind=kind,
  delta=entry.delta,grossDelta=entry.grossDelta,beforeN=entry.beforeN,beforeB=entry.beforeB,afterN=entry.afterN,afterB=entry.afterB,
  reason=entry.reason,stamp=entry.stamp}
 db.entries[entry.id]=row;g.rows[#g.rows+1]=row;g.updated=time()
end
local function plain(value)
 return tostring(value or ''):gsub('|H.-|h(.-)|h','%1'):gsub('|c%x%x%x%x%x%x%x%x',''):gsub('|r',''):gsub('[\r\n]',' ')
end
function A.SplitFinanceAnnouncement(value)
 local prefix='[GuildDKP] ';local limit=255-#prefix;local text=plain(value);local rows={}
 while #text>limit do
  local cut=limit;while cut>0 and text:byte(cut+1)>=128 and text:byte(cut+1)<192 do cut=cut-1 end
  local word=text:sub(1,cut):match('.*()%s');if word and word>cut-50 then cut=word-1 end
  rows[#rows+1]=prefix..text:sub(1,cut);text=text:sub(cut+1):gsub('^%s+','')
 end
 if text~=''then rows[#rows+1]=prefix..text end;return rows
end
local function signed(n)return n and(n>=0 and '+'or '')..tostring(n)or '?'end
function A.FinanceAnnouncementProgress(g)
 local db=store();local out={expected=0,pending=0,failed=0,unresolved={}}
 local function add(id,bank,done,failed)
  local previous=db.entries[id]
  if previous and previous.group~=g.id then return end
  if not previous and done and A.ActiveBook().seen[id]then return end -- inert older history
  out.expected=out.expected+1
  if not previous then
   if failed then out.failed=out.failed+1 else out.pending=out.pending+1 end
   out.unresolved[#out.unresolved+1]=bank or '?'
  end
 end
 if g.batch then
  local f=A.FinanceState();local total=0
  for _,id in ipairs(g.memberIDs or {})do local op=f.operations[id];if op then
   total=total+1;add(op.id,op.bank,op.state=='DONE',op.state=='CONFLICT'or op.state=='CANCELLED')
  end end
  local missing=math.max(0,(g.expectedCount or total)-total)
  out.expected=out.expected+missing;out.failed=out.failed+missing
 elseif g.raid then
  local raid=A.StoredRaid and A.StoredRaid(g.raid)or A.ActiveBook().raids and A.ActiveBook().raids[g.raid]
  for key,batch in pairs(raid and raid.rewardState and raid.rewardState.batches or {})do
   if not batch.deferred and A.FinanceAnnouncementKind({reward=key})==g.kind then
    for _,r in ipairs(batch.rows)do
     local failed=r.error and(not r.note or time()-(r.note.sent or 0)>=8)
     add(raid.id..':REWARD:'..key..':'..r.bank,r.bank,r.done,failed)
    end
   end
  end
 else out.expected=#g.rows end
 out.expected=math.max(out.expected,#g.rows);return out
end
function A.FinanceAnnouncementMessages(e,progress)
 local names={MANUAL={'Kézi DKP','Manual DKP'},BOSS={'Boss DKP','Boss DKP'},FINISH={'Raid vége DKP','Raid completion DKP'},
  POTION={'Potion DKP','Potion DKP'},FLASK_ELIXIR={'Flask / Elixir DKP','Flask / Elixir DKP'},ROLE={'Szerepbónusz DKP','Role bonus DKP'},
  REWARD={'Raidjutalom','Raid reward'},DECAY={'Decay','Decay'},RESET={'DKP reset','DKP reset'},
  COMPENSATE={'DKP-kompenzáció','DKP compensation'},RESTORE={'DKP-visszaállítás','DKP restore'},IMPORT={'DKP-import','DKP import'},
  MERGE={'DKP-bankösszevonás','DKP bank merge'},LOOT={'Loot DKP-levonás','Loot DKP debit'},PENALTY={'DKP-levonás','DKP deduction'}}
 local n=names[e.kind]or {'DKP-módosítás','DKP adjustment'}
 local banks,order,reasons={}, {},{};local net,gross=0,0
 for _,r in ipairs(e.rows)do
  local b=banks[r.bank];if not b then b={net=0,gross=0};banks[r.bank]=b;order[#order+1]=r.bank end
  b.net=b.net+r.delta;b.gross=b.gross+(r.grossDelta or 0);net=net+r.delta;gross=gross+(r.grossDelta or 0)
  reasons[plain(r.reason)]=true
 end
 table.sort(order);local amounts,amountOrder={},{}
 for _,bank in ipairs(order)do
  local b=banks[bank];local key='N '..signed(b.net)..' / B '..signed(b.gross)
  if not amounts[key]then amounts[key]={};amountOrder[#amountOrder+1]=key end
  amounts[key][#amounts[key]+1]=plain(bank)
 end
 local parts={plain(e.actor)..' · '..T(n[1],n[2],true)..' · '..#order..T(' bank · összesen N ',' banks · total N ',true)..signed(net)..' / B '..signed(gross)..' DKP'}
 for _,key in ipairs(amountOrder)do parts[#parts+1]=T('Személyenként ','Per recipient ',true)..key..': '..table.concat(amounts[key],', ')end
 local reasonOrder={};for reason in pairs(reasons)do reasonOrder[#reasonOrder+1]=reason end;table.sort(reasonOrder)
 parts[#parts+1]=T('Indok: ','Reason: ',true)..table.concat(reasonOrder,'; ')
 if progress and progress.expected>#e.rows then
  parts[#parts+1]=T('Részleges: ','Partial: ',true)..#e.rows..' / '..progress.expected..T(' könyvelve; függőben: ',' posted; unresolved: ',true)..table.concat(progress.unresolved,', ')
 end
 return A.SplitFinanceAnnouncement(table.concat(parts,' · '))
end
local last=-1
-- RAM-only round-robin cursor; the saved head remains the oldest incomplete
-- group, and saved per-channel sent indices remain the delivery authority.
local scans=setmetatable({},{__mode='k'})
local nextChannels=setmetatable({},{__mode='k'})
local destinations={'GUILD','RAID'}
function A.FinanceAnnouncementTick()
 if A.sim or not A.book or GetTime()-last<1 then return end;last=GetTime()
 local db=store()
 local channels=A.FinanceAnnouncementSettings().channels
 local scan=scans[db]
 if not scan or scan.order~=db.order or scan.head~=(db.head or 1) or
    scan.guild~=channels.GUILD or scan.raid~=channels.RAID or scan.cursor>#db.order then
  scan={order=db.order,head=db.head or 1,cursor=db.head or 1,guild=channels.GUILD,raid=channels.RAID};scans[db]=scan
 end
 local visits=math.min(16,math.max(0,#db.order-(db.head or 1)+1))
 for _=1,visits do
  local head=db.head or 1
  if head>#db.order then return end
  local pos=scan.cursor;if pos<head or pos>#db.order then pos=head end
  scan.cursor=pos+1
  local e=db.groups[db.order[pos]]
  if e then
   if not e.completed and(not e.retryAt or GetTime()>=e.retryAt)then
    if not e.messages then
     local progress=A.FinanceAnnouncementProgress(e)
     if time()-(e.updated or e.created)>=2 and not(progress.pending>0 and progress.failed==0)then
      e.messages=A.FinanceAnnouncementMessages(e,progress)
     end
    end
    if e.messages then
     for offset=0,1 do
      local which=((nextChannels[e]or 1)+offset-1)%2+1;local channel=destinations[which]
      local retry=e.channelRetries and e.channelRetries[channel]
      if channels[channel]and(e.sent[channel]or 0)<#e.messages and(not retry or GetTime()>=retry.retryAt)then
       local available=channel=='GUILD'and IsInGuild and IsInGuild()or channel=='RAID'and GetNumRaidMembers()>0
       if available then
        local index=(e.sent[channel]or 0)+1
        local previousFailures=retry and retry.failures or not e.channelRetries and(e.failures or 0)or 0
        local ok,err=pcall(SendChatMessage,e.messages[index],channel)
        nextChannels[e]=which%2+1
        e.channelRetries=e.channelRetries or {};e.retryAt=nil
        if ok and err~=false then
         e.sent[channel]=index;e.channelRetries[channel]=nil;e.error=nil;e.failures=0
         for _,failure in pairs(e.channelRetries)do e.error=failure.error;e.failures=math.max(e.failures,failure.failures)end
        else
         local failures=previousFailures+1
         e.error=tostring(err);e.failures=failures
         e.channelRetries[channel]={error=e.error,failures=failures,retryAt=GetTime()+math.min(30,failures*2)}
         if not e.sendErrorNotified then e.sendErrorNotified=true;A.Message(T('A DKP könyvelve; a chatküldés sikertelen, újrapróbálásra vár.','DKP is posted; chat sending failed and will be retried.'))end
        end
        return -- At most one native attempt per second, including failures.
       end
      end
     end
     local complete=true
     for _,channel in ipairs(destinations)do if channels[channel]and(e.sent[channel]or 0)<#e.messages then complete=false end end
     if complete then e.completed=time()
     elseif not e.notified then
      e.notified=true;A.Message(T('A DKP könyvelve; a chatbejelentés a beállított csatorna elérhetőségére vár.','DKP is posted; its chat announcement is waiting for the configured channel.'))
     end
    end
   end
   if e.completed and pos==(db.head or 1)then db.head=pos+1;scan.head=db.head end
   end
 end
end
function A.FinanceBatchSummary(batch)
 local f=A.FinanceState();local out={expected=batch.expectedCount or #batch.rows,done=0,failed=0,net=0,gross=0}
 for _,id in ipairs(batch.rows)do local op=f.operations[id]
  if op and op.state=='DONE'then out.done=out.done+1;out.net=out.net+(op.netDelta or 0);out.gross=out.gross+(op.grossDelta or 0)
  elseif op and(op.state=='CONFLICT'or op.state=='CANCELLED')then out.failed=out.failed+1 end
 end
 out.text=out.done..' / '..out.expected..T(' könyvelve',' posted')..' · N '..signed(out.net)..' / B '..signed(out.gross)..' DKP'
 if out.failed>0 then out.text=out.text..' · '..out.failed..T(' ellenőrzésre vár',' need review')end
 return out
end
function A.FinanceAnnouncementStatus()
 local db=store();local pending=math.max(0,#db.order-(db.head or 1)+1)
 return T('Típusonként összevont, visszaigazolt DKP-bejelentések névsorral. Függőben: ','Confirmed DKP announcements grouped by type, with recipients. Pending: ')..pending..T('. Raid nélkül a Raid-csatorna várakozik; a Guild használható.','. Raid chat waits outside a raid; Guild remains available.')
end
local function channelOption(channel,order)
 return {type='toggle',name=channel=='GUILD'and 'Guild'or 'Raid',order=order,width='full',get=function()return A.FinanceAnnouncementSettings().channels[channel]==true end,
  set=function(_,value)
   local c=A.FinanceAnnouncementSettings().channels;local other=channel=='GUILD'and 'RAID'or 'GUILD'
   if not value and not c[other]then A.Message(T('Legalább egy DKP-bejelentési csatorna szükséges.','Select at least one DKP announcement channel.'));return end
   c[channel]=value
  end}
end
local options=A.RLRoleOptions
function A.RLRoleOptions()
 local root=options();root.args.announcements={type='group',name=function()return T('DKP-bejelentések','DKP announcements')end,order=6,args={
  note={type='description',width='full',order=1,name=A.FinanceAnnouncementStatus},guild=channelOption('GUILD',2),raid=channelOption('RAID',3),
 }};return root
end
local operations=A.OperationalOptions
function A.OperationalOptions()
 local root=operations();local args=root.finance.args
 args.announcementStatus={type='description',width='full',order=20,name=A.FinanceAnnouncementStatus}
 args.announcementGuild=channelOption('GUILD',21);args.announcementRaid=channelOption('RAID',22)
 return root
end
local allowed=A.OperationAllowed
function A.OperationAllowed(page,key)
 if page=='finance'and(key=='announcementGuild'or key=='announcementRaid')then return true end
 return allowed(page,key)
end
local timer=CreateFrame('Frame');timer:SetScript('OnUpdate',function()A.FinanceAnnouncementTick()end)
