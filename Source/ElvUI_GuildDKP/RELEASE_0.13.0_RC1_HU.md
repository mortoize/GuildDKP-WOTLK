# GuildDKP 0.13.0-RC1 — sidekick, raid nélküli korrekció és történet

## Kézi DKP, raid nélkül is

Officer Note írásjoggal a kézi jóváírás és levonás futó addon-raid nélkül is működik. A Guild DKP vagy Saját DKP sorára kattintva a főablak mellett nyílik a DKP-szerkesztő: célbank, Jóváírás/Levonás, összeg, kötelező indok, lapozható előtte/utána előnézet és Könyvelés. A DKP-karbantartás oldalon ugyanilyen szerkesztő és több bankos kiválasztás van. Egy alt–main közös bank csak egyszer kap módosítást.

A tényleges note-írás továbbra is soros, visszaigazoláshoz kötött, ütközésvédett és naplózott. Az előnézet nem ír egyenleget. Raid nélküli manuális sort csak a saját kezdeményező officer folytathat aktuális írásjoggal. Aktív addon-raidben megmarad a kijelölt RL pénzügyi szerepe. Az automatikus raidjutalom, lootkönyvelés és guildes query-válasz egyetlen írója nem változik. A GM resethez továbbra GM-jog kell.

## Strukturált választók és ablakok

A vesszővel írt névsor helyett kereshető sidekick-lista használható kijelöléssel, törléssel és a keresés találatainak csoportos kijelölésével. A banknevek mellett nettó/bruttó DKP, kereshető altnevek szerepelnek. Az üres kijelölés nem jelenti automatikusan az egész guild resetjét: annak külön, látható hatóköre van.

A bankkötés karaktere, bankösszevonás forrása/célja, foglalás átvevője és hibás pénzügyi művelet is választóból adható meg. A szabad szöveg az indoknál, keresésnél, névadásnál és export/import adatoknál marad; az opcionális item ID/link haladó megadás a lootválasztó mellett megmarad.

A normál kezelőablakok egymást váltják. A sidekick a főablak mellett fenntartott helyet kap; a kettő együtt illeszkedik a képernyőre. Bezáráskor visszaáll a méret. Lap- és ablakváltás elrejti a kapcsolódó sidekicket, popupot és fókuszt. A licitcsík külön használható marad.

## Raid-, loot- és karaktertörténet

A Részvétel lap először a raideket mutatja dátummal és névsorlétszámmal. Kattintásra a résztvevők látszanak, a Raidlista gomb visszalép. Raidbelépéskor a névsor és az online megfigyelések saját addon-raid indítása nélkül is rögzülnek. Ez önmagában nem indít pénzügyi raid-et és nem ad DKP-t.

A natív raidloot-üzenetek külön megfigyelési naplót kapnak. A már támogatott, megbízható legacy GuildDKP kihirdetésből a ROLL/DKP mód, rollérték és DKP-ár is megmarad; a kihirdetett nyertes és az igazolt natív átvétel külön állapot. A saját, visszaigazolt könyvelés elsődleges, az átfedő megfigyelés nem kettőzi a listát. Ismeretlen mód vagy költség ismeretlenként látszik, nem kitalált 0-ként.

A Karakterek lap a rögzített, ismert névsorú raidekben való előfordulást mutatja: például 4/6 raid, 67%. Ez helyi névsor-részvétel, nem a teljes guild életre szóló vagy végig online jelenlétének bizonyítéka. A névsor nélküli lootarchívum nem növeli a nevezőt. A karakter saját sidekickjén láthatók a lootjai és a ROLL/DKP/költség adatok. Az igazolatlan kihirdetés nem növeli az igazolt lootdarabszámot.

## Régi adatok és ellenőrzés

A jelenlegi helyi újmodul-mentésben és biztonsági másolatában nincs tegnapi raid/loot. A külön régi GuildDKP mentések lootHistory és raidLootSessions táblái is üresek. Ezek olvasása nem módosította a játékfájlokat. A tegnapi hiányzó névsor, item, nyertes és ár nem állítható elő biztosan egyenlegekből; meglévő másik kliensmentés vagy naplószinkron lehet további forrás. A kézi DKP-pótlás ettől függetlenül használható.

Offline Lua 5.1, eredeti ElvUI/FrameXML és modellezett pointer/réteg/transport ellenőrzés történt, beleértve a korábbi csomag hibáinak reprodukcióját. Az élő kliensrender, képernyőszéli viselkedés és szerveres note-ack még külön ellenőrzendő. Új TOC-modulok miatt a telepítés után teljes kliensújraindítás szükséges. A csomag nem települ automatikusan; nem történt éles DKP-kiosztás vagy kézi WTF-írás.
