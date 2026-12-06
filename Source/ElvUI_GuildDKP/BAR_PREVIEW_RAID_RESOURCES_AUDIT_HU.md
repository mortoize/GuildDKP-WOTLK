# GuildDKP 0.3.9 – licitcsík teszt/pozíció, raidtoken és alapanyag

A teszt a valódi MortoizeGuildDKP_player frame preview ága, ugyanazzal a
328x28-as belső ElvUI LootRoll trackkel, 28px ikonnal és gombgeometriával.
Saját preview flag + idő, nem A.sim/legacy/session/round beillesztés. Gombok
Disable mellett a handlerekben is preview guard. Futó mintatimer 25s loop,
normál Refresh sem indítja újra. Preview a config fölötti TOOLTIP rétegen,
valódi kör DIALOG rétegre áll vissza és átveszi a frame-et. Hide test valódi
kört nem rejt el; aktív körre Show test tiltott. Teszt nem küld chatet,
rollt, commot, officer note-ot; a pozíció mentése külön felhasználói művelet.

Húzás menti a meglévő karakteres positions.player formátumot. Lock a drag
kezdését tiltja; horgony/relatív horgony és véges +/-10000 X/Y ellenőrzött.
Reset csak player-t érinti. Meglévő pozíció megmarad, nem kell reset/migráció.
Konfigurációs gombok + /mgdkp test, /mgdkp hidetest.

A provider teljes raidloottáblája már tartalmazta a token/mat/vér ID-ket;
a kizárólag GLS-upgrade megjelenítés/participáció rejtette el őket. Új
Loot típusa nézet felszerelés/egyéb bontással. Az egyéb raidloot a tierrel
engedélyezett providereredet + ismert GetItemInfo nem-equip slot alapján
engedélyezett, nincs GLS-kitalálás, és meglévő mennyiség nem gear-OWNED veto.
Ismeretlen nyers adat itemquery-t kér, nem non-gear feltételezés.

BidParticipation az Arm/Tick/Submit és az automatikus HUD-reveal közös
kapuja: gearnél az eredeti GLS/BidUpgrade/ownership; non-gearnél valódi
raidloot, azonos explicit rule/Start, MS/OS és nettó hard cap. A non-gear
modell nincs score-cache-be/InspectData-ba publikálva. MAX kézi; nincs
stat%-ból kitalált alapanyagár. Másolt mennyiség újra is licitálható.
Other nézet nem végez háttér-GLS-t; váltáskor kész gear-cache megmarad.

41 célzott preview/timer/strata/guard/drag/lock/anchor/reset/slash/live takeover
és resource/blood/token/config/Arm/natív SubmitPlayer nettó-limit próba.
Tényleges Merfin ItemDB/Token/Wrath/335: 49908, 50226, 50231 és 52025–52030
benne vannak az 563-ID ICC unióban. Régi bidder/protokoll/GLS/UI/provider és
ökoszisztéma-regressziók is szükségesek. Offline bizonyíték; élő render nem futott.
