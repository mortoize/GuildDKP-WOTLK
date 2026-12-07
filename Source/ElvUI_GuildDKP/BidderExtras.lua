local function __m(value) local L=_G["ElvUI_GuildDKP_DocumentationLocale"];return L and L:Source(value)or value end
local _,A=...
function A.BidWinPending(id)
 for _,pending in pairs(A.provisionalBidWins or {})do if pending.item==id then return true end end
 local expiry=A.pendingBidWins and A.pendingBidWins[id]
 if expiry and expiry>GetTime() then return true end
 if expiry then A.pendingBidWins[id]=nil end
 return false
end
function A.UpdateProvisionalWins(session)
 if A.sim or not session or session.protocol~=3 then return end
 A.provisionalBidWins=A.provisionalBidWins or {}
 for _,d in ipairs(session.drops)do
  local winner=d.winner or session.round and session.round.drop==d.id and session.round.winner and session.round.winner.character
  if d.status=='WON' and A.Name(winner)==A.Name(A.Viewer())then
   A.provisionalBidWins[d.id]={item=d.item,session=session.id}
   if A.roundAuto and session.round and A.roundAuto.id==session.round.id then A.roundAuto.auto=false end
  else A.provisionalBidWins[d.id]=nil end
  if d.status=='AWARDED' and winner then A.RecordBidWin(d.id,d.item,winner)end
 end
end
function A.RecordBidWin(key,id,winner)
 id=A.ItemID(id)
 if A.sim or not A.saved or type(key)~='string' or #key==0 or #key>256 or not id or type(winner)~='string' or A.Name(winner)=='' or A.Name(winner)~=A.Name(A.Viewer()) then return false end
 if A.provisionalBidWins then A.provisionalBidWins[key]=nil end
 local seen=A.saved.bidWinSeen or {keys={},order={}};A.saved.bidWinSeen=seen
 if seen.keys[key] then return false end
 if #seen.order>=128 then seen.keys[table.remove(seen.order,1)]=nil end
 seen.keys[key]=true;seen.order[#seen.order+1]=key
 if not A.IsOtherRaidLoot(id) then
  A.pendingBidWins=A.pendingBidWins or {};A.pendingBidWins[id]=GetTime()+120
 end
 local s=A.PlayerSession();local r=s and s.round
 if r and r.item==id and A.roundAuto and A.roundAuto.id==r.id then A.roundAuto.auto=false end
 if A.InvalidateCatalogScan then A.InvalidateCatalogScan() end
 if A.watchInlineEditor and A.watchInlineEditor.id==id and A.watchEditorWidget then
  for _,field in pairs(A.watchEditorWidget.editor.fields) do if field.ClearFocus then field:ClearFocus() end end
 end
 A.RemoveBidWatch(id,nil,true)
 -- Refresh only the consumer's relative view. Never clear the GearLens score cache.
 if A.StartCatalogScan then A.StartCatalogScan() end
 if A.NotifyBidderConfiguration then A.NotifyBidderConfiguration() end
 return true
end
function A.IsOtherRaidLoot(id)
 if not A.RaidItemAllowed(id) then return false end
 local name,_,_,_,_,_,_,_,location=GetItemInfo(id)
 if not name then return nil end
 return not location or location==''
end
function A.BidParticipation(id,spec,cacheOnly,owner)
 if not A.sim then
  local other=A.IsOtherRaidLoot(id)
  if other then
   -- Materials/tokens may be useful in multiple copies: gear ownership is not a veto.
   return {good=true,nonGear=true,state='LOOT',label='Raidtoken / alapanyag / egyéb loot'}
  elseif other==nil then
   A.RequestBidItem(id);return nil,'DATA'
  end
 end
 return A.BidUpgrade(id,spec,cacheOnly,owner)
end
function A.BidCountdownActive(s)
 local r=s and s.round
 return r and not r.paused and not r.preparing and (r.phase=='OPEN' or r.phase=='TIE') and r.ends~=nil and (not s.legacy or r.counting==true) or false
end
function A.ManualBidStep(rule)
 local s=A.PlayerSession();local r=s and s.round
 if not r or r.mode~='DKP' or r.phase~='OPEN' or A.BidderPassed(s,r) then return nil,'Nincs nyitott DKP-licit.' end
 if A.BidCountdownActive(s) and GetTime()>=r.ends then return nil,'A számláló lejárt.' end
 if not A.ValidBidRule(rule) then return nil,'Érvényes MIN / MAX / STEP szükséges.' end
 local participation=A.BidParticipation(r.item,r.spec)
 if not participation or not participation.good then return nil,'A raidloot még nem értékelhető.' end
 local balance=A.SpendableBidderBalance(s,true)
 if balance==nil then return nil,'Várakozás a nettó DKP-egyenlegre.' end
 if s.legacy and A.LegacyPeerPending(s) then return nil,'A vezető licit ellenőrzése folyamatban.' end
 local leader=s.legacy and r.leader or A.IsHost() and A.BidRows(r)[1] or r.leader
 local own=s.legacy and r.sent or A.reply and A.reply.round==r.id and A.reply.own
 local amount,status=A.BidDecision(rule,r,leader,type(own)=='number' and own or nil,balance)
 if not amount then return nil,({LIMIT='A következő licit a MAX vagy nettó DKP fölött lenne.',LEADING='Jelenleg te vezetsz.',WAIT='Az elküldött licitre várunk.'})[status] or 'Most nem küldhető új licit.' end
 local current=A.roundAuto;local override=A.Copy(rule)
 override.id=r.id;override.auto=current and current.id==r.id and current.auto==true or false
 A.roundAuto=override
 return A.SubmitPlayer('BID',amount,false)
end
function A.BidBarOptions()
 local function position() return A.BidBarPosition() end
 local function live() local s=A.PlayerSession();return s and s.round~=nil end
 local points={TOPLEFT='Bal felső',TOP='Fent',TOPRIGHT='Jobb felső',LEFT='Bal',CENTER='Közép',RIGHT='Jobb',BOTTOMLEFT='Bal alsó',BOTTOM='Lent',BOTTOMRIGHT='Jobb alsó'}
 return {type='group',name=function() return __m('Licitcsík · teszt és pozíció') end,order=4,args={
  help={type='description',order=1,width='full',name=function() return __m('Az ElvUI lootcsík méretű licitcsík tesztje különálló megjelenítés: nem indít licitet, rollt vagy chatüzenetet. A tesztgombok csak helyi állapotot módosítanak. Számlálás kizárólag az LM számláló gombbal indul. A csík húzható, helyzete karakterenként mentődik.') end},
  show={type='execute',name=function() return __m('Tesztcsík megjelenítése') end,order=2,disabled=live,func=function() A.ShowBidBarTest() end},
  hide={type='execute',name=function() return __m('Teszt elrejtése') end,order=3,func=function() A.HideBidBarTest() end},
  move={type='execute',name=function() return __m('Pozíció állítása · húzás') end,order=4,disabled=live,func=function() A.Prefs().bidBarLocked=false;A.ShowBidBarTest() end},
  lock={type='toggle',name=function() return __m('Pozíció zárolása') end,order=5,width='full',get=function() return A.Prefs().bidBarLocked==true end,set=function(_,v) A.Prefs().bidBarLocked=v end},
  anchor={type='select',name=function() return __m('Képernyőhorgony') end,order=6,values=points,
   get=function() return position().point end,
   set=function(_,v) local p=position();A.SetBidBarPosition(v,p.x,p.y,v) end},
  reset={type='execute',name=function() return __m('Csak a licitcsík helyzetének visszaállítása') end,order=9,width='full',func=function() A.ResetBidBarPosition() end},
  x={type='input',name=function() return __m('Vízszintes eltolás (X)') end,order=7,
   get=function() return tostring(position().x) end,
   set=function(_,v) local p=position();A.SetBidBarPosition(p.point,v,p.y,p.relative) end},
  y={type='input',name=function() return __m('Függőleges eltolás (Y)') end,order=8,
   get=function() return tostring(position().y) end,
   set=function(_,v) local p=position();A.SetBidBarPosition(p.point,p.x,v,p.relative) end},
 }}
end

-- One request per announced round/stage, independent of STATE table replacement.
local rollSeen,rollOrder={},{}
local function rollKey(r) return tostring(r.id)..'/'..tostring(r.phase)..'/'..tostring(r.tieGeneration or 0) end
function A.PlayerRolled(r)
 if not r then return false end
 if r.rolled or rollSeen[rollKey(r)]==true then return true end
 local s=A.PlayerSession();local who=A.Name(A.Viewer())
 if s and not s.legacy and r.mode=='ROLL'and r.phase=='OPEN'and A.reply and A.reply.round==r.id and type(A.reply.own)=='number'then return true end
 if r.phase=='TIE'then
  if r.finalists and type(r.finalists[who])=='number'then return true end
  local key=A.RoundParticipantKey(r,A.Viewer(),A.Bank(A.Viewer()));if r.tie and r.tie[key]and r.tie[key].roll then return true end
 end
 return false
end
function A.MarkPlayerRoll()
 local s=A.PlayerSession();local r=s and s.round
 if not r or not (r.mode=='ROLL' and r.phase=='OPEN' or r.phase=='TIE') then return end
 local key=rollKey(r)
 if not rollSeen[key] then
  if #rollOrder>=128 then rollSeen[table.remove(rollOrder,1)]=nil end
  rollSeen[key]=true;rollOrder[#rollOrder+1]=key
 end
 r.rolled=true
 if A.Refresh then A.Refresh() end
end
function A.CanPlayerRoll()
 local s=A.PlayerSession();local r=s and s.round
 if not r or r.paused or A.sim and A.sim.offline or A.PlayerRolled(r) then return false end
 if r.ends and (r.phase=='TIE' or A.BidCountdownActive(s)) and GetTime()>=r.ends then return false end
 if r.phase=='TIE' then
  local who=A.Name(A.Viewer())
  if r.finalists then return r.finalists[who]==true end
  local bid=r.tie and r.tie[A.RoundParticipantKey(r,A.Viewer(),A.Bank(A.Viewer()))]
  return bid and A.Name(bid.character)==who and not bid.roll or false
 end
 return r.phase=='OPEN' and r.mode=='ROLL' and not A.BidderPassed(s,r)
end
function A.RequestPlayerRoll()
 if not A.CanPlayerRoll() then return false end
 A.MarkPlayerRoll() -- before dispatch: repeated clicks/redraws cannot roll twice
 if A.sim then A.SimRoll() else RandomRoll(1,100) end
 if A.Refresh then A.Refresh() end
 return true
end

function A.SetRoundRollAuto(enabled)
 local s=A.PlayerSession();local r=s and s.round
 if not r or not (r.mode=='ROLL' or r.phase=='TIE') then return false end
 if enabled and not A.CanPlayerRoll() then return false end
 local rule=A.Copy(A.BidRule(r.item,r.spec));rule.id=r.id;rule.auto=enabled==true;A.roundAuto=rule
 if enabled then
  local info=A.BidParticipation(r.item,r.spec)
  if info and info.good then A.RequestPlayerRoll() end
 end
 if A.Refresh then A.Refresh() end
 return true
end
