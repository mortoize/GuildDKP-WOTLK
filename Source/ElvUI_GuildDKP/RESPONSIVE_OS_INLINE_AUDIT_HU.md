# GuildDKP 0.3.8 – OS, interakció és helyben szerkesztés

## Okok és javítás

Az OS kód jelöltenként végigolvasta/dekódolta a teljes táskát, és minden
alternatív baseline-ra új ReadGearContext-et végzett. Most kontextus/profil
szerinti közös, kooperatívan épülő slotindexet használ, megőrzi a fizikai
páros slot példányszámot és unique szabályt. A linkhez tartozó Item objektum
és baseline kontextus újrahasznosított; utóbbi kontextusref+revision alapján.
Hiányzó bagadat továbbra sem kitalált nulla; itemadat-érkezés javíthatja az indexet.
Az MH+OH párok és a gyűrű/trinket alternatívák számítása nem változik.

Körforgó coroutine sor, legfeljebb 200 resume, natív profilerrel kb. 2ms
célkeret; egy atomic GLS/API-hívás nem preemptálható, ezért ez nem merev
élő frametime-garancia. Scopemódosításkor csak CATALOG tulajdonú munkát
törlünk, BID/aktuális licit megmarad. Kész cache nem ürül. Futó PENDING
számítás 30s miatt nem minősül hiányzó adatnak; DATA kérés korlátos marad.
Nyitott bármely natív lenyíló (FocusedWidget), fókuszált input és aktív
in-place szerkesztő mellett háttér-NotifyChange nem épít új felületet.
Progress közvetlenül frissül, teljes config redraw ritkábban (1.5s cél).

A korábbi Notify csak dirty flaget állított, a poll pedig a raidpanel 30s
lease-éhez kötötte a frissítést. Mentett watch önálló lapján ez lejárhatott:
egy törölt sor látszólag bent maradt. Explicit mutáció most azonnal frissít.
Save/Delete stabil id/spec argumentummal, központi model API-n működik.
Numerikus/string/link aliasokat canonical numeric ID-vá egyesítünk, eltérő
spec megmarad. Ütköző régi szabály watchKeyConflicts recovery historyba kerül.
A jelenleg olvasható kliensmentés négy különböző numerikus itemet tartalmazott;
nem módosítottunk WTF fájlt, és az élő render állapotát nem tekintjük teszteltnek.

## UI

Egyetlen compact fejlécsor minden itemhez. Szerk. helyben 134px-re nyitja
a sort: aranykeretes MS/OS MIN/MAX/STEP + Mentés/Mégse/Spec törlése.
× az összes item-spec szabályt törli. Spec törlése a másikat megőrzi.
Vázlat megmarad szükséges redraw esetén; Mégse semmit nem ír felül.
Pool reuse és két egyszerre élő widget külön ID-ja tesztelt.
A fő raidpanel watchszekciója valódi natív InlineGroup, látható arany borderrel.

## Ellenőrzés

22 célzott scheduler/switch/cancel/normalizálás/törlés próba. Szintetikus
120 bag × 30 raidjelölt esetén 120 bagdekódolás és slotbesorolás, legfeljebb
120 alternate gearcontext olvasás a korábbi 3600 helyett. Ez műveletszám,
nem élő WoW teljesítménymérés. Natív GearLens esetén egy második jelölt
újrafelhasznált baseline-ja friss Compare eredménnyel azonos deltát ad.
Actual AceGUI inplace műveletek, vázlat, dual-widget/pool, InlineGroup border;
actual ElvUI registry általános dropdown-védelem és lease utáni törlés;
korábbi licit/cache/providerek/GLS/ökoszisztéma regressziók. Élő klienspróba nincs.
