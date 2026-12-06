# GuildDKP 0.4.0 – loot manager és automatikus DKP

## Megvalósítási terv és eredmény

Az új LM-folyamat külön tulajdonolja a begyűjtést, a licitkört, a tényleges átadást és a DKP-könyvelést. A régi bidder, GLS/InspectData szerepek, officer note formátum és protokoll azonosító megmarad. A megvalósítás három új modulja: LootManager.lua, RaidRewards.lua, LootManagerConfig.lua.

| Use-case | Megvalósult viselkedés |
|---|---|
| Azonnali Master Loot | Csak igazolt T7–T10 raidloot, egyszerre egy kör; nyertes automatikus átadása és receipt/note megerősítése után következő item. |
| Későbbi kiosztás | Opcionális LM-begyűjtés, külön heldLoot mentés, később ráhúzás. A végső trade után kézi átadásigazolás; begyűjtés nem díjazás. |
| Reserve | Item vagy primo/blood/token/gear/egyéb kategória, célkarakter, kaszt/profil és opcionális igazolt MS/OS GLS-upgrade. Régi pontos szabályok azonos szerkesztőben, idempotens migráció. |
| Hiányzó átvevő | Foglalás kimarad; a még át nem adott reserve kilépéskor feloldódik. Nincs távollévőnek félretett, blokkoló item. |
| Reserve díj és szöveg | Fix nemnegatív DKP; nettó egyszeri levonás átadás után, bruttó megőrzése. Szerkeszthető rövid note, például boost; naplózott metadata, nem officer-note formátummódosítás. |
| Start/cancel/restart | Új kör új ID-val és üres ajánlatokkal. Cancel után nincs végtelen autoújrakezdés. Nincs nyertes esetén explicit restart működik. Függő átadás nem indítható újra. |
| Számláló | Kézi indításig ends=nil, vagy startkor automatikus timer. Snapshot left továbbra is szám; counting=false jelzi az időkorlát nélküli új módot. |
| DKP / roll | Host MIN/MAX/STEP és nettó hard cap; 0 host-MAX korlátlan. Roll egyszeri, nincs DKP-emelés, autoengedély a korábbi MS/OS szabály szerint. |
| RW / RA | Konfigurált bejelentési csatorna, RW-jog hiányában raidchat. |
| DKP stratégia | Raid és négy nehézség külön, bossalap/bosskivétel/végi bónusz. Start előtt másolt vázlat; aktív snapshot nem követ későbbi sablonmódosítást. |
| Vegyes ICC NM/HC | A bosskor aktuális nehézségből jön jutalom és időzítés. A raid végi bónusz az indulási sabloné. |
| Jóváírás | Közös main/bank egyszer, nettó és bruttó nő. Receipt-szerű note-ack kapu, egyenkénti queue, tartós event ID. Bossonként vagy gyűjtve a raid végén. |
| Hibák / reload | Duplikált kill, ismételt receipt, STATE-csere, reload és ismételt jóváírás nem dupláz. Noteütközésnél megállás és előtte/várt/aktuális értékekkel ellenőrzött kézi helyreállítás. |
| Jogosultság | A meglévő raid/officer-note/naplóíró autoritás. Olvasó nem indíthat átadást vagy pontjóváírást. |

## Források és kompatibilitás

Helyi eredeti minta: Development/reference-guilddkp-1.7.78/Boss.lua, DKP.lua, Core.lua és Auction.lua. A ZIP eredete és SHA256 a SOURCE.json-ban. DBM: a tényleges telepített DBM-Core.lua RegisterCallback és fireEvent("DBM_Kill", mod) szerződése, nem Retail ENCOUNTER_END feltételezés. Az eredeti 3.3.5 combat-log pozíciókat és ICC/RS victory-yell mintákat használjuk; más raid DBM vagy kézi igazolás.

Az eredeti [3.3.5 FrameXML LootFrame.lua](https://github.com/wowgaming/3.3.5-interface-files/blob/main/LootFrame.lua) megerősíti az egy indexű GetMasterLootCandidate(i) és GiveMasterLoot(slot,index) használatot. A master/window/item/candidate kapu megmaradt. Az új automatikus flow nem Retail/Classic API-ra épül.

A raidloot providereredet külön kapu: a személyes bidder tierkapcsolói nem állíthatják le az LM munkáját. Ismeretlen eredetnél várunk az Atlas/Merfin indexre, nincs kitalált lootadat. A tényleges Merfin ICC 563-ID unió és a primo/blood/token azonosítók újratesztelve. A GLS továbbra is kizárólagos score-producer, a célzott reserve csak a létező RankMember/Compare eredményt használja; nincs új score-adatbázis vagy általános raidfelszerelés-scan a UI-frissítésben.

A trade fizikai elfogadását a felhasználó végzi. A táskás út a tényleges átadás kézi megerősítését kéri; nem állítjuk, hogy a kliens táskából Master Loot-tal kioszthat. Egy aktív/mentett raid boss/méret dedupja tartós; új session ugyanazon lockoutban külön ellenőrzést igényel. A régi natív kliensek nem támogatják az új időkorlát nélküli kört; a numerikus left mező formátuma megmarad, a módhoz 0.4.0+ ajánlott minden natív résztvevőn.

## Ellenőrzési bizonyíték

51 LM lifecycle/queue/timer/cap/reserve/custody/cost/note/permission ellenőrzés; 33 raid reward snapshot/difficulty/main-bank/ack/conflict/recovery/end-close; 39 config/migráció/szövegmező/nyelv/fejezetsorrend/DBM-adapter. Ezeken felül a korábbi natív GUI, bar, roll, win cleanup, planning, cache, valódi GLS, Merfin/Atlas provider, AceConfig schema, kétklienses protokoll és ecosystem regresszió is szükséges. A végső BIDDER_TEST_RESULTS.json a tényleges forráshash-eket és az összes suite kimenetét rögzíti.

Offline bizonyíték: nem történt élő render, valódi loot/trade vagy éles officer-note írás. Az élő kliens és WTF változatlan. A gyűjteményben új verziózott ZIP készült, régebbi csomagok megmaradnak.
