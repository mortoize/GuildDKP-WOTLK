# GuildDKP 0.8.0-beta2 — a két jelentett UI-hiba javítása

2026-11-28. A beta1 két hibája az eredeti forrással külön-külön reprodukálva:

- CommandCenter.lua:253, SetText(): Font not set. A minimap FontStringje örökölt font nélkül kapott szöveget, még az ElvUI FontTemplate előtt. Most GameFontNormalSmall örökléssel indul, majd a profil FontTemplate és a szín beállítása után kapja a DKP feliratot.
- UI.lua:1124, heading table összefűzés. Az új vezérlőablak listafejléce felülírta a közös ablak heading szövegét. A listafejléc külön listHeading mezőbe került; a közös ablakcím szöveg marad, így a normál és szimulációs frissítés is működik.

A hasonló runtime CreateFontString és heading használatok átnézve; másik öröklés nélküli FontString vagy ilyen mezőütközés nem volt. A közös mock most elutasítja a font nélküli SetText-et, és a geterrorhandler által kapott UI-hiba megbuktatja a próbát. A célzott suite az eredeti ElvUI 6.09 Toolkit FontTemplate törzsét futtatja a helyi kliensfájlból, offline.

13 célzott ellenőrzés: minimap cold start, profilfont/szín előkészítés, ismételt inicializálás, RL/LM/Raidloot/DKP lapok HU és EN nyelven a közös frissítővel, szimuláció indítás/leállítás, valamint a tényleges OnUpdate-indítási út. Teljes regresszió és csomagellenőrzés: Development/Fix080Beta2. Az eredeti beta1 reprodukciója: REPRODUCTION.json. Ez nem natív WoW-renderpróba.

A meglévő ElvUI_GuildDKP mappát frissítsd a beta2 csomagból, majd /reload. A SavedVariables megtartandó. A fejlesztés nem indított játékot és nem módosította a telepített addont vagy WTF-et. A háromszerepes működés és migráció útmutatója: [0.8-as használat](RELEASE_0.8.0_HU.md).
