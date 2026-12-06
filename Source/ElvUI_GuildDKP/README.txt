## 0.15.0-RC1 – WhisperHelper, 2026-12-04

Közös ?help, ?help dkp / grm / invite súgó és egyetlen emberi whisper-kezelő.
?dkp és ?dkp Karakternév megmarad. ?dkp link Mainnév: DKP-bankkérelem.
?grm main Mainnév / none: main/alt-kérelem; ?profile és ?grm profile: profilkérelem.
?main csak pontosít, nem indít kérelmet. A meglévő jogosultság/note-ack/invite queue megmarad.
Az új súgó nem indít meghívást és nem módosít note-ot. /mwh: opcionális közös ElvUI-katalógus.
A GuildDKP 0.15.0-RC1, GRM 2.8.0-RC1 és MRC 0.1.6-RC1 együtt frissítendő, teljes kliensrestarttal.
Offline ellenőrzés és élő klienspróba külön. Nincs automatikus telepítés vagy WTF-írás.
Részletek: Development/Mortoizes_WhisperHelper/Development/Release_20261204.

## 0.14.1-RC4 – Performance fixes, 2026-12-03

A csak megjelenítéshez használt kompakt aliascache legfeljebb 4096 személyt tart, így nagy guildnézet nem üríti körönként az 512-es munkahalmazt. Nem tárol teljes person-/gear-/note-tartalmat. A pénzügyi preview, BankResolver, natív note-írás és jogellenőrzés továbbra friss adatokkal működik.

Offline Lua 5.1 ellenőrzés és élő klienspróba külön kezelendő. Ez a csomag nem telepít automatikusan és nem ír WTF-et. A régi kiadások alább történetiek.

GuildDKP 0.14.1-RC3.1 — visszaigazolt DKP és típusonkénti bejelentések
RL / DKP-bejelentések: Guild / Raid / mindkettő; alapból Guild.
A kézi DKP-karbantartás oldalon is elérhető a két csatorna.
Boss DKP, Raid vége DKP, Potion, Flask / Elixir és szerepbónusz külön közös névsorral.
Kézi kiosztás, levonás, decay, kompenzáció, reset, visszaállítás és import is bejelentést kap.
Csak visszaigazolt könyvelés kerül a pénzügyi naplóba és a bejelentési sorba.
A tényleges nettó/bruttó változás, az eltérő összegek és a részleges siker látszik.
Hosszú névsor csak a chat 255 byte-os korlátja miatt kap folytatást.
Raid nélkül a Raid-csatorna várakozik; a Guild használható.
A régi tranzakciók nem kerülnek újra kihirdetésre.
A GRM 2.5.2-RC3 csomaggal együtt telepítendő a teljes note-napló javításhoz.
Telepítés/restart a felhasználóé; éles DKP- vagy WTF-módosítás nem történt.

ElvUI_GuildDKP 0.14.1-RC2 — 2026-12-03

Transient pending-finance index, retained historical journal, pending delivery announcements and revision-aware history models.
RC2 package; native client verification is separate. Previous dated notes follow.

0.14.0-RC1 — Raidindítás, teljesebb lootnapló és bosspróbálkozások
Raid alakulásakor az RL azonnal indítópanelt kap (harcban a harc vége után).
RL / Raidindítás: raidenként külön 10/25 fős alapértelmezett mentett sablon.
Instance-belépéskor ez indul automatikusan, ha nincs már elindított addon-raid.
Az alapértelmezettet egyszer ki kell választani; üresen kézi indítás szükséges.
Az indítópanelről a kiválasztott sablon közvetlenül alapértelmezetté tehető.
Kézi indítás már a raidcsoport létrejötte után, instance-en kívül is lehetséges.
Hibás/mentetlen sablon és hiányzó írásjog nem kerül megkerülésre; a naplózás külön működik.
Lezárt raid ugyanazon látogatása nem indul újra automatikusan.
LM / Raidnapló: minőségi rögzítési küszöb, alapból Uncommon (zöld).
A raidben megfigyelt natív lootüzenetek címzettel, mennyiséggel, minőséggel mentődnek.
Lootnapló: keresés, minőség, ROLL/DKP/ismeretlen mód; külön megfigyelt dropnézet.
A lootablakban látott drop nem átvételi igazolás; a pénzügyi napló megmarad.
/mgdkp bosses: raidenkénti bosspróbálkozások, KILL/WIPE és harci résztvevők.
A jelenléti névsor külön adat; az offline/inaktív tag nem kap kitalált harci részvételt.
Az összetett/baráti bossok teljes felismeréséhez DBM szükséges (meglévő opcionális integráció).
Kliensmegszakadás/elhagyás igazolt eredmény nélkül INTERRUPTED, nem kitalált wipe.
Korábban nem megfigyelt események nem állíthatók elő utólag.
Offline ellenőrzés; a telepítés, teljes újraindítás és raidpróba a felhasználóé.

0.13.0-RC5 — Guild megosztás: sablontípus és mentett sablon választható, névbeírás nélkül.
A csomag neve automatikus; a kapcsolt sablonok és a csomag tartalma ugyanitt látszanak.
Előzetes Export nem szükséges; a felkínálás frissen készül a kiválasztott mentett sablonból.

0.13.0-RC4 — Consumable sablon mentése/átnevezése: üres lépcső-DKP = 0 jutalom.
Hibás minimum vagy DKP esetén pontos Potion / Flask / Elixir csoport és lépcsőszám látszik.
Új, Másolás és sablonváltás az összes sablonszerkesztőben megőrzi a korábbi vázlatot.
A mentetlen változatot a választó jelöli; mentés előtt nem lesz belőle aktív raidszabály.

0.13.0-RC3 — kliensben azonosított EditBox-háttérhiba javítása natív AceGUI-hierarchiával.
A háttér a mező szülője; a szöveg és kurzor görgetett panelen is látható.
Kézi DKP üres összeggel indul; módosítás/törlés után a régi előnézet nem végrehajtható.
Első DKP-s, üres officer note-os guildkarakter is kijelölhető, GRM-/altkapcsolat nélkül is.
Az előnézetben induló N 0 / B 0; a meglévő main-/bankkapcsolatokat követi.
Az első könyvelés is explicit, friss note-/main-/jogellenőrzéssel és visszaigazolással történik.

0.13.0-RC2 — teljes beviteli audit: javított szöveg/kurzor-rétegezés és közös fókusz.
Natív ElvUI EC/runtime, egysoros/többsoros és számmátrix-mezők közös javítása.
Alt alapján mainkeresés a GRM-ben ismert nevekkel is; gyors, újrahasznált választólista.
Frissítés gomb az új névsorhoz. A kijelölés összesítése nem építi újra a mezőket.
Raid nélküli officer-korrekció megmarad; könyveléskor friss note- és jogosultságellenőrzés.
Offline ellenőrzés; tényleges kliensrajzolás és szerveres írás külön próbát igényel.

0.13.0-RC1 — DKP-szerkesztő és karakterválasztó sidekick, raid nélküli officer-korrekció.
Raidenkénti részvétel, karakterenkénti arány és ROLL/DKP/ár loottörténet.
Használat: RELEASE_0.13.0_RC1_HU.md. Új TOC-modulok: teljes kliensújraindítás kell.

0.12.1-RC2.1 — WotLK raidfelismerés, RL-választók és automatikus raidindítás javítása.
Egymást váltó kezelőablakok, oldalsó gombsúgók, loot- és részvételi előzmények.
Használat: RELEASE_0.12.1_RC2.1_HU.md; /mgdkp raid, /mgdkp loot, /mgdkp attendance.
Mentetlen sablon: Mentés vagy Visszatöltés szükséges. Offline tesztelve; élő próba külön.

0.12.0-beta4 — névvel létrehozott natív multiline scroll, javított popup-rétegezés.
Fix viewport, natív kurzorgörgetés, képernyőre illeszkedő külön ablakok.
Használat és ellenőrzés: RELEASE_0.12.0_beta4_HU.md

0.12.0-beta3 — címmel ellátott arany szakaszkeretek minden konfigurációs témához.
Egységes EC/runtime csoportosítás, változatlan menüfa és kék inputfókusz.
Használat és ellenőrzés: RELEASE_0.12.0_beta3_HU.md

0.12.0-beta2 — külön Licitáló / Raid Leader / Loot Manager konfigurációs fa.
Sablononkénti aloldalak, közös vázlat, Mentés/Visszatöltés minden szerkesztőn.
Használat és ellenőrzés: RELEASE_0.12.0_beta2_HU.md

0.12.0-beta1 — rendezett sablonszerkesztők, offline export/import és guildes megosztás.
Explicit Nincs disenchanter és LM tárolás; egyszerűsített lootmátrix.
Használat és ellenőrzés: RELEASE_0.12.0_beta1_HU.md

0.11.0-beta4 — aktív szövegmező kék kerettel és natív, villogó kurzorral.
Fókuszvesztéskor az eredeti ElvUI keret visszaáll.
Aktuális javítás: RELEASE_0.11.0_beta4_HU.md

0.11.0-beta3 — külön natív sorkeret a bossmátrix fejlécének és minden bosssornak.
A Normal/Heroic oszlopok következetesen egymás alatt maradnak.
Aktuális javítás: RELEASE_0.11.0_beta3_HU.md

0.11.0-beta2 — beviteli mezők rétegének igazítása natív AceGUI áthelyezés és újrafelhasználás után.
A mező és ElvUI háttere a tényleges befogadó fölött marad; tiltott mezők továbbra sem szerkeszthetők.
Javítás és ellenőrzési korlátok: RELEASE_0.11.0_beta2_HU.md

0.11.0-beta1 — önálló Raid / Consumable / Szerepbónusz / DKP / Loot sablonok és közös raidindítás.
Natív AceGUI szerkesztők, két közös consumable csoport, célboss-mód és HC-minimum, lootmátrix és sor.
Aktuális használat és migráció: RELEASE_0.11.0_beta1_HU.md
Start panel: /mgdkp raid; loot feldolgozási sor: /mgdkp queue.

0.10.0-beta1 — közös inputjavítás, checkboxos raid-consumable oldal, módhelyes ROLL/DKP és minimap-toggle.
Korábbi használat: RELEASE_0.10.0_beta1_HU.md

0.9.0-beta3 — célzott licitcsík-mozgatás és javított egérréteg.
A csík pozíciógombja csak a csíkot oldja fel; a mozgató az ikonok felett is megfogható.
Aktuális javítás: RELEASE_0.9.0_beta3_HU.md

0.9.0-beta2 — az első közvetlen húzás nudgeFrame nil hibájának javítása.
Natív ElvUI koordinátaablak előkészítése húzás előtt; ElvUI core módosítás nélkül.
Aktuális javítás: RELEASE_0.9.0_beta2_HU.md

0.9.0-beta1 — külön játék közbeni panelek, egyszerű jutalommátrix és instance-sablonfelajánlás.
18 biztonságos WotLK sablon, ismert bosslista, minimum HC-küszöb, számos consumable-lépcsők.
Kör alakú launcher, ElvUI mozgatók, figyelésfejlécek, saját ikonok és karakterenkénti roll.
Aktuális használat és frissítés: RELEASE_0.9.0_beta1_HU.md
Az alábbi kiadási leírások történetiek; eltérésnél a 0.9-es leírás az irányadó.

0.8.0-beta2 — minimap Font not set és vezérlőablak heading hiba javítva.
Aktuális javítás és frissítés: RELEASE_0.8.0_beta2_HU.md

0.8.0-beta1 — RL / Loot Master / Licitáló, egységes ElvUI.

Aktuális használat, migráció és ellenőrzési határok: RELEASE_0.8.0_HU.md
Külön RL/LM, raidmátrix, itemenkénti consumable, kézi licitvezérlés, epic napló,
mainkérelmek, soros DKP-könyvelés, mentés/restore/import és HU/EN súgó.

Az alábbiak korábbi kiadások történeti leírásai; eltérésnél a 0.8-as leírás az irányadó.

0.7.1-beta1 — Raid sablononként külön BoE-szabály.
LM-táskába a guild bank számára félretéve, vagy licitálható/rollolható.
Guild bank mód megelőzi a személyes reserve/DE-t, 0 DKP-s átvétel és tartós célmegjelölés.
A bankbetét később manuális LM-feladat; a már félretett példány nem válik újra személyes licitté.
Kliensből olvasott lokalizált BoE-felismerés, korlátos runtime cache, külön itemlista nélkül.

0.7.0-beta1 — Raidbelépési RW, automatikus játékbeli Master Loot és zöld lootküszöb.
Minőségenként azonnali licit/roll vagy DE (alap: zöld/kék DE, epic/legendary licit).
Nyertes nélküli kör is DE, Cancel nem. DE hiányában/nem jogosultságnál LM-táska.
DE-nyugta és 0 DKP-s napló; reserve elsőbbség; véletlen raid-BoE tényleges lootablakból.
LM-jog átadása a panelen az aktív addon-raid elszámolása után.

0.6.2-beta1 — Külön sablonvázlat, explicit Mentés/Visszatöltés, AceConfig confirm javítás. A DKP-könyvelő automatikusan a Loot Master.

0.6.1-beta1 — Main-only Guild és Saját DKP táblázat, GRM kapcsolatok; reserve lootkategória eltávolítva.

0.6.0-beta1 — Raid sablonlista és DKP nézetek (2026-11-10)
- Elnevezhető, másolható, törölhető raid sablonok; indítás mentett sablonból.
- Bejelentések és lootminőség közös raidbeállítás, a sablonon kívül.
- Automatikus kliens/GLS/Skada szerepészlelés, callable-table Skada API támogatással.
- Kijelölhető WotLK potionok és közös darabszám/DKP lépcsők.
- Javított reserve AtlasLoot-adatút; 10/25 Normal/Heroic lootmód.
- Saját/guild nettó és bruttó officer-note nézet lootelőzmény nélkül is.
- Új /mgdkp guild parancs; Frissítés a naplóablakban; hibánál is oldódó UI renderzár.
- Külön, egyértelmű Licitáló és LM súgó, magyar/angol fejezetekkel.
- Offline tesztelve; éles kliens, WTF és officer note nem módosult.

GuildDKP 0.5.0-beta1

LM UI: minden mező teljes sor, keretezett arany szekciók; nincsenek egymásba
szűkített inline csoportok. Raid indítása: loot-vázlat, külön alapértelmezett
mentés/visszatöltés, DKP-sablon csak áttekintés. Duplikált Loot alapbeállítások
és Tételes licitárak lap eltávolítva. Régi árszabályok megmaradnak történeti
adatként, új körök MAX/STEP/MIN értékét nem írják felül.

Licitminimum mindig 10 DKP, a szimulációs körben is. MAX és STEP állítható.
RW / G / RA külön jelölőnégyzet: minden kijelölt célra küld, RW-fallback RA
duplázása nélkül. Feldolgozandó tárgyak: zöld/kék/lila/narancs külön kapcsoló,
nem félrevezető minőségküszöb. Minden kijelölt kategória feldolgozható.

Raid DKP-sablon egy raid/10-25 oldalon: Normal és Heroic összeg + könyvelési
ütem külön, közös bosslistán a két összegkivétel. Nincs HC/Normal választó és
nincs megismételt közös Bossjutalom könyvelése. Közös záróbónusz és online-szabály.

Reserve változatok: konkrét tárgy (teljes, tooltip-es raidlootválasztó és ID/link),
lootkategória, GLS-profilhoz való gear, vagy igazolt MS/OS upgrade a céljátékosnak.
Fix DKP-díj és szerkeszthető rövid szöveg külön megmaradt. Absent cél kimarad;
költség egyszer, átadás után nettóból; bruttó nem csökken. Áthozott régi feltételek
nem törlődnek némán; a típus explicit újraválasztása tisztítja őket.

Potion: Skada 1.8.87 valós UnitBuffs / RegisterForCL / CombatEnter szerződések.
Pullkori pre-poti és teljes raidbeli fogyasztás külön számláló; combat-log kiegészítés,
cast/aura és Skada/CL kettős esemény kiszűrve. Fokozatok a Skada item szükséges
szintje szerint 1-59 / 60-69 / 70+, hiánynál Skada szintcsoport. Tetszőleges pozitív
darabszám-DKP lépcsők; a 0-s lépcső inaktív. Egy bank a legmagasabb elért pozitív
jutalmat kapja, nem lépcső/fokozat-összeget. Csak raidstarttól megfigyelt adatok.

Tank/heal raidbónusz: egyszer, raid végén, megfigyelt online részvétellel. Skada
besorolás kézzel felülbírálható; több szerepnél a magasabb összeg, nem dupla bank.
A szerepbónusz a potionbónuszhoz hozzáadódik. Pontok a start pillanatképéből,
note-ack könyvelésen, nettó és bruttó jóváírással. Utolsó 20 bónuszösszesítő mentve.

20 offline suite sikeres. Ebből valós CallbackHandler alapú Skada adapterpróba,
natív AceGUI keret/pool próba, teljes soros UI/schema, csatorna/minőség/minimum,
reserve, pénzügyi ack/recovery, valódi GLS/provider és ecosystem regresszió.
Élő render, raid/trade és éles officer-note írás nem történt. Élő kliens/WTF változatlan.
Részletek: LM_UI_BONUSES_AUDIT_HU.md; HU/EN LM-help hét fejezettel frissült.

Korábbi kiadások (történeti):
GuildDKP 0.4.1-beta1

Raid indításánál csak RAID és LÉTSZÁM (10/25) választható, nincs HC/Normal.
A közös raidstratégia, online-szabály, könyvelési ütem és záróbónusz raid/létszámhoz tartozik.
Normal és Heroic bossjutalom együtt áttekinthető; az adott boss aktuális módja dönt menet közben.
Minden új UI-ból indított raid módsemleges session; a korábbi teljes nehézségű API/mentések kompatibilisek.
A már felvett loot eredeti nehézségét a későbbi módváltás nem írja át.
A régi tételes árak és reserve-ek az adott item/boss valós kontextusában oldódnak fel.
Eltérő korábbi NM/HC záróbónusznál az eredeti adatok megmaradnak, közös összeg explicit beállítandó (alap 0).

18 offline suite, ebből 24 új célzott raid-start/mixed-boss/shared-end/kompatibilitási check.
Élő render, raid, trade és officer-note próba nem történt; élő kliens/WTF változatlan.
Részletek: RAID_START_SIZE_AUDIT_HU.md; HU/EN LM-help továbbra is hét fejezettel.

Korábbi kiadások (történeti):
GuildDKP 0.4.0-beta1

/ec → Mortoize's GuildDKP → RL / Loot Master
Külön lapok: Raid indítása; Loot és licit; Reserve; Loot alapbeállítások;
Raid DKP-sablonok; DKP elszámolás; Tételes licitárak; LM súgó / Help.

Azonnali, egyenkénti licit/roll és nyertesnek kiosztás, vagy LM-begyűjtés
és későbbi táskás, ráhúzással indítható kiosztás. Begyűjtés nem DKP-levonás.
A táskás végső átadás kereskedés + tényleges átadás visszaigazolása.
A begyűjtött loot és forrása külön mentésben másik raidindítás után is elérhető.

Start / Cancel / Restart / kézi vagy automatikus countdown. RW vagy RA.
DKP MIN / MAX / STEP, MAX 0 = nincs hostplafon; egyéni MAX és nettó korlát megmarad.
ROLL egyszeri dobás; a korábbi auto roll, ikonos bidder és score-cache megmarad.

Reserve: item vagy kategória (primo, blood, token, gear, egyéb), név,
kaszt/profil, MS/OS upgradefeltétel. Raidből hiányzó átvevő szabálya kimarad;
kilépéskor a még át nem adott foglalás feloldódik. Jelen lévő átvevőnél
ismeretlen/fals GLS-feltétel nem vak autoátadás. Régi szabályok ugyanitt szerkeszthetők.
Reserve-enként fix DKP-költség és szabadon szerkeszthető rövid megjegyzés,
pl. boost. A nettó levonás csak egyszer, átadás után; bruttó változatlan.
Megjegyzés a foglalásban és naplóban, nem a DKP officer note szövegében.

Raidenként / 10-25 / NM-HC DKP-sablon; boss alapjutalom, bosskivétel,
raidzáró jutalom. Bossonként vagy raid végére gyűjtve, egy bank egyszer.
A start előtt felülvizsgálható pillanatkép, futó raidre nem hat a sablon átírása.
Az aktuális bossnehézség számít. Alapból jutalmazás KI és 0 pont, mint a mintakódban.
Nettó + bruttó jóváírás, note-visszaigazolás és tartós duplikációvédelem.
Egyidejű noteváltozásnál kézi ellenőrzés / külön visszaigazolt helyreállítás.
Raid végi jóváírások befejezése után automatikus lezárás.

Forrásminta: GuildDKP 1.7.78. ICC/RS combat-log és victory-yell, illetve DBM_Kill.
Más raidnél DBM vagy kézi bossigazolás. Dedup egy aktív/mentett raidben;
ugyanazon lockout új raidként indítása előtt a napló ellenőrzendő.
Mortoize natív klienseknél a kézi, időkorlát nélküli körhöz 0.4.0+ szükséges;
régi kliens nem kap hibás false időadatot, de nem tudja a kézi countdown módot.
LM forrásengedélye külön van a személyes bidder tierszűrőtől, T7-T10 providereredettel.

17 offline suite, köztük 123 új LM/reward/config ellenőrzés. Élő kliensrender
és valódi raid/trade/loot/note próba nem történt. Élő játék/WTF nem lett módosítva.
Részletes tervezési döntések és use-case audit: LOOT_MANAGER_AUDIT_HU.md.

Korábbi kiadások:
GuildDKP 0.3.11-beta1

ElvUI LootRoll szerinti 24x24 ikonok a 328x28 sávon BELÜL, szöveges gombok helyett.
Auto (DE ikon, világító keret=BE), érme (+STEP), kocka (roll), passz, beállítások.
Rollnál egyszeri /roll 1-100: nincs licitemelés vagy DKP-egyenleg lekérés.
Mentett MS/OS autoengedély automatikus egyszeri rollra is érvényes.
Szabály nélkül kézi kocka vagy a kör autoikonja; nem dob magától.
Dupla kattintás, STATE-frissítés, mások eredménye nem enged új dobást.
Saját kézi /roll rendszerüzenetét is figyeli; külön LM-döntőben a döntős újra dobhat egyszer.
Tesztcsíkon DKP / Roll váltó, helyi mintadobás valódi /roll nélkül.
Magyar/angol súgó frissítve. Élő render külön ellenőrzendő.

Korábbi kiadások:
GuildDKP 0.3.10-beta1

Natív AceGUI MS/OS kapcsolók és helyben szerkeszthető MIN/MAX/STEP.
Enter ment, Escape elvet, Tab mezőt vált; hiányzó spec első kapcsolása menti a szabályt.
Interaktív tesztcsík: Auto KI/BE, +STEP, Passz, rivális, külön LM számláló.
Valódi csíkon az Auto a jelenlegi körben kapcsolható, a limitek mentése nem indítja el.
A countdown csak az LM indításával fut. Kézi licit MAX/nettó korláttal.
Megnyert item mindkét figyelése törlődik; ismételt/idegen eredmény nem töröl.
Relatív upgrade háttérfrissítés, GLS-score invalidálás nélkül.
Offline natív GUI/protokoll/GLS/cache tesztek; élő render külön ellenőrzendő.

Korábbi kiadások:
GuildDKP 0.3.9-beta1

Licitáló → Licitcsík · teszt és pozíció: a valódi 328x28 ElvUI loot-track
tesztje, húzás, zárolás, horgony + X/Y, csak a csík helyzetének resetje.
/mgdkp test és /mgdkp hidetest. Preview nem indít licitet/rollt/chatet,
valódi kör nem írható felül teszttel. Pozíció karakterenként mentődik.

Loot típusa: felszerelésnél marad a GLS upgrade-szűrő; külön nézetben
raidtokenek, alapanyagok, vér és egyéb raidloot is figyelhető/licittárgy.
Primordial Saronite, Festergut/Rotface Acidic Blood, Sanctification tokenek
a tényleges Merfin/AtlasLoot forrásból, nem külön statikus gearlistából.
Az egyéb loot nézet nem GLS-számítás; ismételt példány megvásárlása engedett.
Kézi MAX és explicit mentett autoengedély / kézi Indítás. Nettó hard cap
azonos; ismeretlen adat/egyenleg nem kitalált szám. MS/OS szabályok megmaradnak.
Meglévő személyes összehasonlításcache változatlanul használható.

Korábbi kiadások (történeti):
GuildDKP 0.3.8-beta1

OS: közös táska/slot index és újrafelhasznált alapfelszerelési kontextusok.
Rövid, kb. 2ms célidejű munkaszeletek, körforgó ütemezés; folyamat közben
MS/OS/profil/raid váltás szabad, elhagyott katalógusmunka megszakítva.
Tényleges licitkör háttérmunkáját a tervezési váltás nem törli.
Nyitott bármely lenyílót vagy helyben szerkesztett vázlatot nem bont el redraw.
Mentett listán Szerk. = helyben lenyíló, aranykeretes MS/OS szerkesztő:
MIN/MAX/STEP, Mentés, Mégse, Spec törlése. Sorvégi × az egész itemet törli.
Mentés/törlés azonnal frissít, nem függ a scan időablakától.
Numerikus/string/itemlink ID-k egységesítve; eltérő MS/OS adatok összevonva,
ütköző régi szabály recovery historyban megőrizve. Egy sor egy valódi item ID.
A raidpanel figyelési beállításai is külön, arany szegélyű keretben vannak.
BiS/nettó ajánlás és az elkészült összehasonlításcache megmarad.
Nincs automatikus élőkliens-/WTF-telepítés vagy fájlátírás.

Korábbi kiadások (történeti):
GuildDKP 0.3.7-beta1

Mentett figyelések: tárgyanként pontosan egy 30px sor. Itemnév egyszer,
mellette MS/OS MIN/MAX/STEP, külön auto kapcsolók és Szerk. gombok.
Upgrade-választó: legnagyobb upgrade-százalék elöl, cache-találatnál is.
MAX-javaslat alapja a tényleges nettó DKP, nem az alap MAX.
Alap nem BiS példa: 1000 nettó / 5% upgrade → 200 DKP, 20% → 800 DKP.
GearLens BiS a választott profilban → teljes nettó DKP, ALL-IN MAX.
ALL-IN csak plafon, indulás továbbra is MIN, emelés csak ellenlicitre.
Ismeretlen nettónál nincs kitalált ajánlás. Mentett MAX csak explicit
alkalmazással és mentéssel változik; a nettó hard cap továbbra is kötelező.
Korábbi számításcache használható, nincs új GLS-számítási modell.

Korábbi kiadások (történeti):
GuildDKP 0.3.6-beta1

Külön Licitáló → Mentett figyelések (MS/OS) konfigurációs lap.
A raidpanelen nincs figyelési adatpanel; Szerkesztés a megfelelő tárgyra lép.
Az itemválasztó tooltipje csak a natív kattintható gombokra kerül;
a teljes keretek nem kapnak egérfogást. A lista nyitva marad számítás közben:
a konfigurációs újrarajzolás bezárásig vár, utána frissíti az eredményeket.
Balra igazított itemnév, külön összegek / MAX-javaslat / műveleti sorok.
A kész progress látható marad, nem keletkezik üres hely egy eltűnt csík miatt.
UI-kiadáskor megmarad a korábbi 0.3.5 számításcache; nincs új összehasonlítási modell.
Korábbi kiadások (történeti):

GuildDKP 0.3.5-beta1

Raidlista: kizárólag kiszámolt, még nem birtokolt GLS upgrade-ek.
Tárgytooltip a listában, kiválasztott tárgyon és a figyelési adatpanelen.
Egyszerű folyamat: upgrade kiválasztása → MAX → Figyelés mentése.
MIN/STEP alapból 10/10. MAX-ajánlás az upgrade %-ából, külön alkalmazással,
ismert nettó DKP-korláttal. Mentett MAX-ot nem ír át automatikusan.
Ki/be kapcsolható figyelési adatpanel külön MS/OS sorokkal és autolicit-kapcsolóval.
Kész összehasonlítás tartós cache-ben, pontos bemeneti kulccsal: azonos bemenet
esetén reload után sincs újraolvasás/számítás. Változó bemenet új eredményt kér.
Részletes HU/EN súgó a panelen és BIDDER_HELP_HU/EN.md.
Nem szükséges SavedVariables-reset. Élő játékba nincs automatikus telepítés.

Korábbi kiadások (történeti működés, az új leírás az irányadó):
GuildDKP 0.3.4-beta1

A betöltés a raidpanel megnyitásakor indul. A progress az itemlista fölé,
a panel saját AceGUI-vezérlőjébe került; nincs külön lebegő ablak.
Kontextusváltás után a scan folytatódik/újraindul; az első item kijelölődik.
Providerhiba konkrét oka látszik. Alap 10/100/10 és cache megmarad.

Korábbi kiadások:
GuildDKP 0.3.3-beta1

ICC: minden 10/25 NM/HC loot közös listában, módválasztó nélkül.
Alap 10 / 100 / 10. Az itemszabály közvetlenül a lista alatt szerkeszthető.
/mgdkp catalog: natív szerkesztő; /mgdkp: kompakt lootcsík.
A kiszámolt GLS delta használható, a proc/szett jelölés nem tiltókapu.
Tartós lootcache, személyes GLS-összehasonlítás újraszámolással.
Valódi színes progress-csík. Mentéstörlés/reset nem szükséges.

Korábbi kiadások történeti leírásai:
Mortoize's GuildDKP 0.3.2-beta1 — Merfin adatbetöltés és ElvUI lootcsík

GearLens kötelező függőség. MS aktív GLS-profil, OS választott GLS-profil.
A raidlista betöltését külön progress-csík jelzi: feldolgozott/összes és upgrade.
A hiányzó natív itemadatokat korlátos rejtett tooltip-kérések töltik be;
a már elkészült eredményeket új itemadat-esemény nem törli.
A kliens tényleges Merfin ItemDB + Token + Native335 + data-335 rétege tesztelt.
A licit fő sávja 328x28, teljes sávos countdownnal; az itemikon külön 28x28.
Indítás/Szünet és Passz, rollnál Dobás. MIN/MAX/STEP szerkesztése a … gombbal.
A régi nagy címsoros ablak helyett kompakt, húzható lootcsík van.
SavedVariables törlés vagy reset nem szükséges. Élő render még ellenőrzendő.

Korábbi kiadások:
Mortoize's GuildDKP 0.3.1-beta1 — konfigurációs javítás

Javítva az OS-profilválasztó nil name hibája (a GearLens short mezőt használ).
/ec → Mortoize's GuildDKP → Licitáló / RL / Loot Master: külön navigációs panelek.
A Licitáló alatt:
  Alapértékek és profil — MS és OS min/max/step, saját kasztú OS profil.
  Raid és upgrade-lista — forrás, tier, raid, nehézség, MS/OS, GLS upgrade-ek.
  Itemszabályok — mentett vagy kijelölt item min/max/step, automata, Mentés/Törlés.
  Licit és saját napló — csík, külső kedvencek, saját DKP.
A súgó új, első Beállítási panelek fejezetében mindez HU/EN részletesen szerepel.
Nincs szükség SavedVariables törlésre; az eddigi szabályokat megőrzi.
CONFIGURATION_FIX_HU.md: pontos ok és tesztbizonyíték. Élő kliensrender még ellenőrzendő.

Korábbi kiadási leírás:
Mortoize's GuildDKP 0.3.0-beta1 — licitáló kiadás, 2026-11-10

ELSŐ BEÁLLÍTÁS
/ec → Mortoize's GuildDKP → Licitáló: külön MS/OS 10 MIN / 100 MAX / 10 STEP.
OS-hez válassz GLS-profilt. /mgdkp catalog: raid/nehezség/MS-OS upgrade lista;
Wishlist gomb: itemenként külön min/max/step és automatikus indulás.
/mgdkp: az aktuális lootcsík.

Szabály nélküli új upgrade is feljön, de CSAK Indítás után licitál.
Plafon = min(MAX, nettó DKP). Ismeretlen egyenlegnél nincs licit.
Officer note olvasás híján az eredeti GuildDKP RL ?dkp válaszából kér egyenleget.
Ellenlicitek fedezetét is ellenőrzi; nem tekint minden beírt számot elfogadottnak.
A Szünet és a plafon miatti megállás után folytatható; a Passz végleges.
ROLL körben csak kézi Dobás van. A visszaszámlálást az RL lezárási hirdetése indítja.
Belépéskor helyi RW figyelmeztet az adott raid hiányzó itemkonfigurációjára.

Súgó / Help: az ElvUI konfigurációban HU/EN nyelv- és fejezetválasztóval.
Önálló kézikönyv: BIDDER_HELP_HU.md / BIDDER_HELP_EN.md.
Használati esetek és korlátok: BIDDER_AUDIT_HU.md.

A meglévő SavedVariables és officer note tartalma megőrzendő.
Az élő játékba nem történt automatikus telepítés. Offline Lua 5.1 ellenőrzés
készült; valódi raidchat, kliensrender és jogosultságpróba még szükséges.

Az alábbi régi leírás történeti; az új licitáló működésére a fenti kézikönyv irányadó.

ElvUI_GuildDKP 0.2.1 – ökoszisztéma-integrációs kiadás, 2026-11-09

A közös kiadás: InspectData 0.4.5-RC1, GearLens 0.10.1-RC1, GRM 2.1.1-RC1, GuildDKP 0.2.1.
A részletes aktuális ellenőrzés az INTEGRATION-RESULTS.json fájlban van. Korábbi leírások az alábbiakban történeti információt is tartalmaznak.
Frissítéskor a meglévő mappanevek és SavedVariables fájlok maradjanak meg; a kliens legyen bezárva.
Élő WoW renderelési/raidkommunikációs teszt nem történt; RC/beta csomagok, külön játékbeli ellenőrzés szükséges.

Az upgrade-javaslat az InspectData visszaadott U/C/M állapotát használja. A main/alt személycache és a két talentes ideiglenes snapshotcache legfeljebb 64 személyt tart fenn; scope/roster/purge váltáskor törlődik. A 30 percnél régebbi offspec-snapshot nem használható. A note-kezelés és licitprotokoll nem változott.

Mortoize's GuildDKP 0.2.0
WoW 3.3.5a (30300) · önálló ElvUI-modul

GYORS PRÓBA JÁTÉKBAN
1. Írd be: /mgdkp sim. Két kompakt ablak nyílik meg.
2. Az RL ablakban húzd a Próba-item gombot a „Húzd ide a lootot” mezőre.
   Kattintással is kiválaszthatod. Állítsd be a MIN-t, és kattints az Indításra.
3. A licitcsíkon adj meg MAX és STEP értéket, majd nyomd meg az Auto gombot
   vagy az Entert. A STEP=0 az RL által elfogadott legkisebb emelést választja.
   A Próba-ellenlicit gomb az RL ablakban raidchates ajánlatot szimulál.
4. Az RL ablakban válaszd a Lezárás, majd a Kiosztás gombot.
5. Az /ec → Mortoize's GuildDKP → Napló és próba alatt található a döntő roll,
   a foglalt loot és az olvasó ki-/visszakapcsolásának próbája.

A két ablak külön mozgatható a címsoránál. A pozíciók mentődnek.
A próba külön adatokat használ. Újrakezdés: /mgdkp sim reset. Kilépés: /mgdkp stop.

ÉLES HASZNÁLAT
/mgdkp rl         Az RL ablak megnyitása és a loot behúzása.
/mgdkp            A licitcsík megnyitása. A releváns új körök felugranak.
/mgdkp loot       Lootnapló, opcionálisan keresőszóval.
/mgdkp dkp        Saját DKP-levonások.
/mgdkp reset      Az ablakpozíciók alaphelyzete.

A részletes RL-, wishlist-, autolicit-, foglalás- és katalógusbeállítások az
/ec → Mortoize's GuildDKP alatt találhatók.

Az egyenleg forrása az officer note (N:nettó B:bruttó, opcionális G).
Közös banknál a mainhez vagy a bankhoz tartozó note adja a nettót. A megerősített
loot után csak a nettó mező változik. A Saját DKP a modul által rögzített
lootlevonásokat listázza. Az éles RL a beállított naplóíró karakter, officer note
írási joggal, raidvezetői vagy asszisztensi ranggal. A naplóíró alapból a guildvezető.

Az eredeti GuildDKP magyar és angol raidchat- és Raid Warning-hirdetéseiből is
megnyílhat a licitcsík. Ezekben a körökben a Licit és a Passz raidchatbe ír,
a Dobás a WoW dobása. Az ilyen körökön a kiküldött ajánlat látszik. A MAX/STEP
az új modul saját köreiben érhető el.
