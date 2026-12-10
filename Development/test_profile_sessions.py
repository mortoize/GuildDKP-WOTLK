from profile_fixture import client,flush

rl,lm=client('Writer'),client('Reader')
clients={'Writer':rl,'Reader':lm}
lm.execute(r'''
local t=A.SelectedProfile('raid');local id=t.defaults.loot;local p=A.ProfileEditor('loot',id)
p.name='LM own setup';p.matrix[4]={NM='ROLL',HC='ROLL'};p.nativeMethod='group';p.auctionStart='QUEUE';assert(A.SaveProfile('loot',id))
A.Prefs().roles={rl='Writer',lm='Reader'}
local s,e=A.StartConfiguredRaid();check(not s and e=='WAIT_PROFILE_PEER','LM first checks RL capability')
''')
flush(clients)
lm.execute("local s,e=A.StartConfiguredRaid();check(not s and e=='START_PROPOSED','LM sends a reviewable composition proposal')")
flush(clients)
rl.execute(r'''
check(A.profileStartProposal and A.profileStartProposal.bundle.loot.name=='LM own setup','RL receives resolved values rather than trusting its own matching local IDs')
check(A.RaidCompositionSummary(A.profileStartProposal.bundle):find('LM own setup',1,true),'RL can review actual proposed policies')
A.OfficerEditable=function()return false end
local s,e=A.AcceptProfileStartProposal();check(not s and e=='WAIT_PROFILE_PEER','RL checks LM capability before activating')
''')
flush(clients)
rl.execute(r'''
local s,e=A.AcceptProfileStartProposal();check(s,e)
check(s.financial==false and A.IsRL()and not A.CanWrite(),'free ROLL-only raid can be controlled without gaining note-write permission')
check(A.RaidLootAuthority(s,'rl')and not A.CanWrite(),'free-roll RL can manage nonfinancial raid records without gaining money permission')
check(s.lm.matrix[4].NM=='ROLL'and s.policy.loot.name=='LM own setup','accepted remote profile values become the immutable session policy')
''')
flush(clients)
lm.execute("check(A.IsHost()and A.Active().policy.schema==4 and A.Active().lm.matrix[4].HC=='ROLL','LM receives and hosts exactly the accepted profile snapshot')")
rl.execute(r'''
local s=A.Active();local calls=0;local method='master';local threshold=4;local combat=true
GetLootMethod=function()return method,nil,1 end;GetLootThreshold=function()return threshold end
SetLootMethod=function(m)calls=calls+1 end;SetLootThreshold=function(n)calls=calls+1 end;InCombatLockdown=function()return combat end
A.ProfileLootSetupTick(s);check(calls==0 and s.nativeLootSetup.error=='COMBAT','combat defers native raid setting changes')
combat=false;A.ProfileLootSetupTick(s);check(calls==2 and s.nativeLootSetup.state=='REQUESTED','successful API calls are requests, not false server acknowledgements')
method='group';threshold=2;A.ProfileLootSetupTick(s);check(s.nativeLootSetup.state=='APPLIED','native values are reread before setup is confirmed')
print('PASS '..checks..' proposal, free-roll permissions, snapshot and native setup checks')
''')
lm.execute("print('PASS '..checks..' LM capability and snapshot checks')")

l=client()
l.execute(r'''
local t=A.SelectedProfile('raid');local s,e=A.BeginRaidTemplate(t.id,{rl='Writer',lm='Reader'})
check(not s and e=='WAIT_PROFILE_PEER','unconfirmed older LM cannot host new policies')
Now=Now+6;s,e=A.BeginRaidTemplate(t.id,{rl='Writer',lm='Reader'})
check(not s and e=='PROFILE_PEER_REQUIRED'and not A.Active(),'capability timeout leaves the raid unstarted')
local messages={{configVersion=4,policy=false},{configVersion=4,policy={schema=4,raid='bad'}},{configVersion='bad',roles={}}}
for _,d in ipairs(messages)do local ok=pcall(A.HandleRoleProtocol,'RAID_SESSION',d,'RAID','Reader');check(ok,'malformed descriptors never crash the receiver')end
print('PASS '..checks..' unsupported-peer and malformed-protocol checks')
''')
