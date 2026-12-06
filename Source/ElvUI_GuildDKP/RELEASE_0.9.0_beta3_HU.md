# GuildDKP 0.9.0-beta3 — célzott, megfogható licitcsík-mozgató

2026-11-28. A licitcsík pozíciólapjának mozgatógombja eddig minden GuildDKP-mozgatót megnyitott, a rejtett nagy Raid vezérlőét is. A preview és a magasabb frame levelre került vezérlőgombok emellett a saját mozgató fölé kerülhettek.

A Csak a licitcsík mozgatása gomb most külön natív ElvUI kategóriát nyit: GuildDKP · Licitcsík. Csak a csík 28 magas, tényleges szélességű mozgatója jelenik meg. A teljes főcsík, az item- és actionikonok helyén is ez kapja az egérhúzást. A többi GuildDKP-mozgató nem jelenik meg. Az általános GuildDKP ablakmozgató gomb továbbra minden saját ablakhoz használható.

A látható saját mozgató a dialógusok fölé kerül, a hozzá tartozó tartalom átmenetileg alacsonyabb rétegre. Az ElvUI konfigurációs ablaka megőrzi a magasabb prioritását. Lock vagy a mozgató elrejtése visszaállítja a tartalom eredeti rétegét és kattinthatóságát; a preview ismét a konfiguráció felett látható, az éles csík normál rétegen marad. Új teszt vagy szélességváltoztatás sem takarja el a mozgatót. Natív húzás, Sticky, koordinátaablak és ElvUI profilmentés megmarad; a beta2 nudgeFrame-javítása része a kiadásnak.

Új ellenőrzés a megőrzött beta2 ZIP összes TOC-fájljával reprodukálja a két hibát, majd eredeti ElvUI 6.09 Movers.lua/Config.lua mellett vizsgálja a javítást. A réteg-/láthatóság-/téglalap-alapú egérmodell a ténylegesen legfelső keretből indítja a dragot, nem közvetlenül egy takart gomb handlerét hívja. Ez offline geometriai modell, nem a WoW renderer vagy natív egér/taint próba. Friss bizonyíték: Development/Fix090Beta3.

A csomagból az ElvUI_GuildDKP mappát frissítsd, SavedVariables megtartásával, majd /reload. Licitáló / Licitcsík teszt és pozíció / Csak a licitcsík mozgatása, elengedés után ElvUI Lock. Játékot nem indítottunk, telepített addont, ElvUI core-t és WTF-et nem módosítottunk. A raid- és pénzügyi szabályok változatlanok; a teljes 0.9-es útmutató: RELEASE_0.9.0_beta1_HU.md.
