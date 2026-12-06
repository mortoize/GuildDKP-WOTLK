# GuildDKP 0.3.7 – egy sor/item, upgrade-sorrend, nettó MAX

Egyetlen natív custom AceGUI Label-alapú, 30px magas sor tartozik minden
mentett item ID-hoz. Nincs MS/OS duplikált itemcím: két specoszlopban
MIN/MAX/STEP, checkbox, szerkesztés. Név egyszer, tooltip egyszer.
Pooled widget mindig aktuális ID-ról olvas; hiányzó spec checkboxa tiltott,
szerkesztője a spec új szabályának felvételére használható. Frame-ek és
fontok egy soron maradnak, nem a flow layout csomagolja külön sorokba.

Explicit AceConfig sorting tömb készül a számított pct csökkenő rendjében;
azonos pct esetén delta, név, ID a stabil döntetlen. Kész tartós cache-ből
származó eredmény ugyanebbe a sorrendbe kerül, nem forrás/ABC-sorrendbe.

MAX: a default MAX nem vesz részt a képletben. A tényleges saját nettó
egyenlegből számolunk; hiányzónál nincs 100 DKP-s feltételezés. Nem BiS:
fraction = 0.8 * min(upgradePct / küszöb, 1), küszöb alapból 20.
Amount = max(MIN, floor(net*fraction / STEP)*STEP), legfeljebb a nettó
80%-a. Ha MIN több a nettónál/keretnél, nincs ajánlás. A draft MIN/STEP is
számít, így az Alkalmaz gomb nem tud ajánlás címén nettó fölé emelni.

GearLens Claim({id}, profile) rank=1 BiS-nél a teljes nettó, nem STEP-re
levágott összeg az ajánlott MAX. Más spec vagy rank=2 alternatív BiS nem
all-in. A hivatkozás GearLens meglévő BiS-referenciája; nincs külön
felszerelés-lista, árlista vagy scoreképlet, és itemlekérés sem kell hozzá.
A nettó 1000 DKP példában BiS MAX=1000 akkor is, ha default MAX=100.
Ez csak ajánlott plafon, a minimumról lépkedő motor és nettó hard cap nem
változik. Meglévő szabályokat sem migráció, sem ajánlás nem ír át némán.
GLS cache-szemantika változatlan: UI/ajánlási kiadás nem üríti a cache-t.

Teszt: Lua 5.1 regresszió, 600+ cache, ismeretlen/kis/nagy nettó, BiS és
alternatív BiS, draft minimum, default MAX függetlenség, explicit csökkenő
sorrend, egy row/item, tényleges AceGUI 400/700/1100px geometry és pool,
MS/OS külön checkbox és edit, actual GearLens BTANK Claim rank=1/2 query
nélkül, tényleges provider/GLS/protokoll és ökoszisztéma. Élő render nem futott.
