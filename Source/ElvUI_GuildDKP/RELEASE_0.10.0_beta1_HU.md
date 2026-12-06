# GuildDKP 0.10.0-beta1 — szerkeszthető mezők és checkboxos consumable-szabályok

2026-11-28. WotLK 3.3.5a / ElvUI 6.09. A korábbi raid/pénzügy/loot adatok és a 0.9-es mozgatójavítások megmaradnak.

## Inputmezők

A saját nyers EditBoxok ElvUI háttere a szöveggel azonos frame levelre került. Most a natív skin használata után a háttér az EditBox alá kerül és nem fogad egeret. A mező profilfontot, explicit egér-/billentyűkezelést és kattintási fókuszt kap; frame-level váltáskor és megjelenéskor a háttérpozíció helyreáll. A saját AceGUI jutalom- és consumable-gridek a befogadó konfigurációs keret szintjét követik. A közös javítás a mátrixra, külön runtime mezőkre, licitcsík-limitmezőkre és multiline mentés/importra is érvényes. A natív AceGUI szerkesztők saját skinjét nem írjuk át globálisan.

A mentés az aktív mező értékét Enter nélkül is átveszi. Hibás szám, dupla küszöb vagy másik sablonból maradt szerkesztő nem írhat felül mentett szabályt.

## Consumable és szerepbónusz

Egy közös oldalon 25 raidcélú consumable jelenik meg: 6 potion, 4 flask, 15 elixir. Potion of Speed, Potion of Wild Magic, Indestructible Potion, Runic Mana Potion, Runic Healing Potion, Potion of Nightmares; a négy 75-ös flask; a WotLK raid elixirek. Ez egy konfigurációs shortlist, nem automatikus jutalmazás vagy BiS-ajánlás. A teljes korábbi katalógus a mentések és az itemazonosítás miatt megmarad. Korábban konfigurált más item külön Korábbi egyedi szabályok részben tovább szerkeszthető.

Minden item mellett Normal és Heroic checkbox van, mindkettő kiválasztható. Nincs item- vagy módlenyíló. Csak a bejelölt item/mód aktív. A kiválasztott párok saját Minimum / származtatott Maximum / DKP táblát kapnak. A második mód első kijelölése átveszi a már meglévő mód lépcsőit, utána mindkettő önállóan szerkeszthető. Meglévő eltérő Normal/Heroic lépcsőket nem egyesítünk és nem írunk felül. Egy checkbox kikapcsolása a másik módot nem módosítja, a lépcsőket megőrzi.

```
Potion of Speed
[x] Normal          [x] Heroic
Minimum  Maximum    DKP · Normal
[0]      10         [0]
[11]     20         [10]
[21]     korlátlan  [20]
... külön Heroic tábla, ha kijelölt

Flask of the Frost Wyrm
[x] Normal          [ ] Heroic
... saját lépcsők
```

Az Összes módosítás és sablon mentése minden látható item/mód mezőjét menti, nem csak a legutóbb szerkesztettet. A raidmátrix megfelelő módjának jutalmazását külön engedélyezni kell. A kezdő sablonok továbbra nulla DKP/kikapcsolt állapotúak; kijelölés nélkül nincs consumable-jutalom. Tank/healer összegek külön Normal/Heroic mezők, módlenyíló nélkül. A korábban elfogadott bankonkénti magasabb szerepbónusz és itemenként összeadódó jutalom változatlan, csak sikeres raidre jár.

## ROLL / DKP / MIXED

ROLL-ban nincsenek DKP-minimum, emelés és plafon mezők. A tényleges körben ezek 0-k, a hibás vagy régi pénzértékek nem korlátozhatják a rollt. Karakterenként szakaszonként egy 1–100, holtversenyben csak a legmagasabb döntősök ismételhetnek. A DKP-mód megtartja a fizetős mezőket. MIXED-ben Normal loot ROLL, Heroic loot DKP; a pénzmezők kifejezetten Heroic DKP címkét kapnak. Időtartam, előkészítés és no-winner kezelés közös marad. A már elmentett DKP-beállításokat puszta módváltás nem törli.

## Minimap bal kattintás

Megnyitás/elrejtés kapcsoló: a második bal kattintás az üres Nincs megjeleníthető licit panelt és a nyitott licitcsíkot is elrejti. A háttérfrissítés ugyanarra a körre nem nyitja vissza. Új releváns kör a korábbi szabály szerint feljöhet. A jobb és módosítógombos kattintások változatlanok; az elrejtés nem küld Pass-t, és nem módosít pénzügyet.

## Ellenőrzés és frissítés

Friss offline bizonyíték: Development/UI0100. Eredeti ElvUI FontTemplate/CreateBackdrop/HandleEditBox törzs, valódi AceGUI és több egyidejű consumable-grid, korábbi skinhiba reprodukciója, ROLL pénzmentesség és minimap üres/élő toggle. A frame/input modell nem natív WoW-render vagy hardware-egér/taint próba. Játékot nem indítottunk, telepített addont, ElvUI core-t és WTF-et nem módosítottunk.

A csomag ElvUI_GuildDKP mappájával frissíts, SavedVariables megtartásával, majd /reload. Korábbi aktív raid a befagyasztott policyját tartja; új szerkesztés a következő indítást érinti. Mappanév, SavedVariables és prefix megmarad.
