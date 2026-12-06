local _, A = ...
local items = {
    trinket={id=50363,name="Deathbringer's Will",boss="Deathbringer Saurfang"},
    offspec={id=50685,name="Trauma",boss="Rotface"},
    ignore={id=50639,name="Blood-Soaked Saronite Stompers",boss="Lady Deathwhisper"},
    mount={id=50818,name="Invincible's Reins",boss="The Lich King"},
}

function A.StartModernSimulation(size,preset)
 preset=preset or 'SEPARATE';if not ({SEPARATE=true,SAME=true,EXTERNAL=true,DEBT=true,DELAY=true})[preset]then return nil,'INVALID_SIMULATION' end
 size=tonumber(size);if size~=10 and size~=25 then return nil,'INVALID_ROSTER_SIZE' end
 local realBook,realSettings,realSession=A.book,A.settings,A.session
 local sim={viewer='Tesztmortoize',settings=A.Settings(),book=A.Book(),reader=A.Book(),people={},gear={},demoItem=items.trinket.id,virtual=true}
 local roster={};local bankNames={}
 for i=1,size do
  local name=i==1 and sim.viewer or i==2 and 'Tesztlootmaster' or 'Teszt'..string.char(64+i)
  local key=A.Name(name);roster[key]={name=name,rank=i==1 and 2 or 0,online=true}
  bankNames[#bankNames+1]=key;sim.book.balance[key]=i==size and -10 or 200+i*10
 end
 sim.book.gross={};for bank,net in pairs(sim.book.balance)do sim.book.gross[bank]=math.max(0,net)+300 end
 sim.session=A.Session('SIM3:'..time()..':'..size,'Tesztlootmaster','ICC',tostring(size),roster)
 sim.preset=preset
 if preset=='SAME'then sim.session.roles=nil;sim.session.host=sim.viewer end
 if preset=='EXTERNAL'then
  sim.book.banks.tesztc=A.Name(sim.viewer);sim.book.balance.tesztc=nil;sim.book.gross.tesztc=nil
  sim.book.directory={tesztc={character='TesztC',bank=A.Name(sim.viewer),state='APPROVED',external=true}}
 end
 if preset=='DEBT'then sim.book.balance.tesztc=-30 end
 if preset=='DELAY'then sim.mirrorDelay=5 end
 local s=sim.session;s.protocol=3;s.configVersion=3;s.roles={rl=sim.viewer,lm=preset=='SAME'and sim.viewer or 'Tesztlootmaster',epoch=s.id};s.rolesAccepted=true
 s.size=tostring(size);s.phase='RUNNING';s.startedAt=time();s.mixedDifficulty=true;s.successBoss='The Lich King';s.autoSuccess=true
 s.lm=A.LMDefaults();s.lm.manualAuction=true;s.lm.initialDelay=10;s.lm.earlyClose=false;s.lm.mode='DKP'
 s.rewardPolicy={enabled=true,onlineOnly=true};s.rewardPolicies={}
 for _,mode in ipairs({'NM','HC'})do s.rewardPolicies[size..' '..mode]={enabled=true,boss=10,finish=mode=='HC' and 50 or 30,timing='BOSS',bossValues={},consumables={
  [40211]={enabled=true,stages={{count=0,dkp=0},{count=11,dkp=10}}}},bonuses={tank=20,healer=15}}
 end
 s.rewardState={bosses={},batches={},deferred={}};sim.book.raids={[s.id]=s};sim.book.live=s
 A.sim=sim;A.reply=nil;A.pending=nil;A.roundAuto=nil;A.notice=nil
 sim.settings.uiLanguage=realSettings.uiLanguage;sim.settings.announcementLanguage=realSettings.announcementLanguage
 local d=A.Drop(s,items.trinket.id,items.trinket.name,items.trinket.boss,'TRINKET')
 d.quality=4;d.quantity=1;d.custody='LM';d.custodian=s.roles.lm;d.observedAt=time();d.lootMode='HC'
 sim.book.heldLoot={[d.id]=A.Copy(d)};sim.settings.wishlist[d.item]={MS={min=10,max=150,step=10,auto=false}}
 sim.gear[d.item]={tesztmortoize={MS={good=true,pct=6.4,label='Fury +6.4%',state='U'}}}
 A.SimMirror()
 if A.OpenCommandCenter then A.OpenCommandCenter('LM')end
 assert(A.book==realBook and A.settings==realSettings and A.session==realSession,'simulation must not replace real persistence')
 return sim
end

local function addDrop(key)
    local item=items[key]
    local _,link=GetItemInfo(item.id)
    local drop=A.Drop(A.sim.session,item.id,link or item.name,item.boss,A.Category(item.id))
    local reserve=A.ReserveDrop(A.sim.settings,A.sim.session,drop)
    if reserve and reserve.auto then A.Transfer(drop,true) end
    A.Publish(drop)
    return drop
end

function A.SimMirror(force)
    local sim=A.sim
    if not sim or sim.offline then return end
    if sim.mirrorDelay and not force then sim.mirrorDue=sim.mirrorDue or GetTime()+sim.mirrorDelay;return end
    sim.mirrorDue=nil
    local reader, book=sim.reader,sim.book
    for _, entry in ipairs(book.loot) do
        if not reader.seen[entry.id] then
            reader.seen[entry.id]=true
            reader.loot[#reader.loot+1]=A.Copy(entry)
        end
    end
    reader.events,reader.balance,reader.banks=A.Copy(book.events),A.Copy(book.balance),A.Copy(book.banks)
    A.Refresh()
end

function A.SimReconnect()
    if not A.sim then return end
    A.sim.offline=false
    A.SimMirror()
    local round=A.sim.session.round
    if round then
        local bank=A.RoundParticipantKey(round,A.Viewer(),A.Bank(A.Viewer()))
        A.reply={round=round.id,ok=true,own=round.bids[bank] and round.bids[bank].amount,passed=round.passed[bank]}
    end
    A.Message("Szimulált visszatérés · a kimaradt loot és DKP látható.")
end

function A.SimToggleReader()
    if not A.sim then return end
    if A.sim.offline then A.SimReconnect()
    else
        A.sim.offline=true
        A.Message("Szimulált olvasó offline · az RL tovább tud osztani.")
    end
end

function A.StartSimulation(restart)
    if A.sim and not restart then
        A.OpenRL();A.OpenPlayer()
        return
    end
    local viewer="Tesztmortoize"
    local roster={}
    for _, name in ipairs({viewer,"Tesztalt","Tesztluna","Tesztarthas","Tesztmimir","Tesztkira"}) do
        roster[A.Name(name)]={name=name}
    end
    local sim={viewer=viewer,settings=A.Settings(),book=A.Book(),reader=A.Book(),people={},gear={},
        demoItem=items.trinket.id,session=A.Session("SIM:"..time(),viewer,"ICC","25 HC",roster)}
    A.sim=sim
    A.notice,A.reply,A.pending,A.autoAttempt,A.roundAuto=nil,nil,nil,nil,nil
    local person={displayName=viewer,id="demo-main"}
    sim.people.tesztmortoize,sim.people.tesztalt=person,person
    sim.book.banks.tesztalt="tesztmortoize"
    for _, name in ipairs({viewer,"Tesztluna","Tesztarthas","Tesztmimir","Tesztkira"}) do
        A.Adjust(sim.book,"seed:"..name,name,600,"Nyitóegyenleg",viewer,time())
    end
    sim.settings.wishlist[items.trinket.id]={MS={spec="MS",auto=true,min=10,max=150,step=20}}
    sim.settings.ignore[items.ignore.id]=true
    sim.settings.reserves[A.ItemKey(sim.session,items.mount.id)]={item=items.mount.id,
        character="Tesztalt",boss=items.mount.boss,cost=0,auto=false}
    sim.gear[items.trinket.id]={
        tesztmortoize={MS={good=true,pct=6.4,label="Fury +6.4%",state="U"}},
        tesztluna={MS={good=true,pct=9.2,label="MM +9.2%",state="U"}},
        tesztarthas={MS={good=true,pct=3.7,label="Blood +3.7%",state="C"}},
    }
    sim.gear[items.offspec.id]={
        tesztmortoize={OS={good=true,label="Holy · gear nélkül",state="M"}},
        tesztkira={OS={good=true,pct=4.5,label="Restoration +4.5%",state="C"}},
    }
    A.SimMirror()
    addDrop("trinket")
    addDrop("offspec")
    addDrop("ignore")
    A.OpenRL()
    A.OpenPlayer()
end

function A.StopSimulation()
    if not A.sim then return end
    A.sim=nil
    A.notice,A.pending,A.reply,A.autoAttempt,A.roundAuto=nil,nil,nil,nil,nil
    A.Refresh()
    A.RequestState()
end

function A.SimRound(mode)
    local sim=A.sim
    if not sim then return end
    if sim.session.round then return A.Message("A futó kört előbb zárd le és oszd ki, vagy töröld.") end
    local key=mode=="ROLL" and "offspec" or mode=="ANY" and "ignore" or "trinket"
    local item=items[key].id
    local drop
    for _, entry in ipairs(sim.session.drops) do
        if entry.item==item and entry.status=="WAIT" then drop=entry;break end
    end
    drop=drop or addDrop(key)
    sim.settings.autoMode=mode=="ROLL" and "OFF" or mode
    if mode=="ANY" then sim.settings.ignore[item]=nil end
    A.FocusDrop(drop)
    A.Start(drop,mode=="ROLL" and "ROLL" or "DKP",mode=="ROLL" and "OS" or "MS",{seconds=40})
    if mode=="ROLL" then
        A.SubmitHost("Tesztluna","ROLL",77,"WoW /roll")
        A.SubmitHost("Tesztarthas","ROLL",77,"WoW /roll")
        A.SubmitHost(sim.viewer,"ROLL",77,"WoW /roll")
    end
end

function A.SimBid(channel)
    local sim=A.sim
    local round=sim and sim.session.round
    if not round or round.phase=="AWARD" then return A.Message("Indíts egy tesztkört.") end
    local name=channel=="chat" and "Tesztluna" or "Tesztarthas"
    if round.mode=="ROLL" then
        return A.SubmitHost(name,"ROLL",channel=="chat" and 62 or 88,"WoW /roll")
    end
    return A.SubmitHost(name,"BID",A.NextBid(round,A.BidRows(round)[1]),channel)
end

function A.SimRoll()
    local sim=A.sim
    local round=sim and sim.session.round
    if not round or sim.offline then return end
    A.SubmitHost(sim.viewer,"ROLL",round.phase=="TIE" and 91 or 77,"WoW /roll")
end

function A.SimReserved(automatic)
    if not A.sim then return end
    for _, drop in ipairs(A.sim.session.drops) do
        if drop.item==items.mount.id and drop.status=="RESERVED" then
            A.FocusDrop(drop)
            if automatic then A.Transfer(drop,true) end
            return
        end
    end
    local drop=addDrop("mount")
    A.FocusDrop(drop)
    if automatic then A.Transfer(drop,true)
    else A.Message("Foglalt drop · az RL ablakból osztható ki.") end
end

local delayed=CreateFrame('Frame');delayed:SetScript('OnUpdate',function()local sim=A.sim;if sim and sim.mirrorDue and GetTime()>=sim.mirrorDue then A.SimMirror(true)end end)
