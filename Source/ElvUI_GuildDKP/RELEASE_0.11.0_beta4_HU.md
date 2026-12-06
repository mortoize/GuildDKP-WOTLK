# GuildDKP 0.11.0-beta4 — látható szerkesztési fókusz

Az aktív szövegmező tartós Mortoize-kék (`76b8e7`) keretet kap; a natív EditBox kurzora 0,5 másodperces ütemben villog. Fókuszvesztéskor visszaáll az adott mező eredeti ElvUI keretszíne és átlátszósága. A mentett figyelések MIN/MAX/STEP szerkesztői is ezt a közös stílust kapják, az addon saját inputpooljában. Ez az EC szerkesztőkre, a külön játékbeli panelek és a több soros mezők közös stílusára is érvényes.

A keret nem hover-jelzés: csak a ténylegesen fókuszált mezőt jelöli. Az Enter/Escape, kijelölés, beviteli logika és sablonmentés módja megmarad. Fókuszváltás nem hoz létre új egérfogó réteget vagy folyamatos frissítőt. Adat-, pénzügyi és hálózati séma nem változott.

A felhasználói döntés közös jövőbeli addonkövetelményként rögzítve: `D:/WotLK/Addons/_Knowledge/STANDARDS.md`, a gyűjtemény és a Development AGENTS.md fájljaiban. Ez nem állítja, hogy az összes másik meglévő addon már át lett alakítva.

Ellenőrzés: `Development/Focus0110Beta4`. A natív AceGUI/ElvUI kódot futtató offline fókuszpróbák külön kezelik a rendereléstől a billentyű-, egér-, fókusz- és villogásprimitívek modelljét. Az élő klienspróba eredményét a kiadási audit rögzíti.
