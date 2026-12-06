# GuildDKP 0.5.0 – konfiguráció, reserve és raidbónusz

## Feladatok lefedése

| Jelzett probléma / kérés | Eredmény |
|---|---|
| Raidindítás: csúszó karakterek | Minden vezérlő teljes sort kap; nincs nested inline oszlop. Natív InlineGroup arany kerettel, pooled border visszaállítással. Élő render továbbra is külön próba. |
| Bejelentés RW/G/RA ÉS | Három független jelölő; minden kijelölt csatornára küld. RW-jog hiányában deduplikált RA-fallback. Whisper válasz változatlan. |
| Minimum 10 | Fix, nem szerkeszthető LM érték; indítási override, régi tételes szabály vagy szimuláció sem emeli át a minimumot. A tényleges saját ajánlat természetesen lehet magasabb. |
| Tárgyminőségek | Pontos kategóriahalmaz (zöld/kék/lila/narancs), külön kapcsolókkal. Például kék+narancs engedhető lila nélkül. |
| Keretek | Az összes LM oldalszekció natív arany InlineGroup; cím és vezérlők nem zsugorodnak egymásba. |
| Duplikált könyvelési mező | Közös timing mező nincs; Normal/Heroic bossoknál saját könyvelési ütem, ugyanazon raidoldalon. |
| Potion fokozat/darabszám lépcsők | PRE vagy ALL számláló, három szintcsoport, szabad count/DKP sorok. Egy bank legmagasabb elért pozitív jutalma; nem kumulált fokozatok/lépcsők. |
| Tank/heal +DKP | Raid/létszám saját két összeg, raid végén egyszer. Skada szerep + kézi javítás, online raidmegfigyelés. Többszerep esetén magasabb összeg, közös bank egyszer. |
| Reserved felszerelés kiválasztása | Konkrét item: teljes, nem upgrade-szűrt raidlootválasztó tooltip-pel, ID/link alternatívával. CATEGORY/PROFILE/UPGRADE külön típus, feltételes mezőkkel. |
| Duplikált panelek | Loot alapbeállítások lap helyett az indítási form külön Save defaults/Reload akciója; indításkor a DKP-adatok csak áttekintés. Tételes licitárak lap nincs. |
| HC/Normal rendezés | Nincs módválasztó sem a DKP-sablonon, sem indításnál. Mindkét bossmód összeg/üteme egy oldalon, közös bosskivétel-választással. |
| Tételes licitárak szerepe | Korábbi per-item host árak történeti adatként megmaradnak, új körre inaktívak. A reserve fix ára külön, továbbra is aktív foglalási funkció. |

## Skada adatút és pénzügyi kapuk

A tényleges telepített Skada Modules/Potions.lua és Core/Functions.lua/Core.lua vizsgálata alapján az adapter a Skada_UnitBuffs pullscan (owner nélküli aurák), RegisterForCL SPELL_CAST_SUCCESS és COMBAT_PLAYER_ENTER felületét fogyasztja. A 101 spell/item azonosító a helyi Skada számlálójának numeric mappingje; nincs felszereléspont-tábla vagy új GS/GLS producer. Besorolás: GetItemInfo required-level, hiánynál a Skada csoportjának alsó szintje. A Skada által használt item/spell családokkal dolgozunk, nem tooltip-szöveg vagy játékos-összpont alapján. A callback regisztráció egyszeri, nem írja át a Skada profile.prepotion értékét.

A teljes potionfogyasztáshoz az eredeti 3.3.5 combat-log cast esemény is megfigyelhető. A pull előtti cast + pullbuff, valamint a Skada/CL ismétlés karakter/spell/idő/buffablak alapján egy használat. Több karakter közös bankjánál a valós használatok összeadódnak, de a végső bankkifizetés egyszeri. A PRE arány nem következtetés a teljes countból: tényleges pull-buff kell. Régi Skada total nem kerül visszamenőleg raidkifizetésbe. Távoli, nem látott eseményt nem találunk ki; nincs bónusz a hiányzó megfigyelésből.

A bónuszok a startolt raid policy snapshotját követik; kézi név szerinti szerepjavítás explicit alkalmazható az aktív raidre. A szerepbónuszhoz megfigyelt online részvétel kell, nem kasztból találgatunk. Az ismeretlen szerep önmagában nem fizet. A bónusz queue ugyanazt az OfficerCredit → tényleges note-ack → Adjust journal utat használja, mint a bossjutalom. Nettó és bruttó nő. Egy bank szerepbónusza és potionbónusza egymástól külön hozzáadható; egy kategórián belül nincs duplikáció. Raidfinalize csak egyszer zárja le a bónuszadatot; az utolsó 20 összesítő tartós, korlátos.

## Ellenőrzés és határok

Actual AceGUI Label/InlineGroup widget és pool bizonyítja a látható keretet és visszaállítását. A konfigurációs próba minden interaktív mező full-width invariánsát, a nested inline csoportok hiányát, a reserve típusok szerkesztését, itemlistát, note/cost/migrációt és a hét HU/EN fejezetet ellenőrzi. A valódi ElvUI AceConfigRegistry schema is lefutott. Skada adapter: valódi CallbackHandler + a telepített addon szerződésével azonos message/CL dispatch. Külön funkcionális próbák: RW/G/RA együtt, dedup fallback, kék/legendás lila nélkül, fix minimum override ellen, threshold/grade/shared-bank/role/cast-aura dedup, note-ack kifizetés és ismételt finalize tiltása.

Az összes 20 suite újrafutott, a report a tényleges Lua-hasheket tartalmazza. Élő render és éles raid, trade vagy officer-note írás nem történt; a fejlesztési gyűjtemény és új ZIP változott, nem az élő kliens/WTF. GLS cache szemantika változatlan. Korábbi csomagok és történeti szabályadatok megmaradtak.
