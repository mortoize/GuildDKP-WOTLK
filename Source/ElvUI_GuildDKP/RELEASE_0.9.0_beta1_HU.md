# GuildDKP 0.9.0-beta1 — kezelőpanelek és raid sablonok

2026-11-28. WotLK 3.3.5a / Interface 30300 / Lua 5.1, ElvUI 6.09. A három szerep és az eddigi pénzügyi/loot adatok megmaradnak.

## Raid indítása és egyszerűbb sablonok

Az RL raid instance-be lépésekor a felismert raid, 10/25 létszám és aktuális mód megjelenik a külön indítópanelen. A sablonválasztó csak az adott raid/létszám mentett sablonjait kínálja. Egy sablonban együtt van a Normal és Heroic policy, ezért nem kell minden bossnál sablont cserélni. A felajánlás nem indít raidet: külön Indítás szükséges. A korábbi opt-in automatikus indítás megmarad. Folyamatban lévő raid nem cserélődik le, harcban a felajánlás halasztott; az EC-ben kikapcsolható.

Az EC / RL / Raid sablonok alatt egyetlen Normal/Heroic jutalommátrix van: módonkénti jutalmazáskapcsoló, alap bossjutalom, záróbónusz és minden ismert boss saját sora. Üres bossmező az alapösszeget jelenti. Az összegek és a kapcsolók külön szabályok; kitöltés után kapcsold be a kívánt mód jutalmazását, és mentsd a sablont. Indítás a mentett változat pillanatképét használja.

18 beépített sablon: Naxxramas, The Eye of Eternity, The Obsidian Sanctum, Ulduar, Trial of the Crusader, Onyxia's Lair, Icecrown Citadel, The Ruby Sanctum, Vault of Archavon, mind 10 és 25 főre. Jutalmazásuk alapból kikapcsolt, minden összeg 0. A korábbi saját sablonok és kijelölés megmaradnak; ezek mellé kerülnek a kész sablonok. A később törölt kész sablon nem születik újra minden belépéskor.

A célboss angol nevű listából választható, alapértéke a raid szokásos végbossza. Ulduar: Yogg-Saron, Algalon külön választható; VOA: Toravon, a cél módosítható. A Council, Horsemen, Beasts és Twins egy encounter, nem NPC-nkénti jutalom. Különleges encountereknél DBM kill vagy indokolt kézi igazolás szükséges, egyszerű NPC-halálból nem találunk ki teljes győzelmet.

A minimum HC-bosszám kizárólag a záróbónusz további feltétele. Példa: minimum 8, nyolc HC és Normal The Lich King -> Normal záróösszeg; hét HC -> nincs záróbónusz. A siker és a sikerhez kötött consumable/szerepbónusz külön marad. A tényleges killmód határozza meg a bossösszeget; a célboss tényleges módja a záróösszeget. A számláló a különböző encountereket számolja, összegektől függetlenül, ismételt killjelzés nélkül. Natív Heroic az ICC/TOC/RS raideknél érhető el; Ulduar Hard Mode külön fogalom, itt nem kezeljük Heroicként. A többi raid HC-oszlopa inaktív.

## Consumable táblázat

A kiválasztott sablon/mód és item szabálya Minimum darab / Maximum darab / DKP / Törlés táblázatban szerkeszthető. A maximum a következő minimum mínusz egy; az utolsó korlátlan. Példa: 0–10 = 0, 11–20 = 10, 21+ = 20 DKP. Új lépcső külön gomb, mentés előtt szám- és dupla-küszöb ellenőrzés. A Szabály mentése a sablont is menti; az aktívan szerkesztett mezőt Enter nélkül is átveszi. Kizárólag potion/elixir/flask, itemenként saját lépcsők, külön itemek jutalmai összeadódnak. A megfigyelés lefedettsége továbbra a valós combatlogtól és résztvevőktől függ.

## Tartós konfiguráció és játék közbeni kezelés

EC: sablonok, jutalmazási/logikai szabályok, tartós licit-/reserve-beállítások, licitáló figyelések, nyelvek, megjelenés és súgó. A kézi raid-/boss-/DKP-műveletek, kérelmek, natív lootmód, mentés/import/restore és diagnosztika külön kezelőablakban vannak. Az EC panelnyitói ezt az ablakot nyitják; a pénzügyi jogosultság, indok, előnézet és napló nem változott.

A kör alakú minimapikon saját átlátszó grafika és tooltip, a műveletek:

| Kattintás | Panel |
| --- | --- |
| Bal | Licitáló |
| Jobb | Loot Master |
| Középső vagy Shift+bal | Raid Leader |
| Shift+jobb | Kérelmek |
| Ctrl+bal | Raidloot |
| Ctrl+jobb | Pénzügy |
| Alt+bal | EC |

Az ElvUI mozgatók kezelik a főablakokat, a licitcsíkot és a szabad launchert. Meglévő ElvUI profilpozíció elsőbbséget élvez a korábbi helyi ponttal szemben. Carbonite begyűjtés alatt a dock kezeli az ikon helyét; a saját mover nem ír rá. Harcban geometriai módosítás halasztott.

## Licitáló és roll

A Mentett figyelések oszlopfejlécei jelzik az MS/OS automatikát és MIN/MAX/STEP értékeket. Az új itemszabály-választó kizár minden már mentett itemet, akkor is, ha csak az egyik spec van beállítva. Mindkét spec a meglévő sorból szerkeszthető.

A csíkon saját Auto, Emelés, Roll, Pass és Beállítás ikonok vannak. A tesztcsík a számláló kézi indításáig teljes. Szélessége 300–800 között állítható, Középre és ElvUI mozgatás külön gomb; ugyanaz az elrendezés érvényes az éles csíkra.

ROLL szakaszonként egy érvényes 1–100 dobás fogadható el karakterenként. Csak az azonos legmagasabbat dobók kerülnek új döntőbe, ismételt döntetlennél újra csak ők. Azonos DKP-bankhoz tartozó külön karakterek ROLL-ban önálló résztvevők; DKP-licit és fedezet továbbra bankalapú. Újracsatlakozáskor a korábbi kör dobása nem tiltja a jogosult új döntőt.

## Frissítés és ellenőrzés

A csomag ElvUI_GuildDKP könyvtárát kell frissíteni, a SavedVariables megtartásával. Mappanév, SV-név, MORTGDKP2 prefix és modern/legacy wire-kompatibilitás megmarad. A korábbi háromszerepes használat részletei: RELEASE_0.8.0_HU.md; ennek felületi útvonalait ez a kiadás pontosítja.

Friss offline bizonyíték: Development/Rework090. Valódi TOC/Lua 5.1, eredeti AceGUI és ElvUI FontTemplate, szigorú UI mock, külön szerepes protocol-/whisper-/loot-/pénzügyi regresszió. A moverpróba API-szerződést ellenőriz; nem natív képernyő- vagy egérteszt. Élő kliensben külön ellenőrzendő az ikon/dock rajza, mozgatók és mezők kattinthatósága, instance-/DBM-/loot-/trade események és note-ack. Játékot nem indítottunk, telepített addont és WTF-et nem módosítottunk.
