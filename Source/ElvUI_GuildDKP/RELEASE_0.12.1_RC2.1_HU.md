# GuildDKP 0.12.1-RC2.1

Javítás a raidindítás, letiltott RL-választók, automatikus jutalmazás és a kezelőablakok hibáira.

- A raidfelismerés a 3.3.5 hételemű GetInstanceInfo válaszával is működik, az instance nevéből. Az opcionális nyolcadik map-ID továbbra használható. ICC/RS dinamikus Normal/Heroic mód, valamint 10/25 létszám megmarad; kültéri vagy ismeretlen helyből nem keletkezik raid.
- A Raid oldal sablon-, RL-, LM- és komponensválasztói ismételt frissítés után is használhatók. Ezek helyi előkészítő beállítások; a valódi DKP-műveletek külön ellenőrzik a kijelölt írót és az Officer Note írásjogát.
- Egy közös belépési folyamat választ illő raid/létszám sablont, majd automatikusan indít vagy felajánlja az indítást. Eltérő létszámnál a saját sablon előzi a gyári alapot. Az illő kézi választás megmarad. Harc vagy peer-ellenőrzés alatt vár; sikertelen indulás látható kezelőoldalt és hibaüzenetet ad.
- A mentetlen vázlatok megmaradnak. Indításhoz szükség esetén a megfelelő Raid/Loot/Consumable/Szerepbónusz/DKP szerkesztőn Mentés vagy Visszatöltés kell. A Raid oldalon közvetlen Sablon szerkesztése / mentése gomb található.
- A Raid vezérlő és Raid/DKP kezelő egymást váltja, olvasható natív ElvUI háttérrel. A gombsúgó oldalra kerül, és váltáskor eltűnik.
- Az RL és Raidloot oldalon külön Lootelőzmények és Részvételi előzmények gomb van. Parancsok: `/mgdkp loot`, `/mgdkp attendance`; a Napló ablak Részvétel lapja helyben tárolt raidek között keres. Az egérsúgó mutatja a bankot és az online megfigyelések számát. A puszta névsor-pillanatkép külön jelölt, nem kitalált online részvétel.
- Az üres loot- és részvételi napló magyarázatot mutat. Adatgyűjtés az addon-raid indulásától történik. Nem rögzített korábbi raid vagy loot utólag nem rekonstruálható.

A jutalomösszegek, sablonok, mentésformátum, protokoll és note-ack könyvelés megmaradnak. Kikapcsolt jutalmazás vagy 0 DKP nem válik automatikusan fizető szabállyá. A zárójutalomhoz az aktív raid sikere és a sablon feltételei is szükségesek.

Ellenőrzés: Lua 5.1 offline regresszió, az érintetlen RC1 csomag hibareprodukciói, eredeti ElvUI/FrameXML kód és modellezett pointer/rétegpróbák. Külön próba igazolja a natív Loot Mastertől eltérő RL kézi DKP-jóváírását, bossjutalmát, automatikus zárójutalmát, note-ack és duplázásvédelmét. A valódi mentett beállítás csak izolált tesztmásolatban szerepelt. Élő játékbeli render, egér, raid és szerveres Officer Note visszaigazolás még ellenőrizendő. Ez a kiadás nincs automatikusan telepítve.
