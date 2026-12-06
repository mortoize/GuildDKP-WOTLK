# GuildDKP 0.12.0-beta1

Eredeti WoW 3.3.5a / 12340, Interface 30300, Lua 5.1, ElvUI 6.09 fork.

## Rendezett sablonszerkesztők

- A raid záró DKP külön Normal/Heroic sorban szerkeszthető, az adott célbossmód checkboxával és a hozzá tartozó összeggel.
- A Potion és a közös Flask/Elixir lépcsőtáblában minden lépcső önálló sor: Minimum, számított Maximum, DKP és Törlés. A következő minimum változása az előző maximumot gépelés közben frissíti, a mező fókuszának eldobása nélkül.
- A consumable checkboxok szélesebbek, az angol itemnevek és tooltipjeik megmaradnak. A Normal/Heroic jogosultság checkbox marad.
- A Tank és Healer bónusz külön sorban van. A DKP-policy és a lootidők korábbi túl keskeny mezői is teljes szélességet kaptak.
- Natív AceGUI inputok, ElvUI profilfontok/skinek, kék aktív keret és natív kurzor. A több soros konfigurációkód határoló kerete a viewporton marad, nem a növekvő scroll childon.

A jutalmazási szabályok nem változtak: boss-override teljes összeg, üres örököl, 0 nulla. A záró DKP célbossmód/HC-minimum kapuja nem törli a sikerhez kötött consumable/role bónuszt. Egy Potion és egy közös Flask/Elixir lépcső van; 1 flask vagy karakterenkénti Battle+Guardian pár = 1 egység, utána közös bankösszesítés. Tank/Healer közül egyszer a magasabb jogosult összeg jár.

## Loot és disenchanter

A Disenchanter választó mindig tartalmaz **Nincs** állapotot. Nincs, offline vagy Master Loot kiosztásra nem jogosult disenchanter esetén a DE-re szánt item az LM-hez kerül későbbi kézi döntésre. Ez 0 DKP-s tárolás, nem bizonyított Disenchant és nem új automatikus licit. A következő jogosult licit haladhat. Az LM-custody csak a tényleges átvétellel igazolt; fogadásképtelen LM esetén sem állítunk sikeres átvételt. Nem történik automatikus disenchant-cast.

Alapból csak az Epic útvonal bontott Normal/Heroic itemváltozatra. Poor/Common/Uncommon/Rare/Legendary közös szabályt kap; a korábbi eltérő Normal/HC értékek változatlanul láthatók, és csak explicit közösre állítással változnak. Korábbi, nem bontható minőségre mentett DE-választás megőrizve jelölt, nem tűnik el üres választóként. Az item saját változata számít, nem az instance aktuális módja. Ismeretlen Epic mód eltérő útvonalak mellett továbbra kézi döntésre vár. A közös lootnapló epic-only marad.

## Offline export/import

Az ElvUI GuildDKP konfigurációban új **Sablonok megosztása** oldal található: Export / Import / Guild.

1. Az Export lapon jelöld ki a mentett Raid, Loot, Consumable, Szerepbónusz és/vagy DKP sablonokat. Raidnél a **Kapcsolt sablonokkal együtt** alapból aktív; közös komponens egyszer szerepel a csomagban.
2. Mentsd a módosult forrássablonokat, majd készíts Exportkódot. A kijelölhető mezőből másold ki a kódot. A kód offline fájlban vagy más helyen is megőrizhető; az addon nem ír tetszőleges fájlt a játék sandboxán kívülre.
3. Az Import lapon illeszd be és kérj előnézetet. Az alapértelmezés **Új másolat**. Kijelölt sablon cseréje vagy meglévő sablon használata esetén kézzel válassz helyi célt.
4. A hiányzó külső kapcsolatot helyi sablonhoz kell kötni. Az előnézet megmutatja a különbségeket és csere esetén a hivatkozó raidprofilokat. A teljes kiválasztott összeállítás egyszerre kerül alkalmazásra; hibás kapcsolat/érték esetén nincs részleges import.
5. Az utolsó import visszavonható, ha azóta nem változtak a mentett sablonok és nincs érintett mentetlen vázlat. A nem érintett vázlatokat megőrizzük.

Új helyi ID-k készülnek, a raid->komponens kapcsolatok újrakötődnek. Azonos idegen ID vagy név nem jelent automatikus felülírást. A kikapcsolt flag, explicit 0 és üres boss-öröklés megmarad. Importált sablon saját szerkeszthető példány, nem gyári vagy védett profil.

A csomag csak a sablonok működési beállításait tartalmazza. Nem tartalmaz DKP-egyenleget, note-ot, main/alt kérelmet, loot-/esemény-/raidhistoryt, aktív licitet/sessiont, vázlatot, személyes wishlistet/foglalást, ablakpozíciót, nyelvet, saját Need/Pass opt-int vagy karakter-kinevezést. A meglévő helyi disenchanter-preferencia explicit helyi cserekor megmarad, új hordozható példányban Nincs.

Importhoz nem kell Officer Note írásjog vagy pénzügyi indok. Nem történik noteírás; a futó raid saját policy-snapshotja import és visszavonás után is megmarad. A pénzügyi backup külön funkció.

## Guildes megosztás

- Készíts exportot, majd a Guild lapon add meg a csomag nevét és válaszd a felkínálást. Bármely guildtag küldhet ajánlatot; a sablon nem kerül automatikusan mások beállításaiba.
- A fogadó a beérkezett ajánlatnál **Lekérést** választ. A letöltött csomag előnézete az Import lapra kerül; a hálózati feladó neve ott is látható. Alkalmazni továbbra kézzel kell.
- A guildcsatornán csak kis ajánlat megy; a teljes csomag a kérőnek WHISPER addoncsatornán, BULK prioritással. Nincs közönséges guild/raid chatüzenet. A DKP-whisper parancsok megmaradnak.
- Fogadás nem nyit ablakot és nem veszi el a szerkesztő fókuszát. Átvitel megszakítható; lejárat után újrakérhető; a saját ajánlat visszavonható.
- Legfeljebb 200 profil/csomag, 128 KiB belső szerializált tartalom, 256 KiB kód, 2 egyidejű folyamat és 10 beérkezett ajánlat; inaktív átvitel 60 s után lejár, ajánlat 5 percig él. Következő felkínálás legalább 10 s múlva.

A `MGDKP-CONFIG:1:` formátum ellenőrzőösszeggel, ASCII-védett UTF-8 karakterláncokkal és nyomtatható kódolással dolgozik a változatlan natív AceSerializer fölött. Új libraryfüggőség nincs. A megosztás külön `MORTGDKPCFG1` prefixet használ; a meglévő `MORTGDKP2`, raidprotocol3, policy4 és SavedVariables-név változatlan. Régi peerek licitálhatnak; az új megosztást csak támogató verziókkal lehet használni.

## Ellenőrzés és ismert próbahatár

Friss eredmények: `Development/Sharing0120` a fejlesztői repositoryban. A teljes 62 suite, BAR/WSP és ecosystem ellenőrzések új forrásra futnak. Új vizsgálatok: öt-típusú roundtrip és kapcsolatok, explicit csere/undo/vázlat-/aktívsession-védelem, UTF-8 és százalékjel, hibás/méretes/adattípusos csomagok, három elkülönített kliens kért blokkátvitele, két párhuzamos fogadó, duplikált/sorrendcserélt/sérült adat, idegen küldő, korlátok/cancel/timeout/guildváltás; natív vezérlő- és több soros inputfolyamat; DE candidate/receipt/következő licit.

Ezek offline Lua 5.1 és natív ElvUI/AceGUI kódra épülő modellpróbák. A C frame-/billentyű-/egér-/skinprimitívek részben modellezettek, a hálózati csomagokat tesztkliens-állapotok továbbítják. **A tényleges WoW renderelés, élő többklienses szerverkézbesítés és loot/trade eseménysorrend további klienspróba.** Ebben a kiadási munkában nem indítottunk játékot, nem vettük át az asztalt, nem telepítettünk a futó kliensbe, nem küldtünk valódi üzenetet és nem módosítottunk WTF-et.
