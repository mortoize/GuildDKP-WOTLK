# GuildDKP 0.9.0-beta2 — első húzás ElvUI mover-hibájának javítása

2026-11-28. A felhasználó által jelentett `ElvUI/Core/Movers.lua:49: attempt to index local nudgeFrame (a nil value)` a kiadott beta1 GuildDKP-kóddal és az eredeti helyi ElvUI 6.09 Movers.lua/Config.lua fájlokkal offline reprodukálva.

A közvetlen ablak-/licitcsík-/ikonhúzás a natív ElvUI OnDragStart kezelőt indította, mielőtt az ElvUI első mozgatási módja létrehozta volna a koordinátaablakát. A GuildDKP most a natív CreateMoverPopup függvénnyel szükség esetén előkészíti ezt az ablakot, hozzárendeli az aktuális mozgatót, és csak utána indítja a natív húzást. Ez nem nyitja meg a globális mozgatási módot, és nem mutatja fel a konfigurációs ablakot. A popup egyszer készül el; a mozgatás, Sticky és profilmentés továbbra ElvUI-feladat. Az ElvUI fájljait nem módosítja.

Csak valóban megkezdett közvetlen húzás kap páros leállítást. Harcban az indítás tiltott; közben kezdődő harcnál a leállítás/mentés harc végéig halasztott. Carbonite által begyűjtött launcher nem indít saját mozgatást. Ha a szükséges natív popup API nem érhető el, a veszélyes proxy nem indul el.

Új regresszió: az eredeti ElvUI Movers.lua és Config.lua teljes törzse fut változatlanul; a fixture csak WoW keretprimitíveket, skinfelületet és vizuális gridet helyettesít. A beta1 hiba külön riportban megmarad, majd 16 célzott ellenőrzés vizsgálja a javított hideg/meleg húzást, fejlécet, launchert, Sticky-t, rendes ElvUI-mozgatókat, combatot és dockot. Bizonyíték: Development/Fix090Beta2. Az offline próba nem natív WoW-render/egér/taint ellenőrzés.

A meglévő ElvUI_GuildDKP mappát a beta2 csomagból frissítsd, a SavedVariables megtartásával, majd /reload. A 0.9-es felületi és raidfunkciók változatlanok; útmutató: RELEASE_0.9.0_beta1_HU.md. A fejlesztés során játékot nem indítottunk, telepített addont, ElvUI core-t és WTF-et nem módosítottunk.
