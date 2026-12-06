# GuildDKP 0.11.0-beta3

A bossjutalom mátrix fejléce és minden bosssora külön, teljes szélességű natív AceGUI SimpleGroup keretbe kerül. A Flow elrendezés így nem teheti a következő boss nevét vagy mezőjét az előző sor végére. A Normal/Heroic kapcsolók és az alapjutalmak szintén külön sorok, olvasható címkékkel. Az ElvUI natív skin és a korábbi saját native-input wrapper megmarad.

A beírt bossösszeg továbbra is teljes felülírás. Üres mező az alapjutalmat örökli; 0 kifejezetten nulla. Mentésig vázlatot szerkesztesz. A záró DKP és annak kapui külön lapon maradnak. DKP/sablon/raidnapló séma és hálózati protokoll nem változott.

Az élő beta2 vizsgálatban a sablonnév, az alap bossjutalom és az üres bossmező is fogadott gépelést, fizikai számgombbal és numerikus billentyűzetről is. A felhasználó tiszta UI-újratöltés után megerősítette, hogy mindkét megkérdezett mező szerkeszthető. A korábbi teljes beviteli tiltás okát nem sikerült bizonyítani; ez a kiadás a biztosan reprodukált elrendezési hibát javítja. A korábbi beviteli/rétegkezelés leírása a beta2 dokumentumban marad.

A beta3 javított mátrixát a futó kliensben is ellenőriztük: rendezett fejléc és bosssorok, The Lich Kingig görgetés, Normal cella fizikai számgombbal és Heroic cella numerikus billentyűzetről. A próbákat visszatöröltük, mentést/DKP-könyvelést nem végeztünk; meglévő felhasználói vázlat megmaradt.
