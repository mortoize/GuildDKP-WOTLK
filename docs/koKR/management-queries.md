# Whispers 및 은행 링크

?dkp 및 ?dkp 이름 반환 개인 균형. ?dkp는 또한 당신의 은행을 표시합니다; ?dkp link MainName 검토 된 DKP-은행 요청을 제출합니다. ?main는 명확하게 합니다. 도움: ?help dkp. guild는 단 하나 지정된 작가가 개인적으로 replies를 채웁니다. 네거티브 그물은 제로 지출 가능한 기금과 부채입니다. 외부 문자는 RL 승인 된 길드 은행 바인딩이 필요합니다. GRM는 정체성 소유자를 유지; 사람들은 결코 자동적으로 합병되지 않습니다. 수치 DKP 은행은 별도의 미리보기가 필요하며, 기존의 alt 참고를 자동 추가하지 않습니다. G 은행 마커는 길드 은행의 아이템을 저장하는 것과 다릅니다.

# DKP, invitations, DBM and Cell

`?help dkp` describes your net/gross balance and DKP-bank. `?dkp` reads your balance; `?dkp CharacterName` reads another character. The machine-readable balance response is retained. `?help dkp link` and `?help dkp requests` explain `?dkp link MainName`: a bank-link request, separate from GRM main/alt. It neither merges balances nor approves itself. Pending waits for approval; writing waits for native Officer Note acknowledgement. Rights, identity and financial work are revalidated. Wait five seconds between DKP requests.

`?help invite`, `?help invite conditions` and `?help invite states` explain MRC AutoInvite. The organizer starts it explicitly. Send the exact word; the default is `+`. A custom word is private unless explicitly shared with eligible requesters. Enabled channel, guild rank/friends/audience, level, selected Premade character, native invite rights, combat, existing membership and free raid places remain authoritative. Help starts nothing. A sent invitation is not joined membership. Stopping cancels unsent work and does not replay it later.

`?help dbm` describes the native `status` whisper during an active boss fight. DBM owns AutoRespond, safe-sender checks and the raid leader's status-whisper restriction. Helper does not invoke or replace DBM's responder.

`?help cell` lists the receiver's current Spell Request keyword patterns; `?help cell conditions` explains the conditions. Patterns are case-insensitive Lua patterns. Cell may require a known Spell, free Cooldown, missing Buff and a visible group unit. A request indicator or Cooldown reply is not a cast confirmation; no automatic cast is performed. Queued help is invalidated if keywords or relevant settings change.
