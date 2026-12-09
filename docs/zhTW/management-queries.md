# 耳語和銀行連結

?dkp 和 ?dkp 名稱為返回私人餘額。 ?dkp 還顯示你的銀行; ?dkp link 主名提交已審查 DKP-銀行請求。 ?main 僅澄清。幫助 : ?help dkp。在 guild 聊天中,單個指定寫作人私下回復。負值淨額是零可使用資金的債務。外部字元需要經 RL 批准的 guild 銀行繫結 。 GRM 身份所有者; 人永遠不會自動合併。 合併數字 DKP 銀行需要單獨的預覽, 絕不自動新增舊的 alt 紙幣。 G 銀行標記不同於為 guild 銀行儲存專案 。

# DKP, invitations, DBM and Cell

`?help dkp` describes your net/gross balance and DKP-bank. `?dkp` reads your balance; `?dkp CharacterName` reads another character. The machine-readable balance response is retained. `?help dkp link` and `?help dkp requests` explain `?dkp link MainName`: a bank-link request, separate from GRM main/alt. It neither merges balances nor approves itself. Pending waits for approval; writing waits for native Officer Note acknowledgement. Rights, identity and financial work are revalidated. Wait five seconds between DKP requests.

`?help invite`, `?help invite conditions` and `?help invite states` explain MRC AutoInvite. The organizer starts it explicitly. Send the exact word; the default is `+`. A custom word is private unless explicitly shared with eligible requesters. Enabled channel, guild rank/friends/audience, level, selected Premade character, native invite rights, combat, existing membership and free raid places remain authoritative. Help starts nothing. A sent invitation is not joined membership. Stopping cancels unsent work and does not replay it later.

`?help dbm` describes the native `status` whisper during an active boss fight. DBM owns AutoRespond, safe-sender checks and the raid leader's status-whisper restriction. Helper does not invoke or replace DBM's responder.

`?help cell` lists the receiver's current Spell Request keyword patterns; `?help cell conditions` explains the conditions. Patterns are case-insensitive Lua patterns. Cell may require a known Spell, free Cooldown, missing Buff and a visible group unit. A request indicator or Cooldown reply is not a cast confirmation; no automatic cast is performed. Queued help is invalidated if keywords or relevant settings change.
