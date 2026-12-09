local function __m(value) local L=_G["ElvUI_GuildDKP_DocumentationLocale"];return L and L:Source(value)or value end
local _,A=...
local E=ElvUI[1];local T=A.Text;local W=A.ManagementWidgets
local panel
local function report(ok,err)
 if not ok then A.Message(A.FinanceError(err)) end
 if panel then panel.notice=ok and T('Művelet feldolgozva.','Operation processed.')or A.FinanceError(err) end
 return ok
end
local function session()
 local s=panel and panel.raid and A.StoredRaid(panel.raid)or A.Active();local current=A.Active()
 if panel and panel.mode=='LM' and current and panel.selected then local d=A.FindDrop(current,panel.selected);if d and d.auctionContext==current.id then return current end end
 return s
end
local function drop()local s=session();return s and panel and A.FindDrop(s,panel.selected)end
local function context(fn,...)
 local s=session();if not s then return report(nil,'NO_RAID') end
 return report(A.WithRaidLootSession(s.id,fn,...))
end
local function actions()
 local f=panel;local s=session();local d=drop();local r=s and s.round
 if f.mode=='LM' then return {
  {T('Licit indítása','Start auction'),function()if d then context(A.Start,d,s.lm.mode or 'DKP',s.lm.spec or 'MS')end end},
  {r and r.paused and T('Folytatás','Resume')or T('Szünet','Pause'),function()context(r and r.paused and A.ResumeAuction or A.PauseAuction)end},
  {'+10 s',function()context(A.ExtendAuction,false)end},
  {T('Teljes idő','Full duration'),function()context(A.ExtendAuction,true)end},
  {T('Lezárás','Finish'),function()context(A.Finish)end},
  {T('Megszakítás','Cancel'),function()context(A.CancelLMAuction)end},
  {T('Új üres kör','Fresh restart'),function()context(A.RestartLMAuction)end},
  {T('Kézi nyertes előnézet','Preview manual winner'),function()
   if not r then return end
   local selected
   for _,bid in ipairs(A.BidRows(r))do if A.Name(bid.character)==A.Name(f.winner or '')then selected=bid end end
   if not selected then return report(nil,'INVALID_RECIPIENT')end
   f.manualWinner={round=r.id,character=selected.character,amount=r.mode=='DKP' and selected.amount or 0,original=r.winner and r.winner.character or (A.BidRows(r)[1]or{}).character}
   f.notice=T('Előnézet: ','Preview: ')..(f.manualWinner.original or '?')..' -> '..selected.character..' · '..f.manualWinner.amount..' DKP'
  end},
  {T('Kézi döntés végrehajtása','Apply manual decision'),function()local p=f.manualWinner;if p and r and p.round==r.id then context(A.SelectManualWinner,p.character,f.reason:GetText());f.manualWinner=nil end end},
  {d and d.pending and d.pending.received and T('Elszámolás újrapróba','Retry settlement')or T('Natív loot átadása','Give native loot'),function()if d then if d.pending and d.pending.received then context(d.pending.remote and A.RetryRemoteDelivery or A.Commit,d)else context(A.Transfer,d)end end end},
  {T('Táskás trade előkészítése','Prepare bag trade'),function()if d then report(A.PrepareBagDelivery(s.id,d.id));f.notice=T('Tedd a kijelölt itemet a nyertes natív trade ablakába.','Place the selected item in the winner native trade window.')end end},
  {T('Item Normal','Item Normal'),function()if d then context(A.ClassifyLoot,d,'NM',f.reason:GetText())end end},
  {T('Item Heroic','Item Heroic'),function()if d then context(A.ClassifyLoot,d,'HC',f.reason:GetText())end end},
  {T('Loot feldolgozási sor','Loot processing queue'),function()A.OpenOperations('queue')end},
  {f.deliveryPreview and T('Kézi átadás megerősítése','Confirm manual delivery')or T('Kézi átadás előnézete','Preview manual delivery'),function()
   if not d then return end
   local target,cost=A.AwardTarget(s,d);if not target then return report(nil,'NO_RECIPIENT')end
   local why,err=A.RequiredReason(f.reason:GetText());if not why then return report(nil,err)end
   local p=f.deliveryPreview
   if p and p.drop==d.id and p.target==target and p.cost==cost and p.reason==why then
    report(A.AttestDelivery(s.id,d.id,why));f.deliveryPreview=nil
   else f.deliveryPreview={drop=d.id,target=target,cost=cost,reason=why};f.notice=T('Kézi igazolás előnézet: ','Manual attestation preview: ')..target..' · '..cost..T(' DKP. Újabb kattintással igazolod, hogy a tárgyat valóban átadtad.',' DKP. Click again to attest that the item was physically delivered.')end
  end},
 } end
 if f.mode=='RL' then return {
  {T('Raid indítása / sablon','Start raid / profile'),function()A.OpenOperations('raid')end},
  {T('Bossjutalom / DKP állapot','Boss reward / DKP status'),function()A.OpenOperations('boss')end},
  {T('Lootelőzmények','Loot history'),function()A.OpenHistory('LOOT')end},
  {T('Részvételi előzmények','Attendance history'),function()A.OpenHistory('ATTENDANCE')end},
  {T('Sikeres raid lezárása','Complete successful raid'),function()report(A.MarkRaidSuccess('MANUAL',s and s.successBoss,(s and s.size or '25')..' '..(f.finishMode or 'NM'),f.reason:GetText()))end},
  {T('Raid megszakítása','Abort raid'),function()local why,err=A.RequiredReason(f.reason:GetText());if not why then return report(nil,err)end;report(A.AbortRaid(why))end},
  {T('Célboss mód: ','Target mode: ')..(f.finishMode or 'NM'),function()f.finishMode=f.finishMode=='HC' and 'NM' or 'HC'end},
  {T('Tank szerep rögzítése','Record tank role'),function()report(A.SetObservedRaidRole(f.character or '','TANK',f.reason:GetText()))end},
  {T('Healer szerep rögzítése','Record healer role'),function()report(A.SetObservedRaidRole(f.character or '','HEALER',f.reason:GetText()))end},
  {T('Bossjutalom jóváhagyása','Approve boss reward'),function()
   local key;for id,rev in pairs(s and s.rewardReviews or {})do if rev.state=='PENDING'then key=id;break end end
   local names={};for name in pairs(f.participants or {})do names[#names+1]=name end
   if key then report(A.ReviewBossReward(key,names,f.reason:GetText()))end
  end},
  {T('Main emlékeztető','Main reminder'),function()report(A.SendMainReminder())end},
  {T('DKP-karbantartás','DKP maintenance'),function()A.OpenRoleSettings('raid','finance')end},
  {T('Raidmátrix','Raid matrix'),function()A.OpenRoleSettings('raid','templates')end},
 }end
 if f.mode=='FINANCE' then return {
  {T('Kézi DKP-szerkesztő','Manual DKP editor'),function()A.OpenDKPSidekick(f)end},
  {T('Előnézet végrehajtása','Apply preview'),function()
   local p=A.AdminForm;local why=f.reason:GetText();p.reason=why
   if p.preview then report(A.ApplyFinancePreview(p.preview.id,why))
   elseif p.decay then report(A.ApplyDecay(p.decay,why));p.decay=nil
   elseif p.compensation then report(A.ApplyCompensation(p.compensation,why));p.compensation=nil end
  end},
  {T('Előnézet elvetése','Discard preview'),function()local p=A.AdminForm;p.preview=nil;p.decay=nil;p.compensation=nil end},
  {T('Karbantartás / új előnézet','Maintenance / new preview'),function()A.OpenRoleSettings('raid','finance')end},
  {T('Kérelmek','Requests'),function()A.OpenRoleSettings('raid','requests')end},
  {T('Mentés / import','Backup / import'),function()A.OpenRoleSettings('raid','backup')end},
  {T('Diagnosztika','Diagnostics'),function()A.OpenRoleSettings('raid','diagnostics')end},
 }end
 return {
  {T('Lootelőzmények','Loot history'),function()A.OpenHistory('LOOT')end},
  {T('Részvételi előzmények','Attendance history'),function()A.OpenHistory('ATTENDANCE')end},
  {T('Előző raid','Previous raid'),function()A.CycleLedgerRaid(-1)end},
  {T('Következő raid','Next raid'),function()A.CycleLedgerRaid(1)end},
  {T('Aktuális raid','Current raid'),function()f.raid=nil;f.selected=nil;f.page=1 end},
  {T('Frissítés','Refresh'),function()if s and not A.sim then A.Transmit('LEDGER_REQUEST',{session=s.id,epoch=s.roles.epoch,after=0},'WHISPER',s.roles.lm)end end},
  {T('Kijelölt loot kezelése','Manage selected loot'),function()f.mode='LM'end},
 }
end
function A.CycleLedgerRaid(offset)
 local rows={};for id,s in pairs(A.ActiveBook().raids or {})do rows[#rows+1]={id=id,at=s.startedAt or 0}end
 table.sort(rows,function(a,b)return a.at==b.at and a.id<b.id or a.at<b.at end)
 local position=1;local s=session();for i,r in ipairs(rows)do if s and r.id==s.id then position=i end end
 if #rows>0 then panel.raid=rows[(position-1+offset)%#rows+1].id;panel.selected=nil;panel.page=1 end
end
local function make()
 local f=W.window('management',T('Raid vezérlő','Raid controls'),880,636);panel=f
 f.mode='LM';f.page=1;f.participants={}
 local tabs={{'RL','RL'},{'LM','Loot Master'},{'LEDGER',T('Raidloot','Raid loot')},{'FINANCE','DKP'}}
 f.tabs={};for i,v in ipairs(tabs)do local page=v[1];f.tabs[i]=W.button(f,14+(i-1)*174,-40,166,v[2],function()f.mode=page;f.page=1;f.notice=nil end);f.tabs[i].page=page end
 W.button(f,710,-40,154,T('Raid / DKP kezelés','Raid / DKP actions'),function()A.OpenOperations(f.mode=='LM'and 'unclaimed'or f.mode=='FINANCE'and 'finance'or 'raid')end)
 f.status=W.label(f,16,-77,848);f.status:SetHeight(44);f.status:SetWordWrap(true)
 f.listHeading=W.label(f,16,-125,505)
 f.detail=W.label(f,540,-125,322)
 A.StyleFont(f.listHeading,'gold');A.StyleFont(f.detail,'gold')
 f.listSection=A.RuntimeSection(f,8,-140,520,335,f.listHeading)
 f.detailSection=A.RuntimeSection(f,532,-140,340,335,f.detail)
 f.rows={};for i=1,10 do
  local index=i;local row=W.button(f,14,-148-(i-1)*29,510,'',function()
   local r=f.visible[index];if not r then return end
   if f.mode=='RL'then f.detailPage=1;f.character=r.name;local key=A.Name(r.name);f.participants[key]=not f.participants[key]or nil
   elseif r.id then f.selected=r.id;f.notice=nil end
  end);row:SetHeight(27);row.caption:SetWidth(490);row.caption:SetJustifyH('LEFT');row.caption:SetWordWrap(false)
  row.item=W.label(row,8,-7,229);row.status=W.label(row,244,-7,77);row.recipient=W.label(row,326,-7,98);row.price=W.label(row,430,-7,73)
  row.item.mgdkpNoTranslation=true;row.recipient.mgdkpNoTranslation=true
  row:SetScript('OnEnter',function(self)local entry=f.visible[index];if entry and entry.loot then GameTooltip:SetOwner(self,'ANCHOR_RIGHT');GameTooltip:SetHyperlink('item:'..entry.loot.item);GameTooltip:Show()end end)
  row:SetScript('OnLeave',function()GameTooltip:Hide()end)
  f.rows[i]=row
 end
 f.bidPrevious=W.button(f,744,-121,54,'<',function()if f.mode=='RL'then f.detailPage=math.max(1,(f.detailPage or 1)-1)else f.bidPage=math.max(1,(f.bidPage or 1)-1)end end)
 f.bidNext=W.button(f,802,-121,54,'>',function()if f.mode=='RL'then f.detailPage=(f.detailPage or 1)+1 else f.bidPage=(f.bidPage or 1)+1 end end)
 f.details={};f.bidButtons={};for i=1,12 do
  local index=i;f.details[i]=W.label(f,542,-151-(i-1)*23,318);f.details[i]:SetHeight(22)
  local button=W.button(f,538,-147-(i-1)*23,324,'',function()local target=f.bidTargets and f.bidTargets[index];if target then f.winner=target;f.manualWinner=nil;f.notice=T('Kijelölt ajánlat: ','Selected bid: ')..target end end)
  button:SetHeight(22);button:SetAlpha(.2);button:Hide();f.bidButtons[i]=button
 end
 f.previous=W.button(f,14,-445,94,'<',function()f.page=math.max(1,f.page-1)end)
 f.next=W.button(f,112,-445,94,'>',function()f.page=f.page+1 end)
 f.pageLabel=W.label(f,218,-451,310)
 f.reasonLabel=W.label(f,16,-484,158,T('Kötelező indok','Required reason'))
 f.reason=W.edit(f,178,-478,686,'',function(v)if A.AdminForm.reason~=v then A.InvalidateFinanceDraft()end;A.AdminForm.reason=v end)
 f.reason:SetScript('OnTabPressed',function(self)self:ClearFocus()end)
 f.buttons={};for i=1,15 do local index=i
  local button=W.button(f,14+((i-1)%5)*172,-510-math.floor((i-1)/5)*30,164,'',function()local a=actions()[index];if a then a[2]()end end)
  button:SetHeight(26);f.buttons[i]=button
  button.caption:SetWidth(152);button.caption:SetWordWrap(false)
  button:SetScript('OnEnter',function(self)GameTooltip:SetOwner(self,'ANCHOR_RIGHT');GameTooltip:SetText(self.caption:GetText(),.85,.85,.85);GameTooltip:Show()end)
  button:SetScript('OnLeave',function()GameTooltip:Hide()end)
  button:HookScript('OnHide',function()GameTooltip:Hide()end)
 end
 f.noticeLabel=W.label(f,16,-606,848);f.noticeLabel:SetWordWrap(true);f.noticeLabel:SetHeight(26)
 f:SetScript('OnUpdate',function(_,elapsed)f.elapsed=(f.elapsed or 0)+elapsed;if f.elapsed>.2 then f.elapsed=0;A.RefreshCommandCenter()end end)
 return f
end
function A.RefreshCommandCenter()
 local f=panel;if not f or not f:IsShown()then return end
 local s=session();local d=drop();local r=s and s.round
 f.status:SetText(s and (s.name..' '..s.difficulty..' · '..(s.phase or '')..__m(' · RL: ')..(s.roles and s.roles.rl or s.host)..__m(' / LM: ')..(s.roles and s.roles.lm or s.host))or T('Nincs futó addon-raid. Raid indítása / sablon: válassz mentett sablont. Automatikus DKP-hoz indíts addon-raidet.','No addon raid running. Start raid / profile: choose a saved profile. Automatic DKP requires a running addon raid.'))
 if s and s.recoveryRequired then f.status:SetText(T('Az LM helyi licitadata hiányzik. Az RL ellenőrzött helyreállítása szükséges az RL beállításokban.','LM local auction data is missing. RL must review recovery in RL settings.'))end
 local rows,details={},{};f.bidTargets={}
 f.listHeading:SetText(T('Epic loot · példány / átvevő / állapot / ár','Epic loot · copy / recipient / status / price'))
 f.detail:SetText(T('Licit és átadás','Auction and delivery'))
 if f.mode=='RL' then
  local snapshot=A.GuildDKPSnapshot()
  f.listHeading:SetText(T('Raidtagok · kijelölés bossjutalomhoz','Raid members · select boss reward recipients'))
  for key,m in pairs(A.GetRoster())do
   local bank=snapshot.characters[A.Name(m.name)]or snapshot.resolve(m.name);rows[#rows+1]={name=m.name,text=(f.participants[key]and '[x] 'or '[ ] ')..m.name..' · '..(bank and bank.bank or '?')..' · '..(bank and tostring(bank.net)or '?')..' DKP'}
  end
  table.sort(rows,function(a,b)return a.name<b.name end)
  details[#details+1]=T('Kijelölt karakter: ','Selected character: ')..(f.character or '-')
  if f.character then
   local resolved=snapshot.characters[A.Name(f.character)]or snapshot.resolve(f.character);local bank=resolved and resolved.bank
   local roles=s and s.bonusState and (s.bonusState.roles or {})[bank]or {}
   details[#details+1]='Bank: '..(bank or '?')..' · '..(roles.TANK and 'TANK 'or '')..(roles.HEALER and 'HEALER'or '')
   details[#details+1]=T('Megfigyelt használat / közös bank','Observed uses / shared bank')
   for _,row in ipairs(A.ConsumptionSummary(f.character,s))do
    details[#details+1]=row.name..': '..(row.count or '?')..' / '..(row.bankCount or '?')
   end
   details[#details+1]=T('? = nincs megfigyelt használat; hiányos lehet.','? = no observed use; coverage may be incomplete.')
  end
  if s then local gate=A.CompletionGate(s);details[#details+1]='HC: '..gate.heroic..' / '..gate.minimum..' · '..(gate.met and T('feltétel teljesült','requirement met')or T('még nem teljesült','requirement not met'))end
  details[#details+1]=T('Siker pillanata: ','Success captured: ')..(s and s.success and tostring(s.success.at)or '-')
  details[#details+1]=T('Kill dedup: ','Kill dedup: ')..(s and s.dedupCoverage or 'SESSION_ONLY')
  for key,rev in pairs(s and s.rewardReviews or {})do if rev.state=='PENDING'then details[#details+1]='REVIEW: '..key;details[#details+1]=#rev.rows..T(' jogosult bank',' eligible banks')end end
  for _,batch in pairs(s and s.rewardState and s.rewardState.batches or {})do if not batch.done then
   local left=0;for _,row in ipairs(batch.rows)do if not row.done then left=left+1 end end
   details[#details+1]=batch.reason..' · '..left..T(' függő',' pending')
  end end
 elseif f.mode=='FINANCE' then
  f.listHeading:SetText(T('Műveleti előnézet / N és B változás','Operation preview / net and gross changes'))
  f.detail:SetText(T('Feldolgozási sor','Processing queue'))
  local form=A.AdminForm;local p=form.preview
  if p then for _,row in ipairs(p.rows)do rows[#rows+1]={text=row.bank..': N '..row.beforeN..' -> '..row.net..' / B '..row.beforeB..' -> '..row.gross}end
  elseif form.decay then for _,row in ipairs(form.decay.rows)do rows[#rows+1]={text=row.bank..': N '..row.old..' -> '..row.new..' / B '..row.gross}end
  elseif form.compensation then for _,row in ipairs(form.compensation.rows)do rows[#rows+1]={text=row.bank..': N '..row.beforeN..' -> '..row.afterN..' / B '..string.format('%+d',row.deltaB)}end end
  local finance=A.FinanceState();for i=#finance.order,math.max(1,#finance.order-10),-1 do local op=finance.operations[finance.order[i]];details[#details+1]=op.bank..' · '..op.state..' · '..(op.error or op.kind)end
  if p and p.batch then details[#details+1]='BATCH: '..p.batch.state end
 else
  local processing=f.mode=='LM'and A.LMProcessingRows and A.LMProcessingRows(s)
  if processing then f.listHeading:SetText(T('Loot feldolgozás · példány / átvevő / állapot / ár','Loot processing · copy / recipient / status / price'))end
  for _,row in ipairs(processing or A.EpicRows(s and s.id,f.mode=='LM'))do
   rows[#rows+1]={id=row.id,loot=row,text=(row.label or 'item:'..row.item)}
  end
  if f.mode=='LM' and r then
   local phase,left=A.RoundTimeState(s)
   details[#details+1]=(r.spec or '')..' '..r.mode..' · '..tostring(phase)..' · '..math.ceil(left or 0)..' s'
   local bids=A.BidRows(r);f.bidPage=math.max(1,math.min(f.bidPage or 1,math.max(1,math.ceil(#bids/5))))
   for index=(f.bidPage-1)*5+1,math.min(f.bidPage*5,#bids)do local bid=bids[index]
    details[#details+1]=bid.character..' · '..bid.amount..(bid.allIn and ' ALL-IN'or '')
    f.bidTargets[#details]=bid.character
    local warnings=r.warnings and r.warnings[A.Name(bid.character)]or {}
    if warnings[1]then local warning=warnings[1];details[#details+1]='! '..warning.code..' ('..warning.source..')'end
   end
   if f.bidRound~=r.id then f.bidRound=r.id;f.winner=(bids[1]or{}).character;f.manualWinner=nil end
   f.detail:SetText(T('Kattints egy ajánlatsorra: kézi nyertes','Click a bid row: manual winner'))
  end
  if d then
   details[#details+1]=T('Példány: ','Copy: ')..d.id:match('([^:]+)$')
   details[#details+1]=T('Őrző: ','Custodian: ')..(d.custodian or d.custody or '-')
   details[#details+1]=T('Átvevő: ','Recipient: ')..(d.winner or (A.AwardTarget(s,d))or '-')
   local progress=A.LootProgress(d)
   details[#details+1]=T('Átvétel: ','Receipt: ')..(progress.receipt=='CONFIRMED'and T('igazolt','confirmed')or T('nem igazolt','unconfirmed'))
   details[#details+1]=T('Kiosztás: ','Allocation: ')..({DELIVERED=T('átadva','delivered'),CLOSED=T('lezárva','closed'),SELECTED=T('átvevő kiválasztva','recipient selected'),PENDING=T('döntésre vár','awaiting decision')})[progress.allocation]
   details[#details+1]=T('DKP: ','DKP: ')..(progress.finance=='POSTED'and T('könyvelve: ','posted: ')..progress.cost or progress.finance=='HELD'and T('foglalt, még nincs könyvelve: ','held, not posted: ')..progress.cost or T('nincs könyvelve','not posted'))
   if d.pending then details[#details+1]=d.pending.received and T('Átvétel igazolt, könyvelés függő','Receipt confirmed; finance pending')or T('Átadásra vár','Awaiting delivery')end
  end
 end
 f.page=math.max(1,math.min(f.page,math.max(1,math.ceil(#rows/10))))
 f.visible={};for i,row in ipairs(f.rows)do
  local entry=rows[(f.page-1)*10+i];f.visible[i]=entry;row.caption:SetText(entry and entry.text or '')
  local loot=entry and entry.loot
  if loot then
   row.caption:Hide();row.item:Show();row.status:Show();row.recipient:Show();row.price:Show()
   row.item:SetText((loot.label or __m('item:')..loot.item)..((loot.quantity or 1)>1 and __m(' x')..loot.quantity or ''))
   row.status:SetText(loot.status=='WAIT'and A.LootProgress(loot).receipt=='CONFIRMED'and T('Átvéve','Received')or({WAIT=T('Vár','Waiting'),OPEN=T('Licit','Bidding'),WON=T('Nyertes','Winner'),AWARDED=T('Átadva','Delivered'),RESERVED=T('Foglalt','Reserved')})[loot.status]or loot.status)
   row.recipient:SetText(loot.winner or loot.custodian or '-')
   row.price:SetText((loot.heldCost>0 and '~'..loot.heldCost or tostring(loot.chargedCost))..__m(' DKP'))
  else row.caption:Show();row.item:Hide();row.status:Hide();row.recipient:Hide();row.price:Hide()end
  local surface=row.backdrop or row;local selected=entry and (entry.id==f.selected or entry.name and f.participants[A.Name(entry.name)])
  if surface.SetBackdropColor then if selected then surface:SetBackdropColor(.08,.18,.26,.98)else local shade=i%2==0 and .075 or .055;surface:SetBackdropColor(shade,shade,shade+.008,.98)end end
  if entry then row:Show()else row:Hide()end
 end
 local titles={'RL','Loot Master',T('Raidloot','Raid loot'),'DKP'}
 for i,tab in ipairs(f.tabs)do tab.caption:SetText(titles[i]);local surface=tab.backdrop or tab;if surface.SetBackdropBorderColor then if tab.page==f.mode then surface:SetBackdropBorderColor(118/255,184/255,231/255)else surface:SetBackdropBorderColor(.22,.24,.27)end end end
 f.reasonLabel:SetText(T('Kötelező indok','Required reason'))
 f.pageLabel:SetText(f.page..' / '..math.max(1,math.ceil(#rows/10))..' · '..#rows)
 local offset=0
 if f.mode=='RL'then local pages=math.max(1,math.ceil(#details/12));f.detailPage=math.max(1,math.min(f.detailPage or 1,pages));offset=(f.detailPage-1)*12;f.detail:SetText(T('Megfigyelés','Observations')..' · '..f.detailPage..' / '..pages)end
 for i,line in ipairs(f.details)do line:SetText(details[offset+i]or '')end
 for i,button in ipairs(f.bidButtons)do if f.bidTargets[i]then button:Show()else button:Hide()end end
 if f.mode=='RL' or f.mode=='LM' and r then f.bidPrevious:Show();f.bidNext:Show();f.detail:SetWidth(194)else f.bidPrevious:Hide();f.bidNext:Hide();f.detail:SetWidth(322)end
 local list=actions();for i,button in ipairs(f.buttons)do local entry=list[i];if entry then button.caption:SetText(entry[1]);button:Show()else button:Hide()end end
 f.noticeLabel:SetText(f.notice or (f.manualWinner and T('A kézi nyertes végrehajtása indokot és ellenőrzött előnézetet igényel.','Applying a manual winner requires a reason and reviewed preview.')or ''))
end
function A.OpenCommandCenter(mode)
 local f=panel or make();f.mode=mode or 'LM';f.page=1
 if f.mode~='LEDGER'then f.raid=nil end
 f.reason:SetText(A.AdminForm.reason or '');A.ShowManagementWindow(f);A.RefreshCommandCenter();return f
end
function A.SelectedManagementDrop()return session(),drop()end
local open=A.OpenRL
function A.OpenRL()
 local s=A.Active();if A.sim and s and s.protocol~=3 or s and s.protocol~=3 then return open()end
 return A.OpenCommandCenter('LM')
end
-- Launcher.lua owns the round minimap button and its gestures.
local last=0;local f=CreateFrame('Frame');f:SetScript('OnUpdate',function()
 if not A.settings or GetTime()-last<2 then return end;last=GetTime();A.InitializeMinimap()
 if A.minimapButton then if A.Prefs().minimapEnabled~=false then A.minimapButton:Show()else A.minimapButton:Hide()end end
end)
