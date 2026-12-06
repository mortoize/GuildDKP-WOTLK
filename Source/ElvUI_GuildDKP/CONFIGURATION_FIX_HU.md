# GuildDKP 0.3.1-beta1 – beállítási felület javítása

A felhasználó 0.3.0-beta1 klienshibája: Bidder.lua:347, nil name konkatenálása. A GearLens Profiles.lua valós profiljai id/class/short/role/source mezőket tartalmaznak, name-et nem. A korábbi integrációs teszt nem nyitotta meg a valós profilokkal a konfigurációs select.values callbackjét. A hibát a kiadott 0.3.0 ZIP-ből betöltött Bidder.lua és a jelenlegi valódi GearLens-profilok együtt reprodukálják. A javítás short → name → id megjelenítési fallbacket használ; hiányzó/félig betöltött GearLens mellett a NONE választék biztonságos.

A hibás callback megszakította a teljes lap építését, ezért a többi beállítás sem jelent meg rendesen. A korábbi popup/wishlist szerkesztő emellett nem biztosított elég közvetlen konfigurációt. Az új, külön Licitáló és RL / Loot Master navigációs panel ezeket a feladatokat szétválasztja.

A Licitáló négy alpanelje: Alapértékek és profil; Raid és upgrade-lista; Itemszabályok; Licit és saját napló. A raidlista natív AceConfig-vezérlőket kapott forráshoz, tierhez, raidhez, nehézséghez és MS/OS nézethez. Az itemválasztó csak kész, jobb, még nem birtokolt GLS eredményt mutat. A háttérmunka befejezésekor félmásodpercre korlátozott ElvUI-regiszterértesítés frissíti a nézetet. A mentett szabályok külön, friss upgrade nélkül is szerkeszthetők. MS/OS min/max/step + auto draftból, explicit Mentésre íródik; törlés csak az adott specet érinti. A kézi item ID nem lazít a licitmotor ellenőrzésein.

Development/test_config.py: 106 ellenőrzés, többek között a régi ZIP hibájának reprodukciója, minden valódi GearLens kaszt/profil, hiányzó provider, panelstruktúra, teljes natív beállítás/mentés/törlés út és háttérfrissítési ismétléskorlát. A kliens tényleges AceConfigRegistry-3.0-ElvUI könyvtára validálja a kész opciófát. Ez több a Lua-szintaxisvizsgálatnál, de még nem élő kliensrender.

A meglévő licitáló, provider-, valós GLS-, kétklienses note/protokoll-regresszió és az ökoszisztéma-audit is újrafuttatandó az új Source-on. Az aktuális eredmény a CONFIG_TEST_RESULTS.json és BIDDER_TEST_RESULTS.json. Nem módosítjuk a játékbeli telepítést vagy a WTF-et, és nem töröljük a korábbi szabályokat.
