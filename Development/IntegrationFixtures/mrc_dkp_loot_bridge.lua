local M=MortoizesRaidCooldowns
-- Read-only optional integration. DKP is the sole writer of native loot settings.
function M:PremadeLootContext(plan)
 local api=_G.MortoizeGuildDKPRaidLootAPI
 if type(api)~='table'or type(api.GetCapabilities)~='function'or type(api.GetContext)~='function'then return nil,'UNAVAILABLE'end
 local ok,cap=pcall(api.GetCapabilities)
 if not ok or type(cap)~='table'or cap.api~=1 or cap.context~=1 then return nil,'UNSUPPORTED'end
 local good,c=pcall(api.GetContext)
 if not good or type(c)~='table'then return nil,'UNAVAILABLE'end
 if c.source=='SIMULATION'or c.settlementOnly or c.status~='READY'then return nil,c.status or'INACTIVE'end
 if c.realm~=(GetRealmName and GetRealmName())or c.guild~=self:ManagementGuildKey()or c.raid~=plan.raid or c.size~=plan.size then return nil,'OTHER_RAID'end
 if c.source~='ACTIVE'and c.source~='PLANNED'then return nil,'INACTIVE'end
 -- An active raid cannot relabel a different future event's draft.
 if c.source=='ACTIVE'and self.premadeSession and self.premadeSession.plan.id~=plan.id then return nil,'OTHER_PLAN'end
 if type(c.lm)~='string'or c.lm==''then return nil,'MISSING_LM'end
 return self:Copy(c),'READY'
end
function M:RefreshPremadeLoot(session)
 if not session then return end
 local c,status=self:PremadeLootContext(session.plan)
 session.lootStatus=status;session.effectiveLM=c and c.lm or nil
 session.lootContext=c
 if c then
  session.lootStatus=c.collectionActive and c.actualMethod==c.desiredMethod and c.actualThreshold==2 and'APPLIED'or'WAIT_DKP'
 end
 return c
end
function M:PremadeEffectiveLootMaster(slot,plan)
 local c=self:PremadeLootContext(plan or self:PremadeDraft())
 if c then return self:InviteNameKey(slot.characterName)==self:InviteNameKey(c.lm)end
 return slot.lootMaster and true or false
end
function M:PremadeOperationText(status)
 local values={APPLIED={'Applied','Alkalmazva'},WAIT_DKP={'Waiting for DKP settings','DKP-beállításra vár'},UNAVAILABLE={'DKP unavailable','DKP nem érhető el'},UNSUPPORTED={'DKP update needed','DKP-frissítés szükséges'},
  OTHER_RAID={'Different raid','Másik raid'},OTHER_PLAN={'Different plan','Másik terv'},INACTIVE={'Inactive','Inaktív'},SELECT_MODE={'Choose loot distribution','Válassz loot elosztást'},UNSAVED_PROFILE={'Save DKP profile','Mentsd a DKP-profilt'},
  NATIVE_CONFIRMED={'Confirmed','Igazolva'},AWAITING_CLICK={'Apply in AutoInvite','Alkalmazd az AutoInvite ablakban'},CLICK_SENT={'Waiting for raid confirmation','Raid visszajelzésére vár'}}
 local v=values[status];return v and self:Text(v[1],v[2])or self:Text('Not ready','Még nem alkalmazható')
end
