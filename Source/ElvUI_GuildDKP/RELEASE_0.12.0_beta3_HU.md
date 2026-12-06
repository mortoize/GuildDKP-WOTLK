# GuildDKP 0.12.0-beta3

Eredeti WoW 3.3.5a / 12340, Interface 30300, Lua 5.1, ElvUI 6.09 fork.

## Címmel ellátott szakaszok

A Foglalások képernyőn bevált keretezés most közös felületi szabály: az összetartozó vezérlők arany címmel és arany szegéllyel jelennek meg. A konfiguráció az ElvUI eredeti InlineGroup vezérlőjét használja. Ez az oldalon belüli csoportosítás; a Licitáló / Raid Leader / Loot Manager menüfa változatlan.

- A kiválasztott sablon és kezelése egy doboz: választó, név/Új/Másolás/Törlés, vázlatállapot és Mentés/Visszatöltés, az adott oldal lehetőségei szerint.
- A témához tartozó beállítások külön címes dobozt kapnak: bossjutalom, záró DKP, kapcsolt sablonok, szerepbónusz, DKP-szabályok, lootkezelés.
- A Potion és Flask/Battle/Guardian Elixir itemválasztók külön címes csoportok. A közös jutalomlépcső önálló doboz, belül a megszokott minimum/maximum/DKP/törlés sorokkal.
- A Licitáló profiljai, figyelései és szerkesztői, a licitcsík beállítása/próbája, az Export/Import/Guild, valamint a súgó keresése és olvasója is követi a csoportosítást.
- A külön játékbeli ablakok arany keretet kapnak. A raidvezérlő lista/részletek és a műveleti panel navigáció/tartalom területei vizuálisan elválnak. A dekoráció nem fogad egérkattintást.

Nem kap minden cella külön dobozt: a teljes szélességű névtelen táblázatsorok közös kereten belül maradnak. A kompakt licitcsík mérete és moverje megmarad; a lenyitható DKP-mezőcsoport meglévő kerete arany. Az aktív szövegmező továbbra kék keretet és natív villogó kurzort használ, így az aktív szerkesztés elkülönül a csoporthatártól.

A meglévő profilok, sablonazonosítók, vázlatok és mentési műveletek ugyanazok. Nem változik a DKP-, roll-, loot- vagy kommunikációs szabály. A csoportosítás ugyanazokat a vezérlő- és callback-objektumokat helyezi a szakaszokba.

## Közös widgetek

Az arany szegély nem globális skinmódosítás. Az addon saját szakaszjelölője csak a megfelelő natív keretet színezi, és hide/release után visszaállítja annak eredeti teljes RGBA-színét. Ha a figyelésszerkesztő és a közös szakaszjelölő egyszerre színezi ugyanazt a keretet, közösen tartják nyilván a használatát; az utolsó felhasználó elengedésekor áll vissza az eredeti állapot. Más addon közös vezérlőjén nem maradhat GuildDKP-színezés.

## Általános fejlesztési követelmény

A felhasználó kérése alapján a címes arany szakaszkeret minden további új vagy módosított addonpanel követelménye. A részleteket a közös `_Knowledge/STANDARDS.md`, a kanonikus gyökér `AGENTS.md` és a `Development/AGENTS.md` tartalmazza. Más addonok meglévő felületét ez a kiadás nem írja át.

## Ellenőrzés

Aktuális bizonyíték: `Development/Sections0120Beta3`.

Az új suite a teljes konfigurációs fán ellenőrzi a csoporthatárokat és a meglévő beállítások/callbackek megtartását, a HU/EN nézetet, az ismételt felépítést és a közös border-tulajdonosok eltérő kioldási sorrendjét. Az eredeti AceConfigDialog, InlineGroup, Flow és ElvUI widgetek futnak: 650/780/1000 szélességnél külön sablon/jutalom doboz, működő pointer/fókusz, arany csoportkeret és kék aktív mező. A korábbi menüfa-, mező-, sor-, licitcsík- és whisper-tesztek is az aktuális forrást ellenőrzik.

A natív Lua kód valódi, a kliens C frame/input primitívjei modellezettek. A tényleges képernyőn még ellenőrizendő a saját UI scale/font melletti görgetés, címek, egér és kurzor. Nincs játékindítás, átvétel, telepítés, valódi guildüzenet vagy WTF-módosítás. A korábbi ZIP-ek megmaradnak.
