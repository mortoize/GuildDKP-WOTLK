# GuildDKP licitáló audit – 0.3.0-beta1, 2026-11-10

A változás a licitáló oldalra koncentrál. Az RL noteírási, igazolt kiosztási és naplózási protokollja megmaradt. A nettó/bruttó bankkezelés regressziója külön ellenőrzött. Nem történt élő telepítés vagy WTF-módosítás.

## Feltárt hibák

- A legacy raidchates körök kizárták a MAX/STEP automatikát.
- Nem volt külön licitálói minimum; az alapértékek 150 MAX / 0 STEP voltak.
- A katalógus ICC/RS-re korlátozódott. A Merfin harmadik helyett nem létező negyedik API-eredményét ellenőrizte, ezért jó listákat is üresnek vett.
- A wishlist/ANY és a „minden loot” kapcsoló megkerülte az upgrade-szűrést.
- Az OS fallback összehasonlítás nélkül, csupán használhatóságból is jónak minősített itemet.
- A legacy start kitalált 300 másodperces lejáratot kapott, az eredeti lezárási időzítés helyett.
- A raidchat számaihoz nem társult elfogadott legmagasabb ár vagy fedezetellenőrzés. Az eredeti GuildDKP valójában nem hirdet accepted-bid echo-t.
- A natív host passed táblája és a kliens passed boolean állapota külön kezelést igényel.

## Használati esetek

| Eset | Új működés / ellenőrzés |
|---|---|
| Raidbelépés, nincs itemkonfiguráció | Egyszeri helyi RW/chat, nem raidüzenet; a listaindex elkészülése után. |
| Másik raidbe átmenet, kilépés és visszalépés | Külön belépési figyelmeztetés; nem minden roster-eventre ismétel. |
| Csak globális 10/100/10 létezik | Ettől még hiányzik az itemkonfiguráció; nem lesz automatikus indulás. |
| Új, jobb loot szabály nélkül | Csík alapértékekkel, első licit csak Indítás után. |
| Előre MS-re engedélyezett szabály | Csak MS-ben automatikus; OS-re külön engedély kell. |
| Régi ANY / autoMode=ANY | Nem engedélyez általános, szűretlen automatikát. |
| Indítás üres körben | A saját és az RL minimuma közül a nagyobb, érvényes többszörösre kerekítve. |
| Késői Indítás egy már megfigyelt körben | Az addig megfigyelt és ellenőrzött vezető árhoz igazodik. Nem küld érvénytelen alacsony MIN-t. |
| Saját vezető licit / későn érkező self echo | Nem emel; elküldéskor helyi foglalás védi a késleltetett echo-t. |
| Valódi magasabb ellenlicit | Ellenőrzött fedezet és bank, majd a nagyobbik saját/RL lépcső. |
| Fedezet nélküli vagy oszthatatlan szám | Nem lesz belőle emelés. |
| Nem olvasható officer note | Saját és szükség esetén ellenfél ?dkp lekérdezés a kör gazdájától. |
| Lekérdezési timeout / rossz válaszoló | Nincs licit; korlátos újrapróbálás, nincs korlátlan üzenetküldés. |
| Nettó DKP kevesebb a MAX-nál | A nettó a valódi plafon. Nulla/negatív nettóval nincs licit. |
| Következő licit pontosan a plafon | Megengedett. A plafon fölé kerekített lépcső már nem. |
| Plafon elérése | Motor leáll; MAX módosítható és újraindítható, automatikus végleges passz nélkül. |
| Szünet | Nem küld passt; kézzel folytatható. |
| Passz | Végleges az adott körben; sem MAX-emelés, sem auto nem léptet vissza. |
| Ellenfél all-in | Valós nettó lekérdezése; nem kitalált ár. |
| Ugyanaz a main/DKP-bank két karakteren | Nem indít bankon belüli ellenlicitet. |
| RL saját ajánlatot elutasító whisperje | Motor megáll, a helyi elküldött ajánlat javul, az indok látszik. |
| Start megjön RAID és RW csatornán is | Rövid idejű duplikáció nem hoz második kört. |
| Hamis start/lezárás | Alapból csak raid leader/assist, illetve kifejezetten megadott licitvezető vezérelhet; lezárás csak a kör eredeti gazdájától. |
| MS után OS | Új kör, külön szabály, kézi Indítás nem öröklődik. |
| ROLL kör | Nincs DKP-automata; egyszeri natív dobás. |
| Döntő roll / újabb döntetlen | Csak a hirdetésben felsorolt finalisták; új döntő új dobásjog. |
| Nincs lezárási időzítő | Nincs kitalált countdown; „várakozás”. |
| RL elindítja vagy pontosítja a countdown-t | Fogyó sáv a megfigyelt idővel. |
| Magasabb elfogadható bid countdown közben | Az eredeti addon szerinti újraindulás; utólag ellenőrzött licitnél az észlelés ideje az alap. |
| Megvan az item felszerelve/táskában/ismert bankban | Kizárt, wishlist sem kerüli meg. |
| MS helyettesítés | GearLens aktív profil és viselt slot. |
| OS helyettesítés | Explicit OS profil, viselt/táskás slotalternatívák. |
| Két gyűrű vagy két trinket | A két használható hely figyelembevétele; két erősebb birtokolt darab blokkol, egy még nem. |
| Kétkezes vs. táskás MH+OH | Egykezeshez a használható bag offhand alternatívák együtt is ellenőrzöttek. |
| Felszerelés/talent/profil váltás | Cache és régi háttérmunka érvénytelenedik. |
| Későn cache-elt itemadat | Újrapróbálás, nem hamis nulla; az iteminfo-esemény nem dobja el újra és újra a folyó coroutine-t. |
| Raid elhagyása / host távozása | Nincs további automata licit. |
| Szimuláció | Elkülönített állapot; éles note-ot és chatet nem módosít. |

## Valódi korlátok

- Reload vagy késői csatlakozás az indítóhirdetés ELŐTTI üzeneteket nem rekonstruálja. Az upstream nem publikál lekérdezhető auction-state protokollt. Új hirdetés szükséges; ezt a kliens nem találhatja ki.
- Az ellenfél fedezete és a bankja ellenőrizhető, de az eredeti RL minden privát állapota nem olvasható. Például egy korábban, a mi belépésünk előtt passzolt karakter állapota nem állítható helyre. Visszaigazolható, teljes aukcióállapothoz upstream protokollbővítés kellene.
- A lekérdezés szöveges protokoll, egyedi request ID nélkül. A kérdések egyenként mennek; csak az aktív RL rövid határidős válasza fogadható el. Nincs általános guild/BAL üzenetekbe vetett bizalom.
- OS-nél az adott slot és megfigyelt felszerelés kontextusa számít; nem globális, minden táskás slotkombinációt végigkereső szettoptimalizáló. A megfelelő OS felszerelés viselése pontosabb cap-/fegyver-kontextust ad. Egyes eltérő fegyverösszeállításoknál a GLS nem ad összehasonlítható eredményt; ilyenkor nincs automata ajánlás.
- Nem pontozható token/mount/recept, hiányos natív adat vagy bizonytalan GLS nem igazolt upgrade. Nincs találgatás, statikus felszerelésadatbázis vagy hamis teljességi jelzés.
- A helyi Merfin bizonyos T7 módjait csak a sima AtlasLoot tudja egyértelmű 10/25 módra szétválasztani.
- Az offline teszt nem élő kliensrender vagy valódi raid. Éles hálózati időzítés és az aktuális RL GuildDKP-verziója játékbeli smoke testet igényel.

## Bizonyítékok

Development/test_bidder.py: döntési motor, raidchat parsing, egyenlegkorlát, peerfedezet, birtoklás/OS és életciklus.
Development/test_providers.py: a telepített AtlasLoot Wrath teljes adatfájljának 36 raid/mód kombinációja, továbbá a tényleges Merfin Wrath és Token.lua lootadatok keskeny API-hostban.
Development/test_gls.py: a tényleges GearLens 0.12.3 kódja szintetikus, kizárólag tesztben létező itemfixture-ökkel; MS/OS, bag blocker, birtoklás, MH+OH pár.
Development/run_regression.py: valódi AceSerializerrel két kliens, UI-események, nettó-note ACK, napló catch-up, lootmegerősítés, legacy teljes Start→?dkp→nettóplafon→Passz→OS-roll út.
_Knowledge/EcosystemAudit/run_audit.py: közös szolgáltatások és integrációk regressziója.
