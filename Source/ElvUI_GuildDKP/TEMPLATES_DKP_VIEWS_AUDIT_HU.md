# GuildDKP 0.6.0-beta1 – sablonok, reserve és DKP-nézetek

A névtelen raid/létszám-stratégia és a külön loot-vázlat helyett stabil azonosítós namedRaidTemplates lista: Új/Másolás/Átnevezés/Törlés, tartós kiválasztás. A régebbi konfigurált stratégiák egyszer migrálódnak. A sablon raid/létszámot, lootfolyamatot és jutalmazást tartalmaz; csatorna és quality közös raidbeállítás. Start külön snapshotot készít. Aktív raid nem módosul sablonszerkesztés/törlés után. Üres listával nincs indítás.

Reserve: a hiba rossz A.RaidCatalog paramétersorrend volt. Új ReserveLootRows helper provider/raid/diff sorrenddel; Merfin/Atlas, 10/25 NM/HC vagy ALL. A mód a reserve érvényességét is szűri, változtatás újraválasztást/aktiválást igényel. Valódi telepített adatbázison tíz provider/mód összevetés, ICC union 563 egyedi loot ID. Itemlista nem függ saját GLS-upgrade szűréstől.

Tank/heal: automatikus assigned kliensszerep, meglévő GLS-környezet vagy Skada. A tényleges Skada.GetUnitRole hívható tábla; a korábbi function-only kapu hibás volt. Védett hívás mindkét alakot kezeli, új inspect nélkül. Online részvétel, bankdedup, magasabb egyszeri szerepjuttatás marad; régi kézi assignment nem rejtett override.

Potion: csak kijelölhető WotLK típusok, PRE/ALL és közös darabszám/DKP lépcsők. Kiválasztás snapshot, típusonként mért használat; cast/buff és Skada/CL dedup. Classic/TBC, közös spellből nem elkülöníthető típus vagy típus nélküli régi aggregate nem fizet. Egy legnagyobb pozitív lépcső bankonként, role külön. Nem-potion hot path a session/roster előtt elutasít.

Napló: saját nettó/bruttó első sor esemény nélkül is; Guild DKP lap az olvasható officer-note adatokból. Egy rosterbejárás, memóriabeli aliasfeloldás és bankdedup, kétszekundumos cache/rosteresemény invalidálás. Ténylegesen visszaadott note olvasható akkor is, ha a permission flag hiányos; írásjog nem bővül. Üres/érvénytelen note nem nulla, jelenlegi összegből nincs fabrikált lootelőzmény. Frissítés guild- és naplószinkronra, /mgdkp guild. UI renderzár hiba esetén is oldódik; azonos hiba nem áraszt újra.

Kijelölt DKP-könyvelő: egyértelmű írási felelősség és magyarázat, olvasáshoz nem kell. Licitáló és LM külön HU/EN súgó hét rendezett fejezettel. Duplikált kézi role és névtelen startűrlap eltávolítva.

21 offline suite sikeres: 26 template/view/role/recovery, 217 LM schema/layout/config és 28 valódi CallbackHandler potion/role/ack próba. Korábbi 24 mixed-mode raidstart, 33 reward, 51 LM lifecycle és bidder/cache/native-GUI/GLS/provider/protokoll/ecosystem regressziók sikeresek. A jelentés aktuális Lua SHA-256 lenyomatokat tartalmaz; a kiadási script a ZIP minden Source fájlját bájtra összeveti.

Élő render/raid/loot/trade és éles officer-note írás nincs tesztelve. E: kliens és WTF nem módosult.
