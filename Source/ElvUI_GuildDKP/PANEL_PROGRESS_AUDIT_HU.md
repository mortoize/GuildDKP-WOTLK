# GuildDKP 0.3.4-beta1 – induló és panelbe ágyazott progress

Felhasználói hiba: 0.3.3 alatt ismét üres választó, látható töltés nélkül. Az offline sorbeolvasás/values-callback tesztje nem ellenőrizte a tényleges panelnyitási életciklust és rétegzést.

A telepített ElvUI_OptionsUI/Core.lua a konfigurációt FULLSCREEN_DIALOG rétegre emeli. A korábbi, UIParent alatt létrehozott progress ennek takarásába kerülhetett. A scan továbbá megszűnt kontextuskulcs-váltáskor, illetve invalidáláskor, de nem indult feltétlenül újra: csak az itemválasztó values callbackje tudta létrehozni. A régi, már nem az aktuális raidhez tartozó kijelölés üres választófeliratot is eredményezhetett.

A felhasználó pontosítása szerint a progress ne legyen külön ablak. Új MortoizeGuildDKPProgress AceGUI-vezérlő került közvetlenül a raidpanelbe, az itemválasztó fölé. A bar a kontroll frame-jének gyereke, annak méretét és rétegét követi; kontrollrelease elrejti, háttérmunka nem nyithatja meg lebegőként. A natív AceConfigDialog description/control útvonalát használja, a tényleges AceGUI Label életciklusára épülő, poolozható kontrollként. A szöveg saját valódi StatusBaron van, színes kitöltéssel és százalékkal.

A raidválasztó get callbackje és a /mgdkp catalog út is elindítja a betöltési szándékot. Nem kell előbb az itemválasztó belsejét lekérdezni. Adat-/profilkontextus-váltás vagy invalidálás után az aktívan kért scan újraépül. Az elérhető első tárgyat automatikusan kijelöli, ha nincs érvényes kijelölés. Providerkivétel nem veszhet el az AceConfig callbackkezelőjében: a progressállapot és a panel külön hibaleírást ad, a forrás visszatérésekor újrapróbálással.

test_pipeline.py: 28 ellenőrzés; 40 uncached item; kizárólag raid.get-ből indulás; kontextusváltás és invalidálás utáni újraindulás; providerhiba és helyreállás; beágyazott szülő és release utáni elrejtés; háttérből nem lebegő újranyitás. test_inline_gui.py: a tényleges telepített AceGUI-3.0 és Label kódjával a custom widget létrehozása, 26px magassága, beágyazása, elengedése és ugyanazon widget poolból újrafelhasználása. Ez a korábbi mock-sémaellenőrzést kibővíti, de továbbra sem élő képernyőrender.

A lootcache, 563-as ICC-unió, GLS numeric delta, alap 10/100/10 és licitprotokoll megmarad. A kiadás regressziói az aktuális BIDDER_TEST_RESULTS.json-ban vannak. Játéktelepítés/WTF nem módosul automatikusan.
