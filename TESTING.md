# Testing

Python 3.13 and the Lupa Lua 5.1 backend are used for portable checks.

```text
python -m pip install -r requirements-ci.txt
python Development/publication.py dependencies
python Development/publication.py ci
```

CI checks explicit publication inputs, installer roots, original-client TOCs, XML closure, Lua 5.1 syntax, deterministic/immutable archives and the behavioral commands declared in release-manifest.json. Cross-addon inputs are pinned by commit. Dependencies are checked out beside this repository under their canonical addon names.

Historical/native suites may additionally need the original WotLK ElvUI/FrameXML, old archives or private external data; these inputs are not bundled. Native UI cursor/render, protected combat behavior, cold login and raid/FPS acceptance remain separate checks. The publication workflow does not claim these from mocks.

Local performance RC: `python -B -m unittest discover -s Development -p test_lazy_documentation.py` proves cold metadata-only help, ten-language content and package failure/combat states. Additional behavior suites are listed in release-manifest.json. No native render/FPS/taint/server acceptance is inferred.


Guild query regressions: `python -X utf8 -B Development/test_native_guild_query.py`, `python -X utf8 -B Development/test_native_membership.py`. Set GUILD_QUERY_TEST_ARCHIVE (DATASTORE_TEST_ARCHIVE for DataStore) to validate actual installer bytes.

## Required interoperability regressions and independent releases

`python Development/regression.py` runs affected installer-to-installer contracts first, then this product's declared regressions. `publication.py ci` uses the same runner before packaging. `--integration-only` runs only the affected integration baseline. Missing/failed/skipped/empty checks block; successful evidence is bound to the exact candidate addon/ZIP, selected peers and architecture. The publisher validates it before release-service access.

Compatibility depends on API/capability/data contracts, never equality of addon release labels. `integration-lock.json` hashes are reproducible test inputs, not runtime version requirements. Each release tests its own affected routes against the reviewed peer installers; unrelated addons are not fetched or required to pass their separate product regressions. Producers and consumers can be developed/released independently while incompatible protocol/schema changes still fail. The candidate's own root/dependency/SavedVariables scopes must match `integration-architecture.json`; historical peer TOCs need not equal a newer architecture snapshot.

`python Development/release_integration.py --all-contracts` audits the complete16-product reference cohort. `--cohort map.json` audits16 explicit local candidate ZIPs. Complete audits do not certify a single-addon release. External Cell changes are tested with the actual scoped source in their repair report; unrelated own releases do not depend on Cell release labels.

All16 own products and their internal modules/storage/communication/absence decisions are documented in the maintained `D:/WotLK/Addons/_Knowledge/ADDON_ARCHITECTURE.md` and the checked-in machine architecture. Changed contracts require updates to the affected product's contract snapshot, the canonical architecture and actual producer/consumer, partner absence and recovery tests. Explicit RUIS presentation adapters and MRC private paladin hand-back remain the only documented task takeovers; no implicit foreign SavedVariables writes.

Shared InspectData snapshots/metrics reach GRM without a second inspect or foreign native talent read. Fresh GUID/class/snapshot identity, complete/reliable active talents, inactive tuple preservation, stable gear, combat/native permissions/opt-in/note ACK still apply. Ready Check's response window is mandatory even with legacy settings. RaidFails packs use payload ABI1 plus full catalog validation, not matching RC numbers. Native raid/UI/font/caret/combat/taint/server ACK/FPS/Swatter acceptance remains separate from offline PASS.


Whisper help/bridge regressions: `python -B -X utf8 Development/test_whisper_outcomes.py`. `WHISPER_TEST_ARCHIVE` selects the exact candidate installer for these checks. These tests run isolated Lua5.1 and never send game/network messages.

## Raid Loot / Premade release regressions (2026-12-10)

`python Development/publication.py ci` runs these required checks, alongside all existing product and pinned-peer integration gates. Empty, skipped or failed mandatory checks block release.

- `python -m unittest discover -s Development -p test_group_loot_policy.py`
- `python -m unittest discover -s Development -p test_group_loot_runtime.py`
- `python -m unittest discover -s Development -p test_loot_original_history.py`
- `python -m unittest discover -s Development -p test_raid_loot_contract.py`
- `python -m unittest discover -s Development -p test_elvui_loot_owner.py`


PerformanceS25: `python -X utf8 -B Development/test_announcement_progress.py`
loads the actual TOC/journal/announcement queue with controlled native API/time.
It covers bounded ready-group progress, independent GUILD/RAID retry and sends,
pending/partial batches, sent-index reload, dedup and changing destinations.
Each tick visits at most16 groups and attempts at most one chat API call/second.
The saved head remains the oldest incomplete group. RAM scan/channel cursors
do not enter SavedVariables; optional per-channel retry records live beside
the existing saved sent indices. Native chat delivery/ACK and StabilityMonitor
CPU/heap/latency acceptance remain separate.


PerformanceS26: `python -X utf8 -B Development/test_finance_blockers.py`
loads actual money, note, state, ledger and role paths. Separate weak-key RAM
indexes cover stored raid/drop notes and active reward-row notes. Discovery
stops at a first blocker, continues later for other banks, and only marks a
negative complete after all rows. Positive refs recheck note/bank/done/except.
Touch, note creation, delivery-bank assignment and accepted snapshot/ledger/
role/raid lifecycle replacements invalidate; root changes and unknown name
hooks use fresh discovery. These indexes never enter SavedVariables.
Native finance authority/expected note/identity/ACK and active-only busy scope
remain mandatory. Host iteration reductions do not prove native ms/heap gains;
native StabilityMonitor and raid/combat/ACK acceptance remain pending.


PerformanceS27: `python -X utf8 -B Development/test_preflight_scanner.py`
compares the real guard to the exact frozen own preflight receiver in
`Development/tests/preflight_before.lua` (separate namespace, never runtime).
It covers all57 kinds, binary/caret/byte/token/depth boundaries,10,000raw-byte
cases,500actual serializer cases and real rejected native fragment ingress.
The host AceSerializer cannot serialize every extended byte; all256 raw bytes
are still compared directly, while actual serializer cases use supported
0..127 control/escape bytes. No third-party library was changed.
Literal caret search avoids sparse raw pattern scanning; a64-token probe keeps
the old structural iterator for dense prefixes. Dense-prefix/long-tail payloads
may retain the old pattern cost. This prerequisite leaves the full synchronous
AceSerializer decode/apply and native StabilityMonitor acceptance open.


PerformanceS28: test_cooperative_decode.py, test_serializer_iterator.py and
test_recovery_atomic.py are mandatory. The exact reviewed optional managed-fork
patch is reproduced over the real locked Ace dependency by
serializer_iterator_fixture.py; no new parser or third-party blob is embedded.
GDKP_TEST_SERIALIZER_SOURCE selects an actual reviewed fork/ZIP provider file.
Both its normalized hash and the portable extension must match the reviewed
ABI1 source. Default CI includes the old provider fallback and exact reference
extension; current-byte actual fork and dependency-ZIP results remain separate.
The installer contract also loads its actual candidate TOC and proves missing,
returning and compatible provider behavior. Active queue bytes/jobs, reset,
book/source/callback/hook changes, partial graph collection and late native
authority are required. Default Serialize/Deserialize/embed remain compatible.
LM recovery now prepares all owned fields before publishing or announcing.
Native StabilityMonitor/per-frame CPU/heap/GC and real raid/combat/ACK remain
unmeasured here; compatibility fallback and final callbacks may be indivisible.

Required compiler compatibility: the exact installer payload and inline XML scripts are checked by both pinned Lupa Lua 5.1 and LuaJIT 2.1 backends. Missing backends fail validation. Every LuaJIT function has a separate GC/numeric constant budget of 32768. Run `python -B -m unittest discover -s Development -p test_lua_compat.py` for the focused publisher regression. Native acceptance on both game clients remains separate.

## 0.16.4-RC1 development candidate

Optional buffer for bounded configuration base64; original printable format/checksum/parser and finance data ownership unchanged.

`python -X utf8 -B Development/test_luajit_runtime.py` checks actual runtime code against frozen previous behavior in real Lua5.1/LuaJIT, including optional module absence. `LUAJIT_KERNEL_ARCHIVE` selects actual installer bytes. Full publication CI remains required; no native WoW/FPS acceptance claimed.

## 0.16.5-RC1: owned configuration byte buffer candidate

Optional LuaJIT FFI + string.buffer reserve/commit path writes Base64 bytes directly into its own buffer. A four-byte local self-test gates the API and pointer type; missing/partial/denied capability keeps the existing buffer/string implementation. Encoding dispatch is capped at 131072 input bytes and decoding at 262144 encoded bytes; larger private inputs retain the original path. All bytes committed are initialized, no buffer mutation/yield occurs while a pointer is borrowed, the buffer remains anchored through commit, and its capacity is freed after extraction/error rejection. No DLL, native file, worker/callback or foreign-memory access.

The original printable MGDKP-CONFIG:1 envelope, AceSerializer, checksum, canonical Base64 padding, tree/schema/size/depth limits and Lua5.1 path remain. Nothing imports/applies configuration automatically, or changes bank, journal, notes, live session, loot, communication authority or original saved-data ownership. `/reload`/client game acceptance remains separate; no quantified native FPS/RSS claim.

`python -X utf8 -B Development/test_config_byte_buffer.py` compares accepted 0.16.4 behavior and an independent Base64 oracle on both real engines, source and actual ZIP via LUAJIT_KERNEL_ARCHIVE. It covers byte/boundary/tail/padding/error/capability behavior, bounded pointer lifetime and real serializer envelope checks. Full product and affected installer integration remain mandatory.

## Hungarian localization review — 2026-12-26

Run `python -X utf8 -B -m unittest discover -s Development -p test_hungarian_review.py`. Both Lua 5.1 and LuaJIT backends are mandatory. The tests execute actual locale selection and presentation functions; native rendering/raid acceptance remains separate. Set `HU_LOCALIZATION_ARCHIVE` to the actual installer ZIP to verify its locale code against the reviewed source oracle. The compiler validates `docs/hungarian-review.json` before generating output; stale cache values and excluded data/native-alias bindings fail closed. Update reviewed values only after source, meaning and call-site review, never by copying a failing catalog into the oracle.
