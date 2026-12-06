# GuildDKP 0.3.6 – konfiguráció, itemválasztó

Külön bidder/watches lap a mentett MS/OS szabályoknak. A raidpanel csak
szűrés/upgrade-választás és az aktuális szabály szerkesztése. Watch Szerkesztés
natív ElvUI útvonallal a raidpanelre lép. A láthatósági kapcsoló a watchlapon.

Az előző custom dropdown az eredetileg kattintás nélküli frame/dropdown
szülőkön is EnableMouse(true)-t hívott. Az ElvUI skin a nyilat és szöveget
backdrop alá szülőzi; ilyen felső egérfogó keret megakadályozhatja a gombok
elérését. A kiegészítés most csak a natív button/button_cover OnEnter/Leave
hookjait használja. Eredeti OnClick/OnAcquire/OnRelease megmarad.

Nyitott lista közben NotifyChange késleltetve, dirty flag és lease megőrizve;
bezárás után egyesített frissítés. Háttér-GLS nem zárhatja be a listát.
Native OnValueChanged után is bezáródik a lista a szokásos módon.
Kiválasztott szöveg balra igazított. MIN/MAX/STEP külön teljes szélességű
inline sor; javaslat és Alkalmaz saját csoportban; Mentés/Törlés külön sorban.
A kész progress látható, nem üres 26 pixeles hely marad.

Cache-szemantikai verzió független az addon UI-verziójától: a 0.3.5 inputkulcs
megőrzött. Producer-/valódi inputváltozás továbbra is új számítást igényel.

Regresszió: a 0.3.5 kód elbukik a nem kattintható szülőre engedett mouse
ellenőrzésen; az új build átmegy. Tényleges natív AceGUI Dropdown/Pullout:
nyílklikk → megnyitás → másik item klikk → OnValueChanged → bezárás;
button_cover klikk és újrakattintás; tooltip és pool lifecycle. Tényleges
AceConfigRegistry: külön lap/sorcsoportok, nyitott listán nincs NotifyChange,
bezárás után frissítés. Mentett összegek és autolicit-adatok megőrzöttek.
UI-verzióváltási cache-hit is tesztelt. Élő kliensrender nem történt.
