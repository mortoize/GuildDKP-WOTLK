GuildDKP 0.3.11-beta1

ElvUI LootRoll szerinti 24x24 ikonok a 328x28 sávon BELÜL, szöveges gombok helyett.
Auto (DE ikon, világító keret=BE), érme (+STEP), kocka (roll), passz, beállítások.
Rollnál egyszeri /roll 1-100: nincs licitemelés vagy DKP-egyenleg lekérés.
Mentett MS/OS autoengedély automatikus egyszeri rollra is érvényes.
Szabály nélkül kézi kocka vagy a kör autoikonja; nem dob magától.
Dupla kattintás, STATE-frissítés, mások eredménye nem enged új dobást.
Saját kézi /roll rendszerüzenetét is figyeli; külön LM-döntőben a döntős újra dobhat egyszer.
Tesztcsíkon DKP / Roll váltó, helyi mintadobás valódi /roll nélkül.
Magyar/angol súgó frissítve. Élő render külön ellenőrzendő.

Referencia: a telepített ElvUI Modules/Misc/LootRoll.lua CreateRollButton / CreateRollFrame.
24px texture gombok, Dice/Coin/Pass/DE Up/Down/Highlight textúrák. Gombok a track gyermekei,
timer fölötti framelevel, tooltip, szövegcaption rejtve. Külső holder 362px, track 328x28.
CanPlayerRoll és RequestPlayerRoll közös kapu a kézi/auto úthoz. Dispatch előtti, 128 kulcsos
dedup véd STATE roundtábla cseréje ellen. Natív tieGeneration a public snapshot része;
legacy trusted döntőüzenet duplázását rövid dedup védi. Sim nem küld valódi rollt.
Rollhoz nincs BidDecision/BidderBalance; auto csak adott item/spec engedély és eligibility mellett.
Natív Submit és legacy Submit is elutasítja a DKP BID-et ROLL alatt.
