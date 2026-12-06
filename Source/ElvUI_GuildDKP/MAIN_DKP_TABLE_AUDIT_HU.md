# GuildDKP 0.6.1-beta1

Foglalás: lootkategória-választó és CATEGORY típus eltávolítva. Konkrét item, GLS-profil és upgrade marad. Primo/blood/token konkrét tárgyként választható. Korábbi kategóriaszabály megmarad, de inaktív és jelzett; nem változik véletlenül minden tárgyra érvényes foglalássá. Típust váltva javítható.

Guild DKP és Saját DKP valódi háromoszlopos sorok: Név / Bruttó / Nettó. A nevek balra, külön numeric FontString cellák jobbra igazítva; közös fix oszlopszélesség a fejléccel. Guildben csak main karakter egy sorban, altnevek nem jelennek meg külön vagy suffixként. Alt szerinti keresés a main sorát találja. Saját nézet egy sor, saját main aktuális egyenlegével. A lootnapló külön marad; ott nincs DKP-fejléc.

GRM335_API meglévő A.Person adaptere csak olvasható kapcsolatforrás. A helyi GetPersonDetails tényleges realm:name mainKey és characters[].record.name alakja alapján oldunk fel. A GRM main kapcsolata megelőzi az alt véletlenül rajta maradt numeric note-ját; kizárólag a main note összege látszik, nincs altok összegzése. GRM nélkül megmarad a note alias. Ciklus/nem olvasható main note nem kap kitalált egyenleget. Nincs GRM-adatírás vagy pénzügyi adatátalakítás.

Regresszió: 21 suite, új táblázatos GUI cella/fejléc és main/alt nézettesztek, realm-key GRM fixture, eltérő numeric alt note, inaktív category migráció. Valódi helyi GRM API-forrás ellenőrizve; élő kliens nem tesztelve. E: kliens és WTF változatlan.
