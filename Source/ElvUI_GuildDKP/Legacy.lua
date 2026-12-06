local _,A=...
local serial,lastStart=0,{}
function A.ParseLegacyStart(text)
 local body=(text or ''):match('^%[GuildDKP%]%s+(.+)$')
 if not body then return end
 local label=body:match('(|c%x%x%x%x%x%x%x%x|Hitem:[^|]+|h.-|h|r)') or body:match('(|Hitem:[^|]+|h.-|h)')
 local item=A.ItemID(label);if not item then return end
 local first,last=body:find(label,1,true)
 local before,after=body:sub(1,first-1),body:sub(last+1)
 local spec,kind
 if before=='Az ' then
  spec=after:match('^ item ([MO]S) licitálása megkezdődött%.')
  if spec then kind='DKP' else spec=after:match('^ item ([MO]S) rollja megkezdődött%.');kind='ROLL' end
 else
  spec,kind=before:match('^The ([MO]S) (%a+) for $')
  if not after:match('^ has started%.') then return end
  kind=kind=='auction' and 'DKP' or kind=='roll' and 'ROLL' or nil
 end
 if not spec or not kind then return end
 local step=A.Number(after:match('Licitlépcső:%s*(%d+)') or after:match('Bid step:%s*(%d+)'),1) or 1
 local opening=A.Number(after:match('Minimum ár:%s*(%d+)') or after:match('Minimum price:%s*(%d+)'),0) or 1
 local unit=A.Number(after:match('Érvényes licitek:%s*(%d+)') or after:match('multiples of%s+(%d+)'),1) or 1
 opening=math.ceil(math.max(1,opening)/unit)*unit
 return {item=item,label=label,spec=spec,mode=kind,opening=opening,step=step,unit=unit,phase='OPEN',bids={}}
end
local function raidSender(sender)
 if GetNumRaidMembers()==0 then return end
 return A.GetRoster()[A.Name(sender)]
end
local function acceptBid(s,sender,amount,net,bank,allIn,observedAt)
 local r=s.round;local leader=r.leader
 if not net or amount>net or net<0 then return end
 if bank then
  for who,bid in pairs(r.bids) do
   if who~=A.Name(sender) and bid.bank==bank then return end
  end
  local own=A.ownBalance
  if own and own.round==r.id and bank==own.bank and A.Name(sender)~=A.Name(A.Viewer()) then return end
 end
 if (allIn or amount%r.unit==0) and (amount>=A.NextBid(r,leader) or allIn and leader and amount==leader.amount) then
  r.bids[A.Name(sender)]={character=sender,amount=amount,bank=bank};r.leader=r.bids[A.Name(sender)]
  if A.Name(sender)==A.Name(A.Viewer()) then r.sent=amount end
  if r.counting and r.seconds then r.ends=(observedAt or GetTime())+r.seconds end
 end
end
function A.ResolveLegacyPeer(target,net,bank)
 local s=A.legacy;if not s then return end
 s.round.peerBalances=s.round.peerBalances or {}
 s.round.peerBalances[A.Name(target)]={net=net,bank=bank,at=GetTime()}
end
function A.LegacyPeerPending(s)
 local r=s.round;r.peerQueue=r.peerQueue or {};r.peerAttempts=r.peerAttempts or {}
 while r.peerQueue[1] do
  local pending=r.peerQueue[1];local who=A.Name(pending.sender)
  local cached=r.peerBalances and r.peerBalances[who]
  if cached and GetTime()-cached.at<=10 then
   acceptBid(s,pending.sender,pending.allIn and cached.net or pending.amount,cached.net,cached.bank,pending.allIn,pending.at)
   table.remove(r.peerQueue,1)
  else
   local q=A.balanceQuery
   if q and q.kind=='SELF' and q.net==nil and GetTime()-q.at<5 then return true end
   if not q or q.kind~='PEER' or q.target~=who or GetTime()-q.at>=5 then
    local attempts=r.peerAttempts[who] or 0
    if attempts>=3 then A.bidderStatus='Az ellenlicit egyenlege nem ellenőrizhető · automatika vár.';return true end
    r.peerAttempts[who]=attempts+1
    A.balanceQuery={kind='PEER',target=who,host=A.Name(s.host),round=r.id,at=GetTime()}
    SendChatMessage('?dkp '..pending.sender,'WHISPER',nil,s.host)
   end
   A.bidderStatus='Ellenlicit fedezetének ellenőrzése: '..pending.sender
   return true
  end
 end
 if A.bidderStatus and A.bidderStatus:find('Ellenlicit fedezet',1,true) then A.bidderStatus=nil end
 return false
end
function A.ObserveLegacy(text,sender)
 if A.session and A.session.protocol==3 and A.session.rolesAccepted and A.Name(sender)==A.Name(A.session.roles.lm) then return end
 local row=raidSender(sender);if not row then return end
 local round=A.ParseLegacyStart(text)
 if round then
  if (row.rank or 0)<1 and A.Name(A.Prefs().legacyHost)~=A.Name(sender) then return end
  local key=A.Name(sender)..'/'..text
  if A.legacy and lastStart.key==key and GetTime()-lastStart.at<2 then return true end
  lastStart={key=key,at=GetTime()};serial=serial+1
  local session=A.Session('legacy:'..sender..':'..serial,sender,'GuildDKP','raidchat',A.GetRoster())
  local drop=A.Drop(session,round.item,round.label);drop.status='OPEN'
  round.id,round.drop=session.id,drop.id
  session.round,session.legacy=round,true;A.legacy=session
  A.roundAuto=nil;A.bidderStatus=nil
  if A.RevealRound then A.RevealRound() end
  return true
 end
 local s=A.legacy;if not s then return end
 local r=s.round
 local body=(text or ''):match('^%[GuildDKP%]%s+(.+)$')
 if body then
  if A.Name(s.host)~=A.Name(sender) then return end
  local winner,link=body:match('^A licit lezárult%. ([^%s]+) megnyerte ezt: (.+), %d+ DKP%-ért%.$')
  if not winner then winner,link=body:match('^A licit lezárult%. ([^%s]+) megnyerte ezt: (.+), %d+%-es rollal%.$') end
  if not winner then winner,link=body:match('^Auction closed%. ([^%s]+) won (.+) for %d+ DKP%.$') end
  if not winner then winner,link=body:match('^Auction closed%. ([^%s]+) won (.+) with a roll of %d+%.$') end
  if winner and A.ItemID(link)==r.item then
   A.RecordBidWin(r.drop or r.id,r.item,winner)
   if A.RecordObservedAward then
    local cost=tonumber(body:match(', (%d+) DKP%-ért%.$')or body:match(' for (%d+) DKP%.$'))
    local roll=tonumber(body:match(', (%d+)%-es rollal%.$')or body:match(' with a roll of (%d+)%.$'))
    A.RecordObservedAward(r.item,winner,r.mode,cost or(roll and 0),roll,s.host,r.spec)
   end
  end
  if body:find('A licit lezárult.',1,true) or body:find('Auction closed.',1,true) or
   body:find('nincs licitáló',1,true) or body:find('no bidders',1,true) or
   body:find('A licit megszakítva.',1,true) or body:find('The auction was cancelled.',1,true) then
   A.legacy=nil;A.roundAuto=nil;A.bidderStatus=nil
  elseif body:find('Holtverseny ',1,true) or body:find('Tie at ',1,true) or
   body:find('Új döntő /roll:',1,true) or body:find('Roll again:',1,true) then
   local stamp=body
   if r.lastTieText~=stamp or not r.lastTieAt or GetTime()-r.lastTieAt>2 then
    r.tieGeneration=(r.tieGeneration or 0)+1;r.rolled=nil
   end
   r.lastTieText=stamp;r.lastTieAt=GetTime()
   r.phase='TIE';r.ends=nil
   local names=body:match('Döntő /roll: (.+)%.') or body:match('Tie%-break /roll: (.+)%.') or
    body:match('Új döntő /roll: (.+)%.') or body:match('Roll again: (.+)%.')
   r.finalists={};for name in (names or ''):gmatch('[^,]+') do r.finalists[A.Name(A.Trim(name))]=true end
   A.roundAuto=nil
  else
   local seconds=body:match('licit lezárása megkezdődött: (%d+) másodperc%.') or
    body:match('auction is closing in (%d+) seconds%.') or body:match('^A licit zárásáig (%d+) másodperc%.$') or
    body:match('^(%d+) seconds until the auction closes%.$')
   if seconds then
    if body:find('megkezdődött',1,true) or body:find('is closing in',1,true) then r.seconds=tonumber(seconds) end
    r.seconds=r.seconds or tonumber(seconds);r.ends=GetTime()+tonumber(seconds);r.counting=true
   end
  end
  if A.Refresh then A.Refresh() end
  return true
 end
 if r.phase~='OPEN' or r.mode~='DKP' then return end
 local msg=A.Trim(text):lower();local who=A.Name(sender)
 local allIn=msg=='allin' or msg=='all in'
 if msg=='pass' or msg=='-' then
  if who==A.Name(A.Viewer()) then r.passed=true;if A.roundAuto then A.roundAuto.auto=false end end
  r.bids[who]=nil
  for i=#(r.peerQueue or {}),1,-1 do if A.Name(r.peerQueue[i].sender)==who then table.remove(r.peerQueue,i) end end
  if r.unknownAllIn==who then r.unknownAllIn=nil end
  r.leader=A.BidRows(r)[1]
 elseif msg=='allin' or msg=='all in' then
  local net=A.OfficerBalance(sender)
  if net then msg=tostring(net) else
   r.peerQueue=r.peerQueue or {}
   if #r.peerQueue<80 then r.peerQueue[#r.peerQueue+1]={sender=sender,allIn=true,at=GetTime()} end
   return
  end
 end
 local amount=msg:match('^%d+$') and A.Number(msg,1)
 if amount and (allIn or amount%r.unit==0) and (not r.leader or amount>=r.leader.amount) then
  local net,bank=A.OfficerBalance(sender)
  if who==A.Name(A.Viewer()) then
   local own=A.ownBalance
   net=net or own and own.round==r.id and own.net
  end
  if net~=nil then acceptBid(s,sender,amount,net,bank,allIn)
  elseif who~=A.Name(A.Viewer()) and s.roster[who] then
   r.peerQueue=r.peerQueue or {}
   if #r.peerQueue<80 then r.peerQueue[#r.peerQueue+1]={sender=sender,amount=amount,allIn=allIn,at=GetTime()} end
  end
 end
end
function A.LegacyReject(text,sender)
 local s=A.legacy
 if not s or A.Name(sender)~=A.Name(s.host) then return end
 local prefixes={'Rossz licitet használtál!','Túl kicsi licitet tettél,','Nincs ennyi DKP-d!',
  'Nem található érvényes DKP-egyenleged.','Nem vagy guildben','A közös DKP-egyenlegedről',
  'Invalid bid.','Your bid is too low.','You do not have that much DKP.',
  'No valid DKP balance was found.','You are not linked to a guild character',
  ' is already bidding from your shared DKP balance.'}
 for _,prefix in ipairs(prefixes) do if text:find(prefix,1,true) then
  if A.roundAuto then A.roundAuto.auto=false end
  s.round.sent=nil;s.round.bids[A.Name(A.Viewer())]=nil;s.round.leader=A.BidRows(s.round)[1]
  A.bidderStatus='RL elutasítás · '..text
  if A.Refresh then A.Refresh() end
  return true
 end end
end
function A.LegacySubmit(s,kind,amount)
 local r=s.round
 if r.phase~='OPEN' or r.passed or not raidSender(s.host) or r.ends and GetTime()>=r.ends then return end
 if kind=='BID' then
  if r.mode~='DKP' then return end
  amount=A.Number(amount,A.NextBid(r,r.leader))
  if not amount or amount%r.unit~=0 then return A.Message('Érvényes összeg kell · minimum '..A.NextBid(r,r.leader)..' DKP.') end
  r.sent=amount;r.leader={character=A.Viewer(),amount=amount}
  r.bids[A.Name(A.Viewer())]=r.leader
  if r.counting and r.seconds then r.ends=GetTime()+r.seconds end
 elseif kind=='PASS' then amount='pass';r.passed=true;if A.roundAuto then A.roundAuto.auto=false end
 else return end
 SendChatMessage(tostring(amount),'RAID')
 if A.Refresh then A.Refresh() end
 return true
end
