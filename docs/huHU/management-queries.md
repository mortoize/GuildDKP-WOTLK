# Whisper és bankkötés

?dkp és ?dkp Név privát egyenlegválaszt ad. ?dkp a bankkötést is mutatja; ?dkp link MainName jóváhagyandó DKP-bankkérelmet küld. ?main csak pontosít. Súgó: ?help dkp. Guild chatben a kijelölt egyetlen író válaszol, privátban. A negatív nettó tartozás, elkölthető kerete 0. Külsős karakter csak RL által jóváhagyott guildbankhoz köthető. GRM a személyadat gazdája marad; nincs automatikus személyösszevonás. Két numerikus DKP-bank összevonása külön előnézet, nem régi alt-note automatikus hozzáadása. G bankjelölő különbözik az itemek guild bank céljától.

# DKP, meghívások, DBM és Cell

A `?help dkp` a nettó/bruttó egyenleget és a DKP-bankot magyarázza. A `?dkp` a saját, a `?dkp Karakternév` másik karakter egyenlegét olvassa. A gépileg olvasott egyenlegválasz megmarad. A `?help dkp link` és `?help dkp requests` a `?dkp link Mainnév` bankkapcsolási kérelmet írja le; ez különbözik a GRM main/alt kapcsolattól. Nem von össze egyenlegeket és nem hagyja jóvá magát. A pending jóváhagyásra, a writing natív Officer Note-visszaigazolásra vár. A jog, identitás és folyamatban lévő pénzügy újraellenőrzött. DKP-kérések között várj öt másodpercet.

A `?help invite`, `?help invite conditions` és `?help invite states` az MRC AutoInvite működését magyarázza. A szervező kifejezetten indítja. A pontos szót küldd; az alapérték `+`. Egyedi szó csak kifejezett megosztással látható az engedett kérdezőknek. A csatorna, guildrang/barátok/kérdezők, szint, kiválasztott Premade-karakter, natív meghívási jog, combat, meglévő csoporttagság és szabad raidhely feltételei megmaradnak. A help semmit nem indít. Az elküldött meghívás nem csatlakozás. A leállítás megszünteti az el nem küldött munkát, és nem ismétli meg később.

A `?help dbm` az aktív bossfight alatti natív `status` whispert írja le. Az AutoRespond, a küldő ellenőrzése és az RL statuswhisper-tiltása a DBM feladata. A Helper nem hívja és nem helyettesíti a DBM válaszolóját.

A `?help cell` a fogadó aktuális Spell Request kulcsszómintáit sorolja, a `?help cell conditions` a feltételeket magyarázza. A kulcsszavak kis- és nagybetűtől független Lua-minták. A Cell előírhat ismert Spellt, szabad Cooldownt, hiányzó Buffot és látható csoporttagot. A kérésjelzés vagy Cooldown-válasz nem cast-visszaigazolás; nincs automatikus cast. Kulcsszó vagy érintett beállítás változásakor a várakozó súgó érvénytelenedik.
