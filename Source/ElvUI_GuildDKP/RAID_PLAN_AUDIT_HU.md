# GuildDKP 0.3.3-beta1 – teljes raidlista, GLS-eredmény és cache

Felhasználói korrekció: a tervezés raid alapján történjen, 10/25 és NM/HC bontás nélkül. A teljes loot legyen konfigurálható, az alap MIN/MAX/STEP 10/100/10. A licitáló oldalból a felesleges külön ablakok kerüljenek ki. A stabil lootforrás tartós cache-elése kifejezetten engedélyezett.

## Miért maradt üres a lista?

A GuildDKP saját kapuja a GearLens Compare kiszámolt, véges, pozitív delta/upgrade eredményét is eldobta, ha annak uncertain/partial metaadata volt. A GearLens ezt többek között bármilyen proc-/szettváltozásra, illetve egy másik slot változatlan effektjének jelölésére is beállítja. Ez nem ugyanaz, mint a számítás hiánya. A valódi GearLens-szel reprodukált új tesztben a delta pozitív, az advisory flag igaz, és a korábbi consumer emiatt nem adott itemet.

Most a GLS numerikus eredményét és státuszát használjuk; az eredeti modell-metaadat megmarad, a közös InspectData/GS/GLS metrikák teljességi szabálya nem változik. A GuildDKP nem gyárt saját score-t és nem cseréli nullára a valóban hiányzó adatot. Negatív/equal eredmény, tankvédelmi downgrade és használhatatlanság továbbra sem licitcél.

## Konfiguráció és HUD

A kiválasztott raid mind a négy módját egyesíti, azonos ID-t egyszer tartva, a forrásmódokat megőrizve. A tényleges Merfin ItemDB/Native335 réteggel az ICC-unió 563 különböző loot ID, és a teszt igazolja, hogy ez pontosan a négy mód halmazuniója. Nincs méret- vagy nehézségválasztó a bidder konfigurációban.

A forrásból származó összes item azonnal választható, GLS-felirata később frissül. Birtokolt/más kasztú/nem felszerelhető loot is konfigurálhatóként látszik, de ettől az automata nem licitál rá. A szabály szerkesztője közvetlenül a kiválasztó alatt van: MS/OS, MIN/MAX/STEP, auto, Mentés/Törlés. Két bidder lap marad: alapértékek/profil; raid/itemszabályok. A régi /mgdkp catalog is ide vezet. A régi RL-foglalás/kiosztás külön marad.

A 328×28-as fő licitcsíkon szerepel az item, aktuális ár, MAX, nettó DKP és countdown. Alatta nincs állandó státuszbekezdés; csak valódi megállási/lekérési ok látszhat. Összegszerkesztő a … gombbal. A feldolgozás külön valódi StatusBar, kontrasztos háttérrel, színes kitöltéssel, százalékkal és darabszámokkal; nem egy leíró bekezdés helyettesíti.

## Tartós cache

ElvUI_MortoizeGuildDKPDB.lootCatalog schema=1: legfeljebb 96 realm/frakció/provider/raid/provider-version kulcsú nézet. Csak item ID, boss, tier, mód és forrásmeta kerül ide, stat/score/karakteradat nem. Gyors cache-hit újraépíti a session raiditem-indexet providerhívás nélkül. Providerverzió-váltás új beolvasást indít; explicit frissítés törli és újraolvassa az adott kulcsot. A személyes gear/profil/bag GLS-eredmény session- és kontextuskötött, nem tartós ebben a cache-ben. A személyes és guildmentések nem törlődnek.

## Ellenőrzés

- Valódi GLS: kiszámolt pozitív összehasonlítás advisory flag mellett is használható, a metaadat megtartásával; OS bag/MH+OH és ownership regresszió változatlanul ellenőrzött.
- Valódi Merfin API + teljes native-335 adatréteg: 563-as ICC-unió, nincs hiányzó vagy duplikált ID a négy módhoz képest.
- Cache: második olvasás provider nélkül; providerverzió-váltás; kézi frissítés; új session-index rekonstruálása a mentett cache-ből.
- 107 natív konfigurációs ellenőrzés, tényleges ElvUI AceConfig-regiszterrel; az összes loot megjelenik, a módválasztó hiányzik, az editor ugyanazon a lapon van.
- 80 licitáló ellenőrzés, 19 pipeline/geometria ellenőrzés, uncached 40-itemes folyamat; teljes protokoll/note regresszió és ökoszisztéma-audit.

A tesztek offline Lua 5.1 bizonyítékok; nem állítanak élő kliensrender- vagy valódi raidchat-próbát. A csomag nem települ automatikusan a játékba, WTF-fájlt nem módosítunk.
