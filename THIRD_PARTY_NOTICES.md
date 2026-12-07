# Licensing and attribution

Existing source headers, author credits, license texts and provenance documents remain authoritative for their respective files. This migration does not assign a blanket license to the project or relicense third-party material. Dependencies listed in the README are separate projects unless their files are explicitly bundled.

## Existing license files

No standalone license file was present in this source tree. Existing source headers and attribution are retained; no new license is assigned by this migration.

Retain these notices and any file-specific attribution when redistributing the corresponding source or assets.

## Item facts added in 0.8.0-beta1

ConsumableCatalog.lua and EquipmentFacts.lua are generated factual item references from [AzerothCore item_template](https://github.com/azerothcore/azerothcore-wotlk/blob/master/data/sql/base/db_world/item_template.sql). Source table SHA256: bd4859be01946ca1521f7896f558f665e1e1d98890757a3df30e717b62768cc6. The generator, selection rules and extracted metadata are in Development/Implementation20261128. AzerothCore's [upstream license](https://github.com/azerothcore/azerothcore-wotlk/blob/master/LICENSE) is GPL version 2; this notice does not assign a new blanket license to the addon. No upstream runtime addon code is included by this item-fact extraction.

Original 3.3.5 FrameXML [TradeFrame.lua](https://github.com/tekkub/wow-ui-source/blob/3.3.5/FrameXML/TradeFrame.lua) and [LootFrame.lua](https://github.com/tekkub/wow-ui-source/blob/3.3.5/FrameXML/LootFrame.lua) were read to check event/API contracts; their implementations are not bundled. Existing legacy GuildDKP adapter attribution remains applicable.

## Publication scope

The root MIT grant covers original Mortoize work only. Existing component headers, author credits and supplied license texts remain authoritative for their files. Separate runtime dependencies are not claimed as Mortoize code.

Component notice files:
- [Source/ElvUI_GuildDKP/Libs/LibMortoizeWhisper-1.0/LICENSE.txt](https://github.com/mortoize/GuildDKP-WOTLK/blob/main/Source/ElvUI_GuildDKP/Libs/LibMortoizeWhisper-1.0/LICENSE.txt)
