# GuildDKP 0.3.5 – upgrade-tervezés, figyelések és cache

A korábbi teljes lootlista megjelenítését felülírja a felhasználó új kérése:
csak kész, pozitív, még nem birtokolt MS/OS upgrade kerül az itemválasztóba.
A külön mentett figyelések panel nem upgrade-lista: a korábbi tervek ott
megmaradnak szerkeszthetően, automatikájuk közvetlenül kapcsolható.

## Számítás és cache

GuildDKP továbbra is kizárólag GearLens Compare fogyasztó, nem score-producer.
A tíz másodperces kész-eredmény TTL megszűnt; a session keret 4096, nem 512.
Külön SavedVariables bidComparisons schema=1: pontos determinisztikus
bemeneti szerializálás (nincs hashütközés), karakter/realm, producer- és
consumer-verzió, spec/profil, context, modellbeállítások, OS baglinkek.
A nem számítási advice/profile cache, revisionszámláló és a weightsből
származó, lustán számolt divisor nem érvényesít újra.
Hat bemeneti snapshot, snapshotonként 4096 eredmény; max 256 KiB kulcs.
Nem szerializálható bemenetnél csak session cache, nincs pontatlan kulcs.
TIER/OWNED/PROFILE/DATA nem tartós kész eredmény. Birtoklás/tier kapu
cache-olvasáskor is megmarad. Más context nem kaphat régi delta/pct-t.
Cache-találat nem hív Compare-t, nem kér itemadatot. Lootcache-frissítés
nem dobja el az érvényes személyes számításokat.

## MAX-javaslat és UI

Javaslat = min(alap MAX, ceil((MIN+(MAX-MIN)*min(upgrade%/küszöb,1))/STEP)*STEP).
Alap küszöb 20%; 5% → 40 DKP a 10/100/10 keretből. Állítható 1–100%.
Ismert nettó DKP további korlát, minimum alatti egyenlegnél nincs javaslat.
Nem itemár-adatbázis; nincs néma MAX-átírás vagy automatikus bidengedély.
Az éles BidDecision nettó DKP hard capje változatlanul megmarad.

Valódi natív AceGUI dropdown-item, dropdown és Label származtatások
adják az itemtooltipet. Pooled widget új itemértékét használják, nem
korábbi closure ID-t; elhagyás/elrejtés bezárja a tooltipet.
Mentett szabályok inplace opciótáblája minden mentés/törlés után frissül.
Autolicit kikapcsolása az aktuális kört is megállítja, szabály/összeg nem vész el.

## Ellenőrzés

Lua 5.1 regressziók, actual ElvUI AceConfig schema, natív AceGUI item/Label
hover/pool lifecycle, actual GearLens Compare és cache-hit vizsgálat,
600+ elem/reload/gear-stat/model/OS-bag cachepróbák, MS/OS közvetlen
kapcsolók, MAX-javaslat és nettó korlát. A jelentés a friss forráshash-ekkel
a BIDDER_TEST_RESULTS.json. Élő kliensrender és raidchat nem futott.
