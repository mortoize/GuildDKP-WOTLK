# GuildDKP 0.8.0-beta1 — három szerep egy addonban

2026-11-28. Cél: eredeti WotLK 3.3.5a / build 12340 / Interface 30300 / Lua 5.1, ElvUI WotLK fork. Kötelező: ElvUI és ElvUI_GearLens. A mappanév és az ElvUI_MortoizeGuildDKPDB SavedVariables neve megmarad.

## Első használat

Az ElvUI konfiguráció GuildDKP részében külön Licitáló, RL és Loot Master lap található. Az RL válasszon vagy másoljon egy mentett raid/10 vagy 25 sablont, állítsa be a Normal/Heroic jutalmakat és lootpolitikát, mentse, majd jelölje ki az RL-t és LM-et. Lehet ugyanaz vagy két külön ember. A kijelölt RL-nek tényleges Officer Note írási jog kell; az LM-nek nem. A raid controller jóváhagyhat külön kijelölt RL-t. Alapból kézi indítás van, az automatikus indítás külön kapcsoló.

`/mgdkp rl`: RL vezérlő. `/mgdkp lm`: LM vezérlő. A Raidloot lapról a korábbi raidek is kiválaszthatók. Az új szerep- és naplószinkronhoz azonos 0.8-as verzió ajánlott a résztvevőknél; a régi GuildDKP raidchat-alapú licitálóadapter megmarad. A MORTGDKP2 prefix megmaradt, a háromszerepes munkamenet additív protocol 3. Régi admincsomag nem válik saját írói utasítássá.

Minimap: kattintás licitcsík, Shift+katt LM, Ctrl+katt RL, jobb katt beállítások; húzással pozicionálható. A beépített ElvUI-súgó nyelve, fejezete, keresése és olvasott szövege egy lapon van. A kezelőfelület és a bejelentések nyelve külön HU/EN. Játéknevek, class/spec, spell, item és boss maradnak angolul.

## RL és pénzügy

A mentett sablon külön Normal/Heroic boss- és sikerdíjat, itemenként potion/elixir/flask lépcsőket és tank/healer jutalmakat tartalmaz. Példa: Potion of Speed 0=0, 11=10, 21=20; külön Flask jutalma hozzáadódik. Mindig az elért darabszámhoz tartozó utolsó lépcső érvényes, nulla jutalom is lehet. Egy közös bank tank+healer jogosultságánál egyszer a magasabb jutalom jár.

A felismert célboss megölése automatikus siker lehet; különben az RL indokkal, a célboss tényleges módját kiválasztva zár sikeresen. Sikerdíjat a siker pillanatában jelenlévő roster kap. Consumable és szerepbónusz csak sikerre jár. Megszakításkor a már megszerzett bossjutalom megmarad. A monitoring és a loot rendezése külön záródik. Túl nagy bossroster ellenőrzést igényel; ismert mentésazonosító mellett a kill deduplikáció új addon-raid indítása után is működik.

A közös BankResolver kezeli az Officer Note, GRM main és jóváhagyott bankkötések összhangját. Ismeretlen egyenleg nem nulla. Kézi plusz nettót és bruttót növel; büntetés csak nettót csökkenthet, akár tartozásig. Indok kötelező. A nettó plafon 0 esetén korlátlan; a teljes bruttó jutalom megmarad. Decay kézi, pozitív nettóra, küszöbbel, legközelebbi egészre kerekítve. Tartozásból nem lehet fizetős lootot venni.

A note-írás soros, tartós műveleti sorban, előtte/utána ellenőrzéssel és visszaigazolással történik. A naplóban actor, indok, N/B előtte-utána és kapcsolódó köteg/kompenzálás kereshető. Előnézetes bankösszevonás, G jelölő, kompenzálás, legalább három snapshot, restore, GM+joghoz kötött reset, saját export és explicit régi GuildDKP 1.7.78 import elérhető. Importban a hiányzó sor nem törlés; régi szabályok/előzmények archívumok, nem újrajátszott pénzügyi utasítások. A GRM személy/main-alt gazdája marad, nincs automatikus GRM-merge.

Whisper és guild chat: `?dkp`, `?dkp Name`, `?main`, `?main MainName`. Válasz privátban, guildben egy kijelölt kiszolgálótól. MainName saját karakterre jóváhagyandó bankkötési kérelmet készít; külsős is köthető létező guildbankhoz. Kérelmek, elutasítás, unlink és indokolt összevonás külön kezelhető. Roster/bankválasztók és kapcsoltkarakter-lista segítik a kézi adminisztrációt.

Pénzügyi írót lezárt, rendezett raid után, explicit átadással lehet cserélni. Nyitott pénz-, bankkötési vagy epic lootügy blokkolja az átadást. Új RL-nek a jóváhagyott kapcsolatok is rendelkezésre kell álljanak; a részt vevő addonkliensek ezeket szinkronizálják. Teljesen új kezelőre saját export/import használható. Nincs automatikus aktív írócsere.

## LM, licit és epic napló

ROLL, DKP és MIXED: Normal item ROLL, Heroic item DKP. Bizonytalan eredetnél LM-besorolás és indok szükséges. Begyűjtés Master Loot vagy Group Loot mellett; utóbbinál az LM Need és a saját Pass külön opt-in. A bagben tartott példány később is licitálható. Reserve elsőbbséges; a fizikai guild banknak félretett BoE külön célmegjelölés.

Egyszerre egy manuálisan indított kör fut. Az alap 10 mp előkészítés 0–120 mp között konfigurálható; az ajánlatok ebben már fogadhatók, utána indul a teljes aukcióidő. Csak RAID/RAID_LEADER szöveges ajánlat, illetve a natív /roll rendszereredménye számít. STEP minimális emelés. Az utolsó öt másodpercben elfogadott új ajánlat öt másodpercet biztosít.

Szünet/Folytatás az időt és az ajánlatfogadást is kezeli, az elfogadott ajánlatokat megtartja. +10 mp vagy legalább teljes beállított idő; egyik sem rövidít. Restart új, üres kör friss roll/pass lehetőséggel. Cancel nem von DKP-t, és nem indít automatikus OS-t. Azonos teljes keretes all-in csak külön bankoknak engedett; finalisták döntőrollja az eredeti DKP-áron. Kézi nyertes csak érvényes ajánlattevőből, saját ajánlatának árán, indokkal és előnézettel. Korai lezárás kapcsolható, alapból KI; hallgatás nem passz. Owned item/T10 figyelmeztetés tájékoztat, nem tilt.

A közös raidnapló kizárólag quality 4 epic lootot tartalmaz. Minden megfigyelt esés számít, azonos itemek külön példányok, mennyiséggel. Minden raidtag olvashatja, RL/LM a saját hatáskörében módosíthat. Az őrző, nyertes, tényleges átvevő, lefoglalt DKP és levont DKP külön adat. Régi rendezetlen loot új raid indítása után is megmarad; ugyanazzal a kijelölt kezelőpárral később rendezhető.

Pozitív árnál RL-fedezetigazolás szükséges a natív átadás/trade előkészítéséhez. A fizikai átadás után következik az egyszeri DKP-könyvelés. Natív lootnál a megfelelő loot receipt és slot cleared kell. Táskás átadáshoz válaszd a pontos példányt, készítsd elő a trade-et, majd tedd az itemet a natív ablakba. Egyező címzett, item/mennyiség, két elfogadás és Trade complete szükséges. Az ablak bezárása vagy önmagában a bagdarabszám változása nem igazolás. Elmaradt eseményeknél indokolt, kétlépcsős kézi igazolás van. Függő note-visszaigazolás alatt nincs újabb levonás.

## Licitcsík és megjelenés

Natív ElvUI skin és profilfont, közös arany/kék arculat. A licitcsík visszanyílik átmeneti relevanciavesztés után; kézi elrejtés és automatikus elrejtés külön kezelhető. Hiányzó dropadat frissítést kér. Prep, pause, döntő, lezárt eredmény, elfogadás és passz megjelenik. A státuszok és preview gombok a képernyőn belül maradnak, a részletek magassága a szöveghez igazodik. Ideiglenes győzelem még nem törli a figyelést; csak tényleges átadás után takarít.

## Migráció és ellenőrzési határ

A korábbi mentett sablonok és vázlatok közös sikerdíja/szerepbónusza mindkét módhoz átmásolódik; az eredeti rewardbeállítás külön megmarad. Régi összesített potionlépcsőt nem alakítunk találomra itemenkénti szabállyá: ezeket újra ki kell választani. Telepítéskor a meglévő SavedVariables-t tartsd meg. A régi README- és auditfejezetek történeti kiadásokhoz tartoznak.

A 10/25 virtuális raid külön könyvet használ, valós note/chat/comm-írás nélkül. Választható külön RL/LM, azonos kezelő, external bank, tartozás és késleltetett olvasó. Ez utóbbi 5 mp-es virtuális másolatkésleltetés; az éles protokoll sorrendjét külön izolált kliensekkel vizsgálják az offline tesztek. A szimulációs kezelő mindkét szerepet gyakorolhatja; az éles jogosultságkapuk külön klienspróbákban szerepelnek.

Az offline bizonyítékok: Development/Implementation20261128. Az aktuális REGRESSION_RESULTS, BIDBAR_SCENARIO_RESULTS, WHISPER_SCENARIO_RESULTS, ECOSYSTEM_RESULTS és RELEASE_VALIDATION írja le, mi futott ténylegesen. A tervezési 155-ös scenario-regiszter nem 155 sikeres natív tesztet jelent.

Élő WoW-render, valódi szerveres Officer Note/comm-időzítés, loot/trade eseménysorrend és combatlog-lefedettség még klienspróbát igényel. Játék nem indult, telepítés/WTF nem módosult. A target GUID csak lootforrás-hint, mellkasnál/ismeretlen forrásnál nincs bizonyított fizikai azonosítás: UNCERTAIN_SOURCE jelzés és kézi rendezés szükséges lehet. Ismeretlen lockoutnál a dedup csak session-szintű. Meg nem figyelt consumable nem bizonyított nulla; az RL panel és diagnosztika megmutatja a bizonytalanságot.
