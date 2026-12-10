from profile_fixture import client

l=client()
l.execute(r'''
local t=A.SelectedProfile('raid');local bundle=assert(A.ResolveRaidProfiles(t.id))
check(bundle.schema==4 and bundle.loot and bundle.dkp,'saved composition resolves all required components')
local editor=A.RLRoleOptions().args.templates.args.boss.args
check(editor.defaults.args.baseNM.dialogControl=='MortoizeGuildDKPProfileInput','boss fields use native AceGUI profile editor')
editor.defaults.args.baseNM.arg.profileInput('10');editor.defaults.args.baseHC.arg.profileInput('20')
editor.boss1.args.NM.arg.profileInput('15');editor.boss2.args.NM.arg.profileInput('0');editor.boss3.args.NM.arg.profileInput('')
check(A.SaveProfile('raid'),'one save captures multiple input drafts without Enter')
t=A.SelectedProfile('raid')
check(t.modes.NM.boss==10 and t.modes.NM.bossValues['Lord Marrowgar']==15 and t.modes.NM.bossValues['Lady Deathwhisper']==0 and t.modes.NM.bossValues['Gunship Battle']==nil,'override, explicit zero and inheritance are distinct')
local options=A.RLRoleOptions().args.templates.args;options.raid.set(nil,'NAXX')
check(A.RLRoleOptions().args.templates.args.boss.args.boss1.args.boss.name=="Anub'Rekhan",'changing raid immediately shows the draft raid boss list')
options.raid.set(nil,'ICC');check(A.ProfileEditor('raid').modes.NM.bossValues['Lord Marrowgar']==15,'switching raids retains each raid override draft');assert(A.ReloadProfile('raid'))
local d=A.ProfileEditor('raid');d.modes.NM.boss='invalid';d.name='Pending name'
local before=t.name;check(not A.SaveProfile('raid')and A.SelectedProfile('raid').name==before and d.name=='Pending name','invalid save is atomic and retains draft')
check(not A.NewProfile('raid')and not A.SelectProfile('raid',t.id),'unsaved draft cannot be discarded by creating or switching')
A.ReloadProfile('raid');local id=t.defaults.loot
local lp=A.ProfileEditor('loot',id);lp.name='New loot name';check(A.SaveProfile('loot',id),'loot profile renamed')
check(t.defaults.loot==id and A.Profiles('loot')[id].name=='New loot name','rename retains reference identity')
local original=A.Profiles('loot')[id];local duplicate=assert(A.NewProfile('loot',id));local cd=A.ProfileEditor('loot',duplicate.id);cd.matrix[4].NM='ROLL';assert(A.SaveProfile('loot',duplicate.id))
check(original.matrix[4].NM~='ROLL','copy edits never mutate original')
local s=assert(A.BeginRaidTemplate(t.id,{rl='Writer',lm='Writer'}))
local snapshot=s.policy.loot.name
check(#A.ProfileReferences('loot',id)>0,'referenced deletion has an impact list')
check(A.DeleteProfile('loot',id)and t.defaults.loot=='','deletion explicitly unlinks future raid definitions')
check(s.policy.loot.name==snapshot and s.policy.loot.matrix[4].NM=='DKP','running raid retains its own policy values')
local b,e=A.ResolveRaidProfiles(t.id);check(not b and e=='MISSING_PROFILE','required dangling reference prevents future start')
local ids={};for id in pairs(A.Profiles('raid'))do ids[#ids+1]=id end
for _,id in ipairs(ids)do assert(A.DeleteProfile('raid',id))end
check(next(A.Profiles('raid'))==nil and A.SelectedProfile('raid')==nil,'last builtin can be deleted and never silently respawns')
check(A.RLRoleOptions().args.templates.args.empty~=nil and A.OperationalOptions().raid~=nil,'empty library renders in EC and runtime start panel')
check(A.NewProfile('raid')and A.SelectedProfile('raid'),'new template can be created from empty library')
local dk=A.SelectedProfile('dkp');local noteWrites=NoteWrites or 0;local dp=A.ProfileEditor('dkp');dp.netCap='500';dp.opening='25';dp.step='7'
check(A.SaveProfile('dkp')and (NoteWrites or 0)==noteWrites,'DKP policy save needs no financial write or reason')
check(A.SelectedProfile('dkp').opening==25 and A.SelectedProfile('dkp').step==7,'custom minimum and STEP are preserved')
print('PASS '..checks..' profile CRUD, input transactions, references, snapshots and empty-state checks')
''')

l=client()
l.execute(r'''
local t=A.SelectedProfile('raid');t.profileLinksVersion=nil
t.modes.NM.consumables={[40211]=A.ValidateConsumableRule(40211,{{count=0,dkp=0},{count=1,dkp=7}})}
t.modes.HC.consumables={[40212]=A.ValidateConsumableRule(40212,{{count=0,dkp=0},{count=10,dkp=30}})}
A.ProfileDatabase();local c=A.Profiles('consumables')[t.defaults.consumables]
check(c and not c.enabled and c.needsReview and c.groups.POTION.items[40211]and c.groups.POTION.items[40212],'per-item migration keeps selection but disables nonlinear new reward')
check(c.legacyRules.NM.consumables[40211].stages[2].dkp==7 and c.legacyRules.HC.consumables[40212].stages[2].dkp==30,'both different old ladders remain archived')
local b=assert(A.ResolveRaidProfiles(t.id));check(not b.consumables.legacyRules,'runtime snapshot excludes migration archives')
local cases={false,'broken',{groups='broken'},{groups={POTION={items={},stages={false}}}}}
for _,v in ipairs(cases)do local ok,result=pcall(A.ValidateComponentProfile,'consumables',v);check(ok and not result,'malformed nested consumable data is rejected without a Lua error')end
print('PASS '..checks..' migration and malformed-profile checks')
''')

for enabled in [False,True]:
    l=client();l.globals().OldEnabled=enabled
    l.execute(r'''
local t=A.SelectedProfile('raid');t.profileLinksVersion=nil;t.common.enabled=OldEnabled
t.modes.NM.enabled=not OldEnabled;t.modes.HC.enabled=true
for _,m in ipairs({'NM','HC'})do t.modes[m].boss=7;t.modes[m].finish=20;t.modes[m].bonuses={tank=10,healer=15}end
A.ProfileDatabase();local r=A.Profiles('roles')[t.defaults.roles]
check(not r.tankEnabled and not r.healerEnabled,'disabled or mode-specific old gates never become a globally enabled role reward')
if OldEnabled then
 check(not t.common.completionModes.NM and t.common.completionModes.HC,'old Normal-off gate remains off for completion DKP')
else
 check(not t.modes.NM.enabled and not t.modes.HC.enabled and not t.common.completionEnabled,'disabled old main gate stays disabled in all independent rewards')
 local d=A.ProfileEditor('raid');d.name='Renamed disabled profile';assert(A.SaveProfile('raid'))
 check(not A.SelectedProfile('raid').common.enabled,'renaming a disabled old profile cannot reactivate boss rewards')
end
print('PASS '..checks..' old master/mode gate migration checks')
''')
