# Whispers et liens bancaires

?dkp et ?dkp Nom retourner les soldes privés. ?dkp affiche également votre banque; ?dkp link MainName soumet une demande de banque DKP révisée. ?main clarifie seulement.  Aide : ?help dkp.  Dans guild chat, l'auteur unique désigné répond en privé. Le montant net négatif est la dette avec zéro fonds dépensables. Les caractères externes exigent une comptabilisation de la guilde approuvée par RL. GRM reste le propriétaire de l'identité ; les gens ne sont jamais fusionnés automatiquement. La fusion numérique des banques DKP nécessite un prévisualisation séparé, jamais l'ajout automatique d'une vieille note alt. Le marqueur de la banque G diffère du stock des articles pour la banque de la guilde.

# DKP, invitations, DBM and Cell

`?help dkp` describes your net/gross balance and DKP-bank. `?dkp` reads your balance; `?dkp CharacterName` reads another character. The machine-readable balance response is retained. `?help dkp link` and `?help dkp requests` explain `?dkp link MainName`: a bank-link request, separate from GRM main/alt. It neither merges balances nor approves itself. Pending waits for approval; writing waits for native Officer Note acknowledgement. Rights, identity and financial work are revalidated. Wait five seconds between DKP requests.

`?help invite`, `?help invite conditions` and `?help invite states` explain MRC AutoInvite. The organizer starts it explicitly. Send the exact word; the default is `+`. A custom word is private unless explicitly shared with eligible requesters. Enabled channel, guild rank/friends/audience, level, selected Premade character, native invite rights, combat, existing membership and free raid places remain authoritative. Help starts nothing. A sent invitation is not joined membership. Stopping cancels unsent work and does not replay it later.

`?help dbm` describes the native `status` whisper during an active boss fight. DBM owns AutoRespond, safe-sender checks and the raid leader's status-whisper restriction. Helper does not invoke or replace DBM's responder.

`?help cell` lists the receiver's current Spell Request keyword patterns; `?help cell conditions` explains the conditions. Patterns are case-insensitive Lua patterns. Cell may require a known Spell, free Cooldown, missing Buff and a visible group unit. A request indicator or Cooldown reply is not a cast confirmation; no automatic cast is performed. Queued help is invalidated if keywords or relevant settings change.
