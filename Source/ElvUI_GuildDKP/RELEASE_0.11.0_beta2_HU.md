# GuildDKP 0.11.0-beta2

Az EC szövegmezői a teljes natív ElvUI Ace3 skinnel is követik a tényleges befogadó keret szintjét. A skin a mezőt a háttér gyermekévé teszi; a saját runtime mezőknél a háttér a mező gyermeke. A javítás mindkettőt kezeli, a mezőt a fogadó panel fölött, hátterét a szöveg alatt tartja, áthelyezés/megmutatás és pooling után is. A közös AceGUI vagy ElvUI kódját nem módosítja.

A GuildDKP hagyományos egysoros EC mezői ugyanezt a natív beviteli keretet használják. A profilmezők gépeléskor vázlatot írnak, a többi mező az eredeti Enter/OK módon ment. A tiltott mezők tiltva maradnak. A sablonok, DKP és raidnaplók formátuma nem változott.

Offline: teljes beta1 ZIP-ből reprodukált alacsonyan maradó beviteli felület, geometriai egércélzás, fókuszátadás, kijelöléses gépelés, atomikus profilmentés, letiltás/visszaengedés, újrahasználat. Natív widget28, MerfinPlus30, WeakAuras31, kikapcsolt Ace3 skin és gyermekekre terjedő szintváltozás. Ez Lua + keretmodell: a kliens tényleges hardveres kattintását és további addonok hatását nem igazolja. A játékot nem indítottuk el és az élő telepítés/WTF nem módosult.

A 0.11.0-beta1 funkcióinak leírása változatlanul a RELEASE_0.11.0_beta1_HU.md dokumentumban található.
