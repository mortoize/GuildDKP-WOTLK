# GuildDKP 0.11.0-beta1

2026-11-29. Eredeti WotLK 3.3.5a / Interface 30300 / Lua 5.1 / ElvUI 6.09.

## Sablonok

Az EC-ben, az RL sablonjai alatt külön Raid, Consumable, Szerepbónusz és DKP könyvtár található; a Loot Master alatt saját Loot könyvtár van. Mindegyik létrehozható, másolható, névmezővel átnevezhető, menthető, visszatölthető és törölhető. A gyári sablon és az utolsó is törölhető. Mentetlen vázlat mellett a sablonváltás/új példány készítése mentést vagy visszatöltést kér.

A hivatkozott komponens törlésekor a megerősítés felsorolja az érintett raid sablonokat. Hivatkozásuk kiürül, hiányzó kötelező komponenssel új raid nem indul. A futó és lezárt raid saját szabálymásolata változatlan marad.

Az érintetlen 18 gyári WotLK 10/25 sablon 0 DKP-val és kikapcsolt jutalmazással indul; közös egyszerű Loot/DKP alapot használhat. Korábban egyedileg beállított sablonokat nem vonunk automatikusan közös szerkesztés alá. A törölt gyári sablon csak a külön visszaállító művelettel kerül vissza.

## Szerkesztés és bossjutalom

A számmezők a natív AceGUI EditBox/fókuszkezelést használják. A gépelés külön vázlatba kerül, és a Mentés több mezőt Enter nélkül együtt validál. Hibás érték mellett a többi vázlat nem vész el. A háttérfrissítés fókuszos konfigurációs mező mellett elhalasztott.

Normal/Heroic külön alap bossjutalom és kapcsoló. A bossonkénti összeg a **teljes jutalom**, az alapot helyettesíti. Üres = alapérték, beírt 0 = nulla. Például 10 alap és 15 Lord Marrowgar esetén 15 jár. Bossnevek listából és angolul; raidváltás az adott raid bosslistáját mutatja, a korábbi raid kivételeit megőrzi.

## Raid záró DKP

Külön oldal: engedélyezés, sikercél boss, Normal/Heroic checkboxok, minimum HC boss és a két záróösszeg. A tényleges célboss-mód választ összeget. Az előírt mód vagy HC-minimum el nem érése **csak a záró DKP-t tiltja**: a raid lehet sikeres, consumable- és szerepbónusz járhat. Sikertelen lezáráskor ezek nem járnak; a már megszerzett bossjutalom megmarad. A zárójutalom a siker pillanatában jelen lévőknek jár.

## Consumable és szerepbónusz

Pontosan két csoport, checkboxos high-end raid itemválasztással és csoportonként egy közös lépcső:

- Potion: a kijelölt potionök használatai összeadódnak. Például 6 Potion of Speed + 5 Potion of Wild Magic = 11 használat.
- Flask / Elixir: **1 flask vagy 1 Battle + Guardian elixirpár = 1 egység**. Karakterenként párosítunk, utána a main/alt közös bank egységeit összegezzük. 2 flask + 3 Battle + 2 Guardian = 4 egység. Két alt fél párja nem áll össze.

A legmagasabb elért lépcső egyszer jár; a két csoport jutalma összeadódik. A maximumhatárt a következő minimum adja. A Normal/Heroic checkbox a tényleges sikermódot szűri, a számlálás a teljes megkezdett raidből származik. Meg nem figyelt használat ismeretlen, nem bizonyított nulla.

Külön Szerepbónusz sablon: Tank / Healer kapcsoló és összeg. Siker esetén közös bankonként egyszer a magasabb jogosult összeg jár.

## DKP működési szabályok

Nettóplafon, minimum nyitólicit, minimális emelés/STEP, aukcióplafon és a kézi decay alapértékei külön DKP sablonban vannak. Mentése nem kér indokot és nem ír Officer Note-ot. A tényleges kézi plusz/mínusz, decay, korrekció és kivételes lootfelülbírálás továbbra is jogosultsághoz, előnézethez és indokhoz kötött.

Tiszta ROLL aukcióban nincs pénz, DKP-minimum vagy STEP. Vegyes lootnál csak a DKP cellára irányított item használja a DKP sablon árait. A nettóplafon és az aukcióplafon eltérő fogalom; a licitáló személyes MAX-a külön marad. Raiden kívüli használathoz külön választható alapértelmezett DKP sablon.

## Loot és automatikus sor

A Loot sablon külön állítja a játék lootmódját (meglévő/Group Loot/Master Loot), küszöbét, az LM-begyűjtést, natív kiosztást, licitidőt és licitindítást. A natív beállítást csak a tényleges raidvezető alkalmazza, harc után; az API-kérés után a játék állapotának visszaolvasása igazolja. Utólagos kézi lootmódváltást nem kényszerítünk vissza.

Minőség x Normal/Heroic itemmátrix: DKP, ROLL, Disenchant, tárolás, kézi döntés vagy figyelmen kívül. Gyors kitöltés: minden licitelt item DKP / Normal ROLL és Heroic DKP / minden licitelt item ROLL. Szürke/fehér alapból kimarad. A pontos itemváltozat számít, táskás tárgynál nem a jelenlegi instancemód. Ismeretlen eredet kézi döntésre vár.

A begyűjtés, licitindítás és kiosztás külön funkció. Egyéni foglalás megelőzi az általános BoE-kivételt és a mátrixot. Hiányzó foglalt átvevő kézi rendezést igényel. Group Lootban csak a saját Need/Pass vezérelhető, külön opt-in és canNeed ellenőrzés mellett. Begyűjtési kérés nem átvétel és nem DKP-költés.

Kézi indítás az alap. Választható boss után automatikus sor vagy kézzel indított folyamatos sor. A sor egyszerre egy kört indít, és vár a combat, itemadat, custody, döntetlen, átadás és note-ack rendezésére. Megszakítás után nem indul újra magától. Újratöltött sor ellenőrzésig szünetel. Az automatikus boss-sor csak azonosított bossloot-batchből indul; bizonytalan chest/forrás kézzel indítható. A Sor indítása az elérhető kész loot teljes sorát kifejezetten is elindíthatja.

Zöld/kék item kaphat feldolgozási útvonalat, de a minden raidtag számára olvasható közös raidloot-napló továbbra is **csak epic**. Az LM feldolgozási sorában a többi minőség is megtekinthető. Táskás trade továbbra is natív játékosművelet.

## Közös indítás és gyors elérés

`/mgdkp raid`: külön Raid indítása panel. Válassz megfelelő raid/létszám sablont, RL-t, LM-et és a kapcsolt négy komponens esetleges alkalmi felülírását. A részletes előnézet a tényleges feloldott értékeket mutatja. Külön LM is javasolhat összeállítást; az RL áttekinti és elfogadja. Az egyező helyi profil-ID nem jelenti másik kliens konfigurációjának egyezését, ezért a teljes szabálytartalom kerül szinkronba. A másik fél sablonkönyvtárát ez nem írja át.

Külön RL/LM esetén mindkét félnek új sablonkezelést támogató addon kell; capability-kérés után az indítást újra kell kérni. DKP-hoz tényleges RL noteírási jog és a meglévő controller-jóváhagyás kell. Tisztán díjmentes ROLL összeállítás e jog nélkül is vezérelhető, de nem kap pénzügyi írási engedélyt.

`/mgdkp queue`: a külön loot feldolgozási sor, indítás/szünet/folytatás/leállítás és indokolt kézi itemútvonal. Az LM panelen is külön gombja van. `/mgdkp rl`, `/mgdkp lm`, valamint a korábbi minimap-kattintások és ElvUI mozgatók megmaradtak.

## Migráció és ellenőrzés

A régi különböző itemenkénti/módonkénti consumable-lépcsők archiváltak. A kiválasztást felajánljuk, de az új közös jutalom beállításig kikapcsolva marad; nem számolunk találomra összeget. Eltérő korábbi szerepösszegek vagy módengedélyezések szintén felülvizsgálandók. Kikapcsolt régi főkapcsoló mellett a tárolt jutalomösszegek nem aktiválódnak. Már futó régi raid saját korábbi pillanatképével zárható, jutalmat utólag nem számolunk újra.

Megmarad a mappanév, SavedVariables, `MORTGDKP2`, a modern protocol 3 és a legacy adapter; a feloldott policy séma 4. Angol item/boss/spell/class/spec nevek maradnak, a kezelési szövegek HU/EN nyelvűek. Más addon vagy a játék konfigurációja nem változott.

Offline tesztek: valódi Lua 5.1 forrás/TOC, eredeti AceGUI/ElvUI Lua-szerződések frame-mockokkal, több elkülönített kliens comm/finance eseményei, új csoportjutalmak és loot-sor. Részletes bizonyíték: `Development/Profiles0110`. Ez **nem natív C render-, hardware egér-, taint- vagy élő szerveres validáció**. Játék nem indult, telepítés és WTF-módosítás nem történt.
