local _,A=...
local startRound,submit,oldStart,oldFinish=A.StartRound,A.Submit,A.Start,A.Finish
local function modern() local s=A.Active();return s and s.protocol==3 and s end
local function now() return GetTime() end
local function archive(s,r,outcome)
 s.auctionHistory=s.auctionHistory or {}
 local record=A.Copy(r);record.outcome=outcome;record.closedAt=time();record.actor=A.Viewer()
 s.auctionHistory[r.id]=record
 s.auctionEvents=s.auctionEvents or {};s.auctionEvents[#s.auctionEvents+1]={round=r.id,outcome=outcome,at=time(),actor=A.Viewer(),winner=A.Copy(r.winner),selection=A.Copy(r.manualSelection),originalResult=A.Copy(r.originalResult)}
end
local function deadline(r,seconds,tie)
 r.ends=now()+seconds;r.expiresAt=time()+seconds;r.counting=true
 r.timerDuration=tie and seconds or math.max(r.timerDuration or r.seconds or seconds,seconds)
 if seconds>5 then r.lastAnnouncedSecond=nil end
 if tie then r.preparing=nil;r.prepEnds=nil;r.prepExpiresAt=nil end
end
function A.AnnounceAuctionTimer(r,initial)
 local seconds=math.max(0,math.ceil((r.ends or now())-now()))
 if seconds==0 then return end
 local message=initial and A.Text('A licit lezárása megkezdődött: '..seconds..' másodperc.','The auction is closing in '..seconds..' seconds.',true)or
  A.Text('A licit zárásáig '..seconds..' másodperc.',seconds..' seconds until the auction closes.',true)
 A.AnnounceLM('[GuildDKP] '..message)
end
function A.StartRound(s,drop,mode,spec,price,at)
 local r,err=startRound(s,drop,mode,spec,price,at)
 if not r or s.protocol~=3 then return r,err end
 r.modern=true;r.eligible={};r.responses={};r.characterBanks={}
 for key,m in pairs(s.roster) do
  local bank=A.Bank(m.name);local value=mode~="ROLL"and A.BankBalance(bank)or nil
  r.characterBanks[A.Name(m.name)]=bank
  if mode=='ROLL' or value~=nil and (A.AvailableDKP(bank,value) or 0)>=r.opening then r.eligible[mode=='ROLL'and A.Name(m.name)or bank]=true
  elseif value==nil and mode=='DKP' then r.eligibilityIncomplete=true end
 end
 local delay=A.Number(price.initialDelay or s.lm.initialDelay or 10,0,120) or 10
 r.mainRemaining=r.seconds;r.timerDuration=r.seconds
 if delay>0 then
  r.preparing=true;r.prepEnds=at+delay;r.prepExpiresAt=time()+delay;r.ends=nil;r.expiresAt=nil;r.counting=false
 else deadline(r,r.seconds) end
 return r
end
function A.Submit(s,book,character,bank,kind,amount,channel,at)
 local r=s.round
 if r and r.modern then
  if r.paused then return nil,A.Text('A licit szünetel.','The auction is paused.') end
  if kind~='ROLL' and channel~='chat' and not A.sim then return nil,A.Text('Licit kizárólag raidchatben fogadható.','Bids are accepted only in raid chat.') end
  local key=A.Name(bank);local balance=book.balance[key]
  if r.mode=='DKP'and kind~='PASS' and r.characterBanks and r.characterBanks[A.Name(character)]and r.characterBanks[A.Name(character)]~=key then return nil,A.BankError('IDENTITY_CHANGED')end
  if r.mode=='DKP' and (kind=='BID' or kind=='ALLIN') and balance==nil then return nil,A.Text('A DKP-fedezet ismeretlen.','DKP funds are unknown.') end
  local leader=A.BidRows(r)[1]
  local value=kind=='ALLIN' and balance or tonumber(amount)
  local equal=leader and leader.bank~=key and value==leader.amount and value==balance and leader.allIn and leader.availableAtBid==leader.amount
  if equal and r.phase=='OPEN' and s.roster[A.Name(character)] and not r.passed[key] and not (r.bids[key] and A.Name(r.bids[key].character)~=A.Name(character)) and (not r.ends or at<r.ends) then
   r.bids[key]={character=character,bank=key,amount=value,channel=channel,allIn=true,availableAtBid=balance}
   if r.ends then r.ends=math.max(r.ends,at+5);r.expiresAt=time()+r.ends-at end
   r.responses[key]=true;A.Touch(s);return true
  end
 end
 local ok,err=submit(s,book,character,bank,kind,amount,channel,at)
 if ok and r and r.modern then
  local key=A.RoundParticipantKey(r,character,bank);r.responses[key]=true
  if r.bids[key] and r.mode=='DKP' then
   r.bids[key].availableAtBid=book.balance[key];r.bids[key].allIn=r.bids[key].amount==book.balance[key]
  end
  if r.ends then r.expiresAt=time()+math.max(0,r.ends-at) end
 end
 return ok,err
end
function A.ItemLootMode(drop)
 if drop.lootMode=='HC' or drop.lootMode=='NM' then return drop.lootMode end
 local s=A.Active();if not s then return end
 local found={}
 for _,provider in ipairs({A.Prefs().catalog or 'Merfin','Atlas'}) do
  for _,row in ipairs(A.RaidCatalog(provider,s.name,'ALL') or {}) do
   if row.item==drop.item then
    for mode,value in pairs(row.modes or {}) do
     local text=type(value)=='string' and value or mode
     if tostring(text):find('HC',1,true) or tostring(text):lower():find('heroic',1,true) then found.HC=true
     elseif tostring(text):find('NM',1,true) or tostring(text):lower():find('normal',1,true) then found.NM=true end
    end
   end
  end
 end
 if found.HC and not found.NM then return 'HC' end
 if found.NM and not found.HC then return 'NM' end
end
function A.ClassifyLoot(drop,mode,reason)
 if not A.IsHost() or not modern() or mode~='HC' and mode~='NM' then return nil,'NO_AUTHORITY' end
 local why,err=A.RequiredReason(reason);if not why then return nil,err end
 if drop.pending or drop.status=='AWARDED' then return nil,'BUSY' end
 drop.lootMode=mode;drop.classification={actor=A.Viewer(),reason=why,at=time()};A.Touch(A.Active());A.Publish(drop);return true
end
function A.Start(drop,mode,spec,override)
 local s=modern();if not s then return oldStart(drop,mode,spec,override) end
 if not A.IsHost() or not drop or not s.active or s.round or drop.pending or drop.custodyPending or drop.status=='AWARDED' then return nil,'BUSY' end
 if A.GuildBankBoEProtected(drop) then return nil,'GUILD_BANK' end
 if not A.sim and not drop.heldId and not A.LMItemAllowed(drop.item)and not(A.ProfilePhysicalLootVerified and A.ProfilePhysicalLootVerified(s,drop))then return nil,'UNKNOWN_LOOT'end
 mode=mode or s.lm.mode;spec=spec or s.lm.spec or 'MS'
 if mode=='MIXED' then
  local lootMode=A.ItemLootMode(drop)
  if not lootMode then return nil,A.Text('Az LM válassza ki a tárgy eredeti Normal/Heroic módját.','The LM must classify the original Normal/Heroic item mode.') end
  mode=lootMode=='HC' and 'DKP' or 'ROLL'
 end
 local price={opening=s.lm.opening or 10,step=s.lm.step or 10,seconds=s.lm.seconds or 25,maximum=s.lm.maximum or 0,initialDelay=s.lm.initialDelay or 10}
 for k,v in pairs(override or {}) do price[k]=v end
 local r,err=A.StartRound(s,drop,mode,spec,price,now());if not r then return nil,err end
 s.lastAuction={drop=drop.id,mode=mode,spec=spec,opening=r.opening,step=r.step,maximum=r.maximum,seconds=r.seconds,initialDelay=price.initialDelay}
 drop.started=true;drop.noWinner=nil;drop.unclaimedDE=nil
 A.Publish(drop,nil,true);if A.RevealRound then A.RevealRound() end
 local link=drop.label or A.Label(drop.item)
 local message
 if mode=='ROLL' then message=A.Text('Az '..link..' item '..spec..' rollja megkezdődött.','The '..spec..' roll for '..link..' has started.',true)
 else message=A.Text('Az '..link..' item '..spec..' licitálása megkezdődött. Minimum ár: '..r.opening..' DKP. Licitlépcső: '..r.step..' DKP.',
  'The '..spec..' auction for '..link..' has started. Minimum price: '..r.opening..' DKP. Bid step: '..r.step..' DKP.',true) end
 A.AnnounceLM('[GuildDKP] '..message)
 if not r.preparing then A.AnnounceAuctionTimer(r,true)else A.AnnounceLM('[GuildDKP] '..A.Text('Előkészítés: '..math.ceil(r.prepEnds-now())..' másodperc.','Preparation: '..math.ceil(r.prepEnds-now())..' seconds.',true))end
 return r
end
function A.PauseAuction()
 local s=modern();local r=s and s.round
 if not A.IsHost() or not r or r.phase=='AWARD' or r.paused then return nil,'INVALID_OPERATION' end
 r.pausePart=r.preparing and 'PREP' or r.phase
 r.remaining=math.max(0,((r.preparing and r.prepEnds or r.ends) or now())-now())
 r.paused=true;r.ends=nil;r.expiresAt=nil;r.prepEnds=nil;r.prepExpiresAt=nil;A.Touch(s);A.Publish()
 A.AnnounceLM('[GuildDKP] '..A.Text('A licit szünetel.','The auction is paused.',true));return true
end
function A.ResumeAuction()
 local s=modern();local r=s and s.round
 if not A.IsHost() or not r or not r.paused then return nil,'INVALID_OPERATION' end
 r.paused=nil
 if r.pausePart=='PREP' then r.prepEnds=now()+r.remaining;r.prepExpiresAt=time()+r.remaining
 else deadline(r,r.remaining) end
 r.pausePart=nil;A.Touch(s);A.Publish()
 if not r.preparing then A.AnnounceAuctionTimer(r,false)end;return true
end
function A.ExtendAuction(full)
 local s=modern();local r=s and s.round
 if not A.IsHost() or not r or r.phase=='AWARD' or not (r.preparing or r.paused or r.ends and r.ends>now()) then return nil,'INVALID_OPERATION' end
 local value=r.preparing and (r.mainRemaining or r.seconds) or r.paused and r.remaining or math.max(0,r.ends-now())
 value=full and math.max(value,r.seconds) or value+10
 if r.preparing then r.mainRemaining=value
 elseif r.paused then r.remaining=value
 else deadline(r,value) end
 if value>(r.timerDuration or r.seconds)then r.timerDuration=value end
 if not r.preparing and not r.paused then A.AnnounceAuctionTimer(r,false)end
 A.Touch(s);A.Publish();return true
end
function A.SelectManualWinner(bank,reason)
 local s=modern();local r=s and s.round
 if not A.IsHost() or not r then return nil,'INVALID_OPERATION' end
 local drop=A.FindDrop(s,r.drop)
 if not drop or drop.pending or drop.status=='AWARDED' then return nil,'BUSY' end
 local why,err=A.RequiredReason(reason);if not why then return nil,err end
 local participant;local bid
 for key,row in pairs(r.bids)do if A.Name(row.character)==A.Name(bank)then participant=key;bid=row;break end end
 if not bid then participant=A.Name(bank);bid=r.bids[participant]end
 if not bid then return nil,'INVALID_WINNER' end
 r.manualSelection={key=participant,bank=bid.bank,character=bid.character,amount=bid.amount,reason=why,actor=A.Viewer(),at=time()}
 if r.phase=='AWARD' then r.phase='OPEN';r.winner=nil;A.Finish() end
 A.Touch(s);A.Publish();return r.manualSelection
end
function A.Finish()
 local s=modern();if not s then return oldFinish() end
 if not A.IsHost() or not s.round then return nil,'NO_AUTHORITY' end
 local r=s.round;local drop=A.FindDrop(s,r.drop)
 if r.phase=='AWARD' then return end
 if r.manualSelection and r.bids[r.manualSelection.key or r.manualSelection.bank] then
  r.originalResult=A.Copy(A.BidRows(r)[1]);r.winner=A.Copy(r.bids[r.manualSelection.key or r.manualSelection.bank]);r.phase='AWARD';drop.status='WON';drop.manualDecision=A.Copy(r.manualSelection)
 else A.CloseRound(s,now()) end
 if s.round and r.phase=='TIE' then
  deadline(r,20,true);local names={};for _,bid in pairs(r.tie)do names[#names+1]=bid.character end;table.sort(names)
  A.AnnounceLM('[GuildDKP] '..A.Text('Holtverseny '..(A.BidRows(r)[1]and A.BidRows(r)[1].amount or 0)..'. Döntő /roll: '..table.concat(names,', ')..'.',
   'Tie at '..(A.BidRows(r)[1]and A.BidRows(r)[1].amount or 0)..'. Tie-break /roll: '..table.concat(names,', ')..'.',true))
  A.AnnounceAuctionTimer(r,false)
 elseif s.round and r.winner then
  r.ends=nil;r.expiresAt=nil;r.preparing=nil;r.prepEnds=nil;r.paused=nil
  local bank=r.winner.bank;local cost=r.mode=='DKP' and r.winner.amount or 0
  A.ActiveBook().fundReservations=A.ActiveBook().fundReservations or {}
  local resolved=cost>0 and A.ResolveBank(r.winner.character,true)
  if cost>0 and resolved and resolved.bank==bank then A.ActiveBook().fundReservations[drop.id]={bank=bank,cost=cost,state='HELD',target=r.winner.character,session=s.id} end
  drop.winner=r.winner.character;drop.cost=cost
  A.ObserveResultAuthorization(s)
  archive(s,r,'RESULT')
  local winner=r.winner.character;local item=drop.label or A.Label(drop.item)
  local message=r.mode=='DKP' and A.Text('A licit lezárult. '..winner..' megnyerte ezt: '..item..', '..cost..' DKP-ért.',
   'Auction closed. '..winner..' won '..item..' for '..cost..' DKP.',true) or A.Text('A licit lezárult. '..winner..' megnyerte ezt: '..item..', '..r.winner.amount..'-es rollal.',
   'Auction closed. '..winner..' won '..item..' with a roll of '..r.winner.amount..'.',true)
  A.AnnounceLM('[GuildDKP] '..message)
 else
  drop.noWinner=true;drop.disposition=s.lm.noWinner or 'MANUAL';drop.unclaimedDE=(drop.disposition=='DE' or drop.disposition=='DISENCHANT') or nil
  archive(s,r,'NO_WINNER')
  A.AnnounceLM('[GuildDKP] '..A.Text('A kör lezárult: nincs licitáló.','Auction closed: no bidders.',true))
  if drop.custody=='LM' and drop.disposition=='DE' and A.GetRoster()[A.Name(s.lm.disenchanter)] then
   A.AssignUnclaimedLoot(drop,s.lm.disenchanter,'DE',A.Text('Nincs érvényes ajánlat; DE szabály.','No valid bids; DE policy.',true))
  end
 end
 A.Touch(s);A.Publish(drop,nil,true);return r
end
local cancel=A.CancelLMAuction
function A.CancelLMAuction()
 local s=modern();if not s then return cancel() end
 local r=s.round;local drop=r and A.FindDrop(s,r.drop)
 if not A.IsHost() or not r or not drop or drop.pending or drop.custodyPending or A.ActiveBook().seen[drop.id..':AWARD'] then return nil,'BUSY' end
 archive(s,r,'CANCELLED');s.round=nil;drop.status='WAIT';drop.started=nil;drop.winner=nil;drop.cost=nil;drop.unclaimedDE=nil
 if A.ActiveBook().fundReservations and A.ActiveBook().fundReservations[drop.id] then A.ActiveBook().fundReservations[drop.id].state='RELEASED' end
 A.AnnounceLM('[GuildDKP] '..A.Text('A licit megszakítva.','The auction was cancelled.',true));A.Touch(s);A.Publish(drop,nil,true);return true
end
function A.RestartModernAuction()
 local s=modern();local old=s and s.lastAuction
 if not A.IsHost() or not old then return nil,'INVALID_OPERATION' end
 local drop=A.FindDrop(s,old.drop)
 if not drop or drop.pending or drop.custodyPending or drop.status=='AWARDED' or A.ActiveBook().seen[drop.id..':AWARD'] then return nil,'BUSY' end
 if s.round and s.round.phase=='AWARD' then return nil,'BUSY' end
 if s.round then A.CancelLMAuction() end
 s.round=nil;drop.started=nil;return A.Start(drop,old.mode,old.spec,old)
end
function A.RoundTimeState(s)
 local r=s and s.round;if not r then return nil end
 if r.paused then return 'PAUSED',r.remaining or 0 end
 if r.preparing then return 'PREP',math.max(0,(r.prepEnds or now())-now()) end
 if r.phase=='AWARD' then return 'RESULT',0 end
 if r.phase=='CLOSED' or r.ends and r.ends<=now() then return 'EXPIRED',0 end
 if r.ends then return r.phase,math.max(0,r.ends-now()) end
 return 'WAIT',0
end
function A.CheckEarlyClose()
 local s=modern();local r=s and s.round
 if not A.IsHost() or not s.lm.earlyClose or not r or r.preparing or r.paused or r.phase~='OPEN' or r.eligibilityIncomplete then return false end
 local count=0
 for bank in pairs(r.eligible) do count=count+1;if not r.responses[bank] then return false end end
 if count>0 and #A.BidRows(r)==1 then A.Finish();return true end
 return false
end
function A.AuctionWorkflowTick()
 local s=modern();local r=s and s.round
 if not A.IsHost() or not r or r.paused then return end
 if r.preparing and r.prepEnds and now()>=r.prepEnds then
  r.preparing=nil;r.prepEnds=nil;r.prepExpiresAt=nil;deadline(r,r.mainRemaining or r.seconds);A.Touch(s);A.Publish();A.AnnounceAuctionTimer(r,true)
 end
 if not r.preparing and r.ends then local left=math.ceil(r.ends-now());if left>0 and left<=5 and r.lastAnnouncedSecond~=left then r.lastAnnouncedSecond=left;A.AnnounceAuctionTimer(r,false)end end
 if not r.preparing then A.CheckEarlyClose() end
end
local restart=A.RestartLMAuction
function A.RestartLMAuction() if modern() then return A.RestartModernAuction() end;return restart() end
