# GuildDKP 0.12.0-beta4

Eredeti WoW 3.3.5a / 12340, Interface 30300, Lua 5.1, ElvUI 6.09 fork.

## Görgetős mező javítása

A műveleti panel pénzügyi import/export mezője név nélkül használta a `UIPanelScrollFrameTemplate` sablont. A 3.3.5 FrameXML `ScrollFrame_OnLoad` a keret nevéből keresi a scrollbar gombjait, ezért ez a kliensen nil-concatenation hibát okozott. Minden ilyen több soros mező most saját, egyedi nevet kap. Az addon további template-használata is átnézve; a fő műveleti scroll már névvel rendelkezett.

A mező fókuszkerete a fix, 160 magas viewporton marad. Hosszabb tartalomnál csak a scroll child nő. A natív kurzorkövető és görgetési callbackek mozgatják a látható területet; a scrollbar megkapja az ElvUI skinjét. Az aktív keret kék, a kurzor villogása és a beviteli callbackek megmaradnak.

## Egymást fedő panelek javítása

A választóablak korábban ugyanazon a DIALOG rétegen nyílt meg, mint a több szinttel mélyebb görgetett háttérpanel. Az egyszerű Raise nem biztosította, hogy a háttér mezői a választó mögött maradjanak. A screenshoton látható hosszú mezők és a GRM-gomb így a választóablak elé kerülhettek.

A választás, megerősítés és a régebbi beviteli űrlap közös FULLSCREEN_DIALOG rétegezést használ. Megnyitáskor a saját inputok/backdropok szintje is a megemelt ablakhoz igazodik; a kereső kattintható marad. Műveleti lapváltáskor és a háttérablak bezárásakor a hozzá tartozó választó/megerősítés bezáródik, a kereső fókusza megszűnik.

További rendezések:

- A külön ablakok közös, rendelkezésre álló képernyőmérethez igazodó skálázást kaptak, a választó-, megerősítő-, katalógus-, lista-, napló- és beviteli ablakokra is.
- A gombfeliratot a gomb bal/jobb belső széléhez kötjük, egysoros megjelenítéssel; hosszú szöveg nem lóghat át a szomszédos vezérlőbe.
- Az LM ajánlatsorainak 24 magas gombjai korábban 23 távolságra követték egymást. A gombok 22 magasak, így külön kattintási területük marad.

A kompakt licitcsík geometriája, a konfigurációs menüfa, az arany szakaszok és a meglévő adat/licit/DKP/kommunikációs szabályok megmaradnak. Nem szükséges SavedVariables-törlés vagy profil-alaphelyzet.

## Ellenőrzés

Aktuális bizonyíték: `Development/Fix0120Beta4`.

A változatlan beta3 ZIP-en reprodukáltuk a megadott ScrollFrame_OnLoad hibát az eredeti 3.3.5 FrameXML kóddal. Emelt háttérpanel mellett a régi választó eltakarását is reprodukálja a geometriai/rétegmodell. Az új suite 71 ellenőrzéssel fedi a javított rétegezést, a kereső valódi geometriai kattintását, a választósorok panelen belüli helyét, mind a 11 műveleti oldalt HU/EN nyelven, több cached multiline mezőt, natív kurzorgörgetést, lapváltást/bezárást, a többi külön ablak megnyitását és a 800x600 méretre illeszkedést.

Az eredeti FrameXML Lua fut, a template gyermekkereteit, frame/input/rétegezési C primitívjeit a teszt modellezi. Ez nem tényleges kliensrender-ellenőrzés. Ebben a feladatban nincs játékindítás, átvétel, telepítés, valódi guildüzenet vagy WTF-módosítás. A beta3 ZIP megmarad.
