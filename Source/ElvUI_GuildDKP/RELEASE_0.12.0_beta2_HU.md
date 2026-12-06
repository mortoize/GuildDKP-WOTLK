# GuildDKP 0.12.0-beta2

Eredeti WoW 3.3.5a / 12340, Interface 30300, Lua 5.1, ElvUI 6.09 fork.

## Egyszerűbb konfigurációs menü

A többszörösen egymásba ágyazott fülek helyét a bal oldali natív ElvUI menüfa vette át. Az oldalakon a megszokott ElvUI vezérlők maradnak, a fejléc után egyetlen görgethető tartalommal. A Licitáló korábban elfogadott belső szerkezete változatlan.

```text
GuildDKP
  Licitáló
    [meglévő oldalak]
  Raid Leader (RL)
    Raid sablonok
      Bossjutalmak
      Raid záró DKP
      Kapcsolt sablonok
    Consumable sablonok
      Potion
      Flask / Elixir
    Szerepbónusz
    DKP sablonok
      DKP-licit
      Decay
    Raidindítás
  Loot Manager (LM)
    Loot sablonok
      Lootmód és begyűjtés
      Itemek útvonalai
      Licit és időzítés
      Disenchant
    Foglalások
  Sablonok megosztása
    Export
    Import
    Guild
  Napló és próba
  Súgó és beállítások
```

Az RL és LM főoldal röviden elmagyarázza a hatókört és az összeállítás menetét. Az Export/Import/Guild közös marad mind az öt sablontípushoz. A futó raid, licitvezérlés, kiosztás, jutalmak és kérelmek a külön játékbeli vezérlőpanelen vannak; az EC a tartós működést állítja be.

## Sablonszerkesztés

Minden sablon főoldalán: kiválasztás, Új, Másolás, Törlés, név, vázlatállapot, Mentés, Mentett változat visszatöltése. Minden szerkesztő aloldalon: ugyanaz a sablonválasztó, vázlatállapot és Mentés/Visszatöltés, majd az adott témához tartozó mezők. A lapváltás nem ment és nem dobja el a vázlatot. A Mentés az egész kiválasztott sablont menti, beleértve a másik aloldalon végzett módosítást is. A Visszatöltés ugyanígy az egész vázlatot állítja vissza. Mentetlen sablonváltást a korábbi védelem kezeli.

- **Raid sablonok főoldal:** raid és 10/25 létszám. A bossjutalmak teljes Normal/Heroic táblázata külön oldalon; záró DKP és kapcsolt sablonok szintén külön oldalon.
- **Consumable főoldal:** közös sikerfeltételek és Normal/Heroic jogosultság. A Potion és Flask/Elixir oldal saját itemcheckboxokat és közös lépcsőtáblát tartalmaz.
- **Szerepbónusz:** közvetlen Tank és Healer sorok. Ehhez nem kell további menüszint.
- **DKP főoldal:** nettó plafon és raiden kívüli alapértelmezés. Külön DKP-licit szabályok és decay beállítások. A tényleges decay nem konfigurációs művelet.
- **Raidindítás:** személyes, minden raidre közös felajánlás/automatikus indítás, elkülönítve a megosztható raidprofil hivatkozásaitól.
- **Loot sablonok:** külön lootmód/begyűjtés, itemútvonalak és BoE, licitidőzítés, valamint Disenchant/nyertes nélküli útvonal. A licit minimumát/STEP értékét a kapcsolt DKP-sablon adja; ROLL esetén továbbra nincs DKP-minimum.

A normál és aktív mezőkeretek, natív villogó kurzor, profilfontok, checkboxok, itemtooltippek és sorhatárok megmaradtak. A sablonazonosítók, kapcsolatok, export/import és raidprotokoll változatlan; adatmigráció nem szükséges. A futó raid a saját rögzített pillanatképét használja.

## Ellenőrzés

Az aktuális offline bizonyíték: `Development/Navigation0120Beta2`. Az új teszt az eredeti helyi AceConfigDialog faépítőjét és az eredeti AceConfigRegistry validátorát futtatja. Ellenőrzi a tényleges faútvonalakat, a tartalommal rendelkező főoldalakat, a szerkesztőfejléceket, a lapok közötti közös vázlatot, Mentés/Visszatöltés működését, üres könyvtárat és HU/EN nézetet. A teljes regresszió és a natív sorméretezési/input/fókusztesztek is futnak az aktuális forráson.

Ez offline ellenőrzés: az ElvUI Lua kódja valódi, a kliens C frame/input primitívjei modellezettek. A natív kliensben még ellenőrizendő a fa olvashatósága a saját UI scale/font mellett, az egyetlen görgetőterület, a tényleges kattintás és a kurzor. Ebben a feladatban nincs játékindítás, átvétel, telepítés, valódi guildüzenet vagy WTF-módosítás. A 0.12.0-beta1 ZIP megmarad.
