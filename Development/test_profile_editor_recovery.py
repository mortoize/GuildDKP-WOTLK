"""Blank consumable rewards and draft-preserving CRUD across all five editors."""
from pathlib import Path
import contextlib,importlib.util,io,json,os,sys,tempfile,zipfile
ROOT=Path(__file__).resolve().parents[1]
SOURCE=Path(sys.argv[1])if len(sys.argv)>1 and Path(sys.argv[1]).is_dir()else ROOT/'Source/ElvUI_GuildDKP'
OUT=Path(os.environ.get('GUILDDKP_TEST_REPORT_DIR',ROOT/'Development/ProfileEditor0130RC4'));OUT.mkdir(parents=True,exist_ok=True)
spec=importlib.util.spec_from_file_location('profile_recovery_fixture',ROOT/'Planning/2026-11-28/audit_bidbar_scenarios.py');h=importlib.util.module_from_spec(spec);spec.loader.exec_module(h)
def client(source=SOURCE):
 h.SOURCE=source;l=h.client();l.execute("Me='Writer';Event('PLAYER_ENTERING_WORLD');checks=0;function check(v,m)checks=checks+1;assert(v,m)end");return l
with tempfile.TemporaryDirectory(prefix='gdkp-profile-rc3-')as tmp:
 with zipfile.ZipFile(ROOT/'Development/IntegrationFixtures/Mortoizes_GuildDKP_v0.13.0_RC3.zip')as z:z.extractall(tmp)
 old=client(Path(tmp)/'ElvUI_GuildDKP')
 old.execute("local d=A.ProfileEditor('consumables');d.name='Guild consumables (ICC25)';d.groups.POTION.stages={{count=0,dkp=''},{count='12',dkp='10'},{count='24',dkp='15'},{count='30',dkp='20'}};local p,e=A.SaveProfile('consumables');BaselineInvalid=not p and e=='INVALID_STAGES';local n,why=A.NewProfile('consumables');BaselineNewBlocked=not n and why=='UNSAVED_PROFILE'")
 baseline={'blank_zero_reward_blocks_rename':old.eval('BaselineInvalid'),'dirty_draft_blocks_new':old.eval('BaselineNewBlocked')};assert all(baseline.values())
l=client()
l.execute(r'''
local d=A.ProfileEditor('consumables');d.name='Guild consumables (ICC25)'
d.groups.POTION.stages={{count=0,dkp=''},{count='12',dkp='10'},{count='24',dkp='15'},{count='30',dkp='20'}}
local saved,e=A.SaveProfile('consumables');check(saved and saved.name=='Guild consumables (ICC25)','renaming succeeds with the screenshot-shaped draft: '..tostring(e))
local stages=saved.groups.POTION.stages
check(#stages==4 and stages[1].count==0 and stages[1].dkp==0,'blank base reward normalizes to numeric zero')
check(stages[2].count==12 and stages[2].dkp==10 and stages[3].count==24 and stages[3].dkp==15 and stages[4].count==30 and stages[4].dkp==20,'all configured positive thresholds and rewards are preserved')
local id=saved.id;d=A.ProfileEditor('consumables');d.groups.FLASK_ELIXIR.stages={{count=0,dkp='   '},{count=1,dkp=''}}
check(A.SaveProfile('consumables').groups.FLASK_ELIXIR.stages[2].dkp==0,'blank rewards on either branch consistently mean no bonus')
d=A.ProfileEditor('consumables');d.groups.POTION.stages[2].count=''
local p,err,issue=A.SaveProfile('consumables');check(not p and err=='INVALID_STAGES'and issue.group=='POTION'and issue.index==2 and issue.field=='minimum','invalid minimum identifies exact group and row')
local text=A.RLRoleOptions().args.consumables.args.status.name();check(text:find('Potion',1,true)and text:find('2',1,true),'invalid child field is visible on the parent profile page')
check(A.SelectedProfile('consumables').groups.POTION.stages[2].count==12 and d.groups.POTION.stages[2].count=='','failed save is atomic and keeps the repairable draft')
d.groups.POTION.stages[2].count=0;p,err,issue=A.SaveProfile('consumables');check(not p and issue.field=='duplicate'and issue.index==2,'duplicate minima remain invalid with precise feedback')
d.groups.POTION.stages[2].count=12;d.groups.POTION.stages[2].dkp=-1;p,err,issue=A.SaveProfile('consumables');check(not p and issue.field=='dkp','negative reward is rejected, never normalized away')
d.groups.POTION.stages[2].dkp=1.5;check(not A.SaveProfile('consumables'),'fractional DKP remains invalid')
d.groups.POTION.stages[2].dkp=nil;check(not A.SaveProfile('consumables'),'missing malformed reward is not silently treated as a deliberate blank string')
for _,lang in ipairs({'HU','EN'})do A.settings.uiLanguage=lang;local message=A.ProfileError('INVALID_STAGES',{group='FLASK_ELIXIR',index=3,field='minimum'});check(message:find('Flask / Elixir',1,true)and message:find('3',1,true),'precise validation is available in '..lang)end
''')
checks=l.eval('checks')
for kind in ['raid','consumables','roles','dkp','loot']:
 l=client();l.globals().Kind=kind
 l.execute(r'''
 local function options()return Kind=='loot'and A.LootMasterRoleOptions().args.auction.args or A.RLRoleOptions().args[({raid='templates',consumables='consumables',roles='roles',dkp='policy'})[Kind]].args end
 local selected=A.SelectedProfile(Kind);local id=selected.id;local originalName=selected.name
 local d=A.ProfileEditor(Kind);d.name='Pending '..Kind;local pending=d.name
 if Kind=='consumables'then d.groups.POTION.stages[1].count='invalid'end
 local notes,packets,chats=NoteWrites,#NetOut,#ChatOut
 local oldDraft=A.ProfileEditor(Kind,id);options().new.func();local created=A.SelectedProfile(Kind)
 check(created.id~=id,'New is available with an unsaved '..Kind..' draft')
 check(A.ProfileEditor(Kind,id)==oldDraft and oldDraft.name==pending,'New preserves the exact previous '..Kind..' draft')
 check(A.Profiles(Kind)[id].name==originalName,'New never silently saves old '..Kind..' changes')
 local marked=options().selected.values()[id];check(marked:find('vázlat',1,true)or marked:find('draft',1,true),'selector marks the saved pending '..Kind..' draft')
 local fresh=created.id;A.ProfileEditor(Kind).name='Second pending '..Kind
 options().selected.set(nil,id);check(A.SelectedProfile(Kind).id==id and A.ProfileEditor(Kind).name==pending,'UI selection restores the pending '..Kind..' draft')
 check(A.ProfileEditor(Kind,fresh).name=='Second pending '..Kind,'switching preserves the draft being left too')
 local copySource=A.SelectedProfile(Kind).name;options().copy.func();local copy=A.SelectedProfile(Kind)
 check(copy.id~=id and copy.id~=fresh and copy.name:find(copySource,1,true),'Duplicate remains usable with dirty '..Kind..' drafts')
 check(A.ProfileEditor(Kind,id).name==pending,'Duplicate preserves the original pending '..Kind..' draft')
 check(NoteWrites==notes and #NetOut==packets and #ChatOut==chats,'profile CRUD is local configuration only for '..Kind)
 -- Existing strict API callers retain their guard. Only the editor requests
 -- preservation, and raid starts still require valid saved definitions.
 A.ProfileEditor(Kind).name='Unsaved copy';local blocked,err=A.NewProfile(Kind)
 check(not blocked and err=='UNSAVED_PROFILE','strict API guard remains for '..Kind)
 local encoded=A.serializer:Serialize(A.settings);local ok,restored=A.serializer:Deserialize(encoded);check(ok,'drafts serialize for '..Kind)
 A.settings=restored;check(A.ProfileEditor(Kind,id).name==pending and A.ProfileEditor(Kind,fresh).name=='Second pending '..Kind,'both '..Kind..' drafts survive the persistence boundary')
 ''')
 checks+=l.eval('checks')
from input_surface_fixture import client as ui_client
with contextlib.redirect_stdout(io.StringIO()):l=ui_client(SOURCE)
l.execute(r'''
checks=0;function check(v,m)checks=checks+1;assert(v,m)end
local gui=LibStub('AceGUI-3.0');NativeSkin:HookAce3(gui,100);A.RegisterProfileWidgets()
local p=A.ProfileEditor('consumables');p.groups.POTION.stages={{count=0,dkp=0},{count=12,dkp=10},{count=24,dkp=15},{count=30,dkp=20}}
local options=A.RLRoleOptions().args.consumables.args;local widgets={}
local host=CreateFrame('Frame',nil,UIParent);host.content=host;host:SetSize(800,500);host:Show()
local function field(option,value)
 local w=gui:Create(option.dialogControl);w:SetParent(host);w:SetLabel('Test input');w:SetText(value);w.userdata.option=option;w.frame:Show();widgets[#widgets+1]=w;return w
end
local name=field(options.name,p.name);name.editbox:SetText('Guild consumables (ICC25)');name.editbox:GetScript('OnTextChanged')(name.editbox,true)
local base=field(options.POTION.args.stages.args.stage1.args.dkp,'0');base.editbox:SetText('');base.editbox:GetScript('OnTextChanged')(base.editbox,true)
check(p.name=='Guild consumables (ICC25)'and p.groups.POTION.stages[1].dkp=='','actual native EditBox callbacks stage rename and blank reward')
base.editbox:SetFocus();options.save.func();local saved=A.SelectedProfile('consumables')
check(saved.name=='Guild consumables (ICC25)'and saved.groups.POTION.stages[1].dkp==0 and saved.groups.POTION.stages[4].dkp==20,'real editor Save action normalizes only the blank reward and saves the rename')
for _,w in ipairs(widgets)do gui:Release(w)end
check(not A.ConfigurationHasFocus(),'release leaves no stale focus after profile save')
''')
checks+=l.eval('checks')
report={'passed':True,'checks':checks,'baseline_rc3':baseline,'kinds':['raid','consumables','roles','dkp','loot'],'native_lua_widgets':True,'native_c_renderer_verified':False,'game_controlled':False,'live_note_writes':False}
(OUT/'PROFILE_EDITOR_RESULTS.json').write_text(json.dumps(report,indent=2)+'\n')
print('PASS',checks,'blank consumable reward, precise validation, draft-preserving five-profile CRUD/persistence and native editor action checks')
