"""Lua 5.1 checks using a WoW API fixture and the client's actual AceSerializer."""
import sys
from pathlib import Path

from lupa.lua51 import LuaRuntime


ADDON = Path(__file__).resolve().parent.parent
LIBRARIES = Path(sys.argv[1]) / "Libraries"


def read(path):
    return path.read_text(encoding="utf-8-sig")


def client(name):
    lua = LuaRuntime()
    lua.execute(read(ADDON / "tests" / "wow335.lua"))
    lua.execute(read(LIBRARIES / "Ace3" / "LibStub" / "LibStub.lua"))
    lua.execute(read(LIBRARIES / "Ace3" / "AceSerializer-3.0" / "AceSerializer-3.0.lua"))
    lua.execute('SetSerializer(LibStub("AceSerializer-3.0")); LibStub=MockLibrary')
    lua.globals().Me = name
    addon = lua.table()
    lua.globals().A = addon
    load = lua.eval('function(source,file,addon) assert(loadstring(source,file))("ElvUI_GuildDKP",addon) end')
    for line in read(ADDON / "ElvUI_GuildDKP.toc").splitlines():
        if line.endswith(".lua"):
            load(read(ADDON / line), line, addon)
    lua.execute("Initialize()")
    return lua


def flush(clients, only=None):
    """Deliver real serialized packets among isolated Lua states."""
    for _ in range(15):
        sent = 0
        for sender, lua in clients.items():
            queue = lua.globals().NetOut
            lua.execute("NetOut={}")
            for packet in queue.values():
                sent += 1
                for recipient, remote in clients.items():
                    if recipient != sender and (packet[4] is None or packet[4] == recipient):
                        if only is None or recipient in only:
                            remote.globals().Receive(packet[2], packet[3], sender)
        if not sent:
            return
    raise AssertionError("Unexpected protocol loop")


writer = client("Writer")
writer.execute("""
local r, n = A.ParseRoll("Reader rolls 90 (1-100)")
assert(r=="Reader" and n==90)
RANDOM_ROLL_RESULT="%2$d (%3$d-%4$d) - %1$s"
r,n=A.ParseRoll("34 (1-100) - Reader")
assert(r=="Reader" and n==34)
RANDOM_ROLL_RESULT=nil

SlashCmdList.MORTOIZEGUILDDKP("sim")
local s=A.sim
assert(s and #s.session.drops==3)
assert(NamedFrames.MortoizeGuildDKP_rl:IsShown() and NamedFrames.MortoizeGuildDKP_player:IsShown())
assert(not NamedFrames.MortoizeGuildDKP_simulation)
for _, widget in ipairs(Frames) do
    local rl=NamedFrames.MortoizeGuildDKP_rl
    if widget.parent==rl and widget.scripts.OnDragStop then
        rl:SetPoint("CENTER",UIParent,"CENTER",35,45)
        widget.scripts.OnDragStop()
        assert(A.saved.positions.rl.x==35 and A.saved.positions.rl.y==45)
    end
end
local rl=NamedFrames.MortoizeGuildDKP_rl
assert(rl.dropZone.caption:GetText()=="Húzd ide a lootot")
MouseOver=rl.dropZone
rl.demo.scripts.OnDragStart()
rl.demo.scripts.OnDragStop()
assert(rl.selectedItem==50363)
rl.minimum:SetText("60")
Click("MortoizeGuildDKP_rl","Indítás")
local strip=NamedFrames.MortoizeGuildDKP_player
strip.max:SetText("150")
strip.step:SetText("20")
Click("MortoizeGuildDKP_player","Auto")
Advance(1)
assert(A.BidRows(s.session.round)[1].amount==60)
Click("MortoizeGuildDKP_rl","Próba-ellenlicit")
Advance(1)
assert(A.BidRows(s.session.round)[1].amount==90)
A.SimToggleReader()
Click("MortoizeGuildDKP_rl","Lezárás")
Click("MortoizeGuildDKP_rl","Kiosztás Tesztmortoizenak")
assert(#s.book.loot==1 and #s.reader.loot==0)
A.SimToggleReader()
assert(#s.reader.loot==1 and s.reader.balance.tesztmortoize==510)
assert(rl.dropZone.caption:GetText()=="Húzd ide a lootot")
A.SimReserved(true)
assert(#s.reader.loot==2 and s.reader.loot[2].mode=="FOGLALT")
assert(s.reader.loot[2].character=="Tesztalt" and s.reader.loot[2].bank=="tesztmortoize")
A.SimRound("ROLL")
Click("MortoizeGuildDKP_rl","Lezárás")
assert(s.session.round.phase=="TIE")
Click("MortoizeGuildDKP_player","Dobás")
A.SimBid("addon")
Click("MortoizeGuildDKP_rl","Lezárás")
assert(s.session.round.winner.character=="Tesztmortoize")
Click("MortoizeGuildDKP_rl","Kiosztás Tesztmortoizenak")
A.SimRound("ANY")
Advance(1)
assert(A.BidRows(s.session.round)[1].amount==50)
A.OpenHistory("LOOT")
Click("MortoizeGuildDKP_history","Csoportosítás")
SlashCmdList.MORTOIZEGUILDDKP("stop")
assert(not A.sim and #A.book.loot==0 and #A.book.events==0 and #ChatOut==0)
NetOut={}
""")

reader = client("Reader")
clients = {"Writer": writer, "Reader": reader}
writer.execute("""
assert(A.CanHost())
assert(A.OfficerFields(" n : 220  B:400 G ")==220)
Notes.Chatbidder="Reader"
local amount,bank=A.OfficerBalance("Chatbidder")
assert(amount==220 and bank=="reader")
Notes.Chatbidder="N:220 B:400"
A.StartRaid("ICC","25 HC")
Drop=A.NewDrop("50363","Deathbringer Saurfang")
A.Start(Drop,"DKP","MS")
""")
flush(clients)
reader.execute("""
assert(A.session and A.session.round and A.session.round.item==50363)
assert(A.MyBalance()==220)
A.SubmitPlayer("BID",50)
""")
flush(clients)
reader.execute("assert(A.reply.ok and A.reply.own==50)")
writer.execute('Event("CHAT_MSG_RAID","70","Chatbidder");assert(A.BidRows(A.session.round)[1].channel=="chat")')
flush(clients)
reader.execute('A.SubmitPlayer("BID",90)')
flush(clients)
writer.execute("""
A.Finish()
DeferNote=true
assert(not A.Commit(Drop) and #A.book.loot==0 and Drop.pending.received and NoteWrites==1)
Event("GUILD_ROSTER_UPDATE")
assert(#A.book.loot==0 and NoteWrites==1)
Notes[PendingNote[1]]=PendingNote[2]
Event("GUILD_ROSTER_UPDATE")
assert(not A.Commit(Drop) and #A.book.loot==1 and #A.book.events==1 and NoteWrites==1)
assert(Notes.Reader=="N:130 B:400" and not A.book.balance.reader)
""")
flush(clients, only={"Writer"})
reader.execute("assert(#A.book.loot==0); A.RequestHistory()")
flush(clients)
reader.execute("""
assert(#A.book.loot==1 and A.book.loot[1].cost==90)
assert(#A.book.viewer.events==1 and A.book.viewer.balance==130)
A.RequestHistory()
""")
writer.execute("Advance(1)")
flush(clients)
reader.execute("assert(#A.book.loot==1 and #A.book.viewer.events==1)")

writer.execute("""
Boss="The Lich King"
A.settings.reserves["ICC/25 HC/50818"]={item=50818,character="Reader",cost=0,boss=Boss,auto=true}
LootSlots={select(2,GetItemInfo(50818))}
Event("LOOT_OPENED")
assert(NativeTransfer and NativeTransfer[1]==1 and NativeTransfer[2]==3)
assert(#A.book.loot==1)
Event("CHAT_MSG_LOOT","Reader receives loot: "..LootSlots[1]..".")
assert(#A.book.loot==2 and A.book.loot[2].mode=="FOGLALT")
Event("CHAT_MSG_LOOT","Reader receives loot: "..LootSlots[1]..".")
assert(#A.book.loot==2)
""")
flush(clients)
reader.execute("assert(#A.book.loot==2)")
print("PASS: Lua 5.1 compact UI drag/drop, MAX/STEP, officer note acknowledgement and two-client catch-up")

legacy = client("Reader")
legacy.execute("""
local _,link=GetItemInfo(50363)
local hu="[GuildDKP] Az "..link.." item MS licitálása megkezdődött. Minimum ár: 100 DKP. Licitlépcső: 20 DKP. Érvényes licitek: 5 DKP többszörösei."
local en="[GuildDKP] The OS auction for "..link.." has started. Minimum price: 75 DKP. Bid step: 15 DKP."
local roll="[GuildDKP] The OS roll for "..link.." has started."
local r=A.ParseLegacyStart(hu)
assert(r.item==50363 and r.opening==100 and r.step==20 and r.unit==5 and r.spec=="MS")
r=A.ParseLegacyStart(en)
assert(r.opening==75 and r.step==15 and r.spec=="OS")
Event("CHAT_MSG_RAID",hu,"Unrelated")
assert(not A.legacy)
Event("CHAT_MSG_RAID_WARNING",hu,"Writer")
assert(A.legacy.round.item==50363 and NamedFrames.MortoizeGuildDKP_player:IsShown())
assert(not NamedFrames.MortoizeGuildDKP_player.max:IsShown())
Click("MortoizeGuildDKP_player","Licit")
assert(ChatOut[1][1]=="100" and ChatOut[1][2]=="RAID" and A.legacy.round.sent==100)
Click("MortoizeGuildDKP_player","Passz")
assert(ChatOut[2][1]=="pass")
Event("CHAT_MSG_RAID_LEADER","[GuildDKP] A licit lezárult. Reader megnyerte ezt: "..link..".","Writer")
assert(not A.legacy and #A.book.loot==0)
Event("CHAT_MSG_RAID",roll,"Writer")
assert(A.legacy.round.spec=="OS" and A.legacy.round.mode=="ROLL")
Click("MortoizeGuildDKP_player","Dobás")
assert(NativeRoll and #ChatOut==2 and #NetOut==0)
""")
print("PASS: legacy GuildDKP raid/raid-warning starts in Hungarian and English, numeric chat bid/pass and native roll")

writer.execute("""
AtlasLoot={}
AtlasLoot_Data={ICCLichKing25ManHEROIC={{10,50818,"","=q4=Invincible's Reins"}}}
AtlasLootWishList={Own={Writer={[2]={{1,50818},info={"Atlas HC",""}}}}}
function AtlasLoot_GetWishLists() return {Writer={[2]={"Atlas HC",""}}} end
local db={IcecrownCitadel={items={{name="The Lich King",[6]={{12,50818}}}}}}
function db:GetDifficultyByName(key) return key=="r25h" and 6 or key=="r25" and 4 end
MerfinAtlasLoot={ItemDB={
    Get=function() return db end,
    GetItemTable=function(_,_,_,boss,dif) return db.IcecrownCitadel.items[boss][dif], "Item", {uniqueName="r25h"} end
}}
local list={[50818]=true,__name="Merfin HC"}
local fav={}
function fav:GetProfileLists() return {Local=list} end
function fav:GetGlobaleLists() return {} end
function fav:GetListByID(id) return id=="Local" and list end
function fav:GetListName() return "Merfin HC" end
MerfinAtlasLoot.Addons={GetAddon=function() return fav end}
for _, provider in ipairs({"Atlas","Merfin"}) do
    local rows=A.Catalog(provider,"ICC","25 HC")
    assert(#rows==1 and rows[1].item==50818 and rows[1].boss=="The Lich King")
    assert(#A.Catalog(provider,"ICC","25 NM")==0)
    local id=next(A.Lists(provider))
    assert(id)
    local prefs=A.Settings()
    prefs.lists[provider]={OS={id=id,auto=true,max=180,step=15}}
    assert(A.Watch(prefs,50818,"OS").max==180 and not A.Watch(prefs,50818,"MS"))
end
A.OpenCatalog()
A.OpenLists("Atlas")
""")
print("PASS: AtlasLoot and MerfinAtlasLoot catalog/list adapters, exact difficulty and spec filtering")
