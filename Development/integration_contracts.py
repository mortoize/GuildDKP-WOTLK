"""Release-cohort behavior checks against installer payloads, using Lua 5.1."""
from pathlib import Path
import itertools
import json
import math
import re
import unittest

HERE = Path(__file__).resolve().parent
WHISPER = ('ElvUI_GuildDKP', 'ElvUI_GRM', 'Mortoizes_RaidCooldowns', 'Mortoizes_WhisperHelper')
LIBRARY = 'Libs/LibMortoizeWhisper-1.0/LibMortoizeWhisper-1.0.lua'


def lua51():
    # Receipt verification in the publish job is stdlib-only; executing tests requires Lupa.
    from lupa.lua51 import LuaRuntime
    return LuaRuntime(unpack_returned_tuples=True)


def text(files, addon, name):
    return files[addon + '/' + name.replace('\\', '/')].decode('utf-8-sig')


def whisper_vm(files, order=WHISPER):
    v = lua51()
    v.execute((HERE / 'IntegrationFixtures/integration_whisper335.lua').read_text('utf-8'))
    v.execute((HERE / 'IntegrationFixtures/integration_libstub.lua').read_text('utf-8'))
    v.execute('''
    GRM335=nil;ElvUI={{}};Me='Officer';GuildNames={'Officer','Hunter','Main'}
    NativeEditor=true;NoteWrites=0
    function GuildRosterSetPublicNote()NoteWrites=NoteWrites+1 end
    function GuildRosterSetOfficerNote()NoteWrites=NoteWrites+1 end
    local create=CreateFrame
    function CreateFrame(...)local f=create(...);f.Hide=function()end;f.Show=function()end;return f end
    function CanEditPublicNote()return NativeEditor end
    function CanEditOfficerNote()return NativeEditor end
    function GetGuildInfo()return 'Integration Guild','Officer',1 end
    function UnitGUID()return '0x0000000000000001'end
    function GetNumTalentGroups()return 2 end
    function GetActiveTalentGroup()return 1 end
    function GetGuildRosterInfo(i)
      local n=GuildNames[i];if n then return n,i==1 and 'Officer'or'Member',i==1 and 1 or 2,80,i==2 and 'Hunter'or'Paladin','Dalaran','','',true,'',i==2 and 'HUNTER'or'PALADIN'end
    end
    GRM335DB={schema=1,nodeId='INTEGRATION',clock=0,settings={guildWritesEnabled=false},guilds={}}
    ''')
    for name in ('Bootstrap.lua', 'Util.lua', 'Json.lua', 'Store.lua', 'Roster.lua',
                 'Modules/SpecModel.lua', 'Profile.lua', 'Modules/ProfileScores.lua',
                 'Modules/Permissions.lua', 'Modules/DataView.lua', 'Modules/Requests.lua'):
        v.execute(text(files, 'ElvUI_GRM', name))
    v.execute('''
    GRM335.Store.Initialize()
    local g=GRM335.Store.GetGuild()
    for i,n in ipairs(GuildNames)do
      local key='icecrown:'..n:lower()
      g.roster[key]={key=key,name=n,fullName=n,realm='Icecrown',level=80,classFile=i==2 and'HUNTER'or'PALADIN',status='member',rosterIndex=i,rankIndex=i==1 and 1 or 2,rankName=i==1 and'Officer'or'Member',online=true,publicNote='',officerNote=''}
    end
    GRM335.Permissions.Refresh(g.roster,{[0]='Guild Master',[1]='Officer',[2]='Member'})
    ''')
    v.execute(text(files, 'ElvUI_GuildDKP', 'Queries.lua'), 'ElvUI_GuildDKP', v.globals().A)
    for addon in order:
        v.execute(text(files, addon, LIBRARY))
        if addon != 'Mortoizes_WhisperHelper':
            v.execute(text(files, addon, 'WhisperProvider.lua'), addon, v.globals().A)
    v.execute("W=LibStub('LibMortoizeWhisper-1.0');W.settings.language='huHU';W.ready=true")
    return v


def mrc_vm(files):
    v = lua51()
    v.execute((HERE / 'IntegrationFixtures/integration_mrc335.lua').read_text('utf-8'))
    v.execute('function UnitBuff()return nil end')
    loaded = set()

    def load_addon(addon):
        if addon in loaded:
            return True
        toc = addon + '/' + addon + '.toc'
        if toc not in files:
            return None, 'MISSING'
        loaded.add(addon)
        for line in files[toc].decode('utf-8-sig').splitlines():
            name = line.strip().replace('\\', '/')
            if name.endswith('.lua') and not name.startswith('#'):
                v.execute(text(files, addon, name))
        return True

    v.globals().LoadAddOn = load_addon
    load_addon('Mortoizes_RaidCooldowns')
    v.execute("M=MortoizesRaidCooldowns;M.frame.scripts.OnEvent(M.frame,'ADDON_LOADED','Mortoizes_RaidCooldowns')")
    return v


def fails_vm(files, catalog=True):
    v = lua51()
    v.execute('function GetTime()return 110 end')
    for name in ('Engine.lua', 'Review.lua', 'Rules.lua') + (('Catalog.lua',) if catalog else ()):
        v.execute(text(files, 'Mortoizes_RaidFails', name))
    v.execute('F=MortoizesRaidFails;assert(F:InitializeStore({}, {}, 100))')
    return v


def cached_profile_vm(files):
    v = whisper_vm(files)
    v.execute((HERE / 'IntegrationFixtures/integration_profiles335.lua').read_text('utf-8'))
    for name in ('Modules/OfficerNote.lua', 'Modules/NoteSemantics.lua', 'Modules/ObservationGate.lua'):
        v.execute(text(files, 'ElvUI_GRM', name))
    v.execute(text(files, 'ElvUI_InspectData', 'Core.lua'))
    v.execute('''I=ElvUI[1].InspectData;I.wanted={}
    Lens={inspect=I,byID={MM={id='MM',class='HUNTER'}}}
    ElvUI[1].GearLens=Lens
    ''')
    v.execute(text(files, 'ElvUI_GearLens', 'CharacterScales.lua'), 'ElvUI_GearLens', v.globals().Lens)
    v.execute(text(files, 'ElvUI_GearLens', 'LegacyScore.lua'), 'ElvUI_GearLens', v.globals().Lens)
    v.execute(text(files, 'ElvUI_GearLens', 'CharacterScore.lua'), 'ElvUI_GearLens', v.globals().Lens)
    v.execute(text(files, 'ElvUI_GRM', 'ElvUI.lua'))
    v.execute('''Modules.GuildRosterManager:Initialize()
    GRM335DB.settings.profileAutoUpdatePublicNote=true
    GRM335DB.settings.guildWritesEnabled=true
    function I:Request()NativeInspectRequests=NativeInspectRequests+1;return false end
    I.preparingMetrics=true
    -- A readable inspect reply is pending until the native inventory witness
    -- and two coherent post-reply reads confirm it. Exercise that producer.
    I:ObserveRequest('target');I:Ready('HunterGUID')
    I.request.inventoryWitness=true;Now=Now+1;I:TryReply()
    Shared=assert(I:GetCharacter('target'));assert(I:IsCaptureVerified(Shared))
    local signature,snapshot=Lens:CharacterScoreSignature(Shared)
    assert(I:SetMetric('target','GearScore',{version=1,value=5800,profile='HUNTER',signature='GearScoreLite-3x04',snapshot=snapshot}))
    assert(I:SetMetric('target','GearLensScore',{version=Lens.characterFormulaVersion,value=4900,profile='MM',signature=signature,snapshot=snapshot,partial=false}))
    function Lens:ContextFromRecord()error('Cached GLS must not be rescored')end
    I.preparingMetrics=nil
    ''')
    return v


def history_vm(files):
    v=lua51()
    v.execute('''Now=1000;Fighting=true;Frames={};Callbacks={}
    function time()return Now end;function GetTime()return Now end
    function GetNumRaidMembers()return 2 end
    function UnitIsConnected()return true end;function UnitIsVisible()return true end
    function UnitAffectingCombat()return Fighting end
    function UnitGUID(unit)return unit=='raid1'and 'A'or'B'end
    function CreateFrame()local f={};function f:RegisterEvent()end;function f:SetScript(k,fn)self[k]=fn end;Frames[#Frames+1]=f;return f end
    DBM={};function DBM:RegisterCallback(event,fn)Callbacks[event]=fn end
    DB={serial=0,active='raid1',revision=0};Raid={id='raid1',name='ICC',size=10,attempts={}}
    A={book={},Text=function(hu,en)return en end,Name=function(n)return n and n:lower()end}
    function A.GetRoster()return {alpha={name='Alpha',unit='raid1'},beta={name='Beta',unit='raid2'}}end
    function A.ObserveRaidHistory()return Raid end;function A.ObservedHistory()return DB end
    function A.LMInstance()return 'ICC','10 NM','raid'end
    function A.CanonicalBoss(_,name)if name=='Lord Marrowgar'then return name end end
    function A.BossFromDeath(raid,name)return A.CanonicalBoss(raid,name)end
    function A.OnLMBossDefeated()return false end
    ''')
    v.execute(text(files,'ElvUI_GuildDKP','EncounterHistory.lua'),'ElvUI_GuildDKP',v.globals().A)
    v.execute('A.InstallHistoryDBM()')
    return v


class ReleaseIntegrationContracts(unittest.TestCase):
    def test_raid_loot_optional_bridge_preserves_plan_and_native_writer_in_both_load_orders(self):
        provider='ElvUI_GuildDKP/RaidLootAPI.lua'in self.files
        consumer='Mortoizes_RaidCooldowns/DKPLootBridge.lua'in self.files
        for before in (False,True):
            with self.subTest(provider_first=before):
                v=mrc_vm(self.files)
                v.execute("""NativeWrites=0;SetLootMethod=function()NativeWrites=NativeWrites+1 end;SetLootThreshold=SetLootMethod
                GetLootMethod=function()return 'group'end;GetLootThreshold=function()return 2 end
                A={book={},settings={},Name=function(n)return tostring(n):lower()end,Copy=function(x)local function c(t)if type(t)~='table'then return t end;local o={};for k,v in pairs(t)do o[k]=c(v)end;return o end;return c(x)end,
                GetRoster=function()return {leader={name='Leader',guid='GUID-L'}}end,LMContextValid=function()return true end,ProfileTick=function()end}
                Raid={id='raid',name='ICC',size=10,protocol=3,active=true,rolesAccepted=true,roles={rl='Leader',lm='Leader',epoch='e'},lm={lootPolicyABI=1,nativeMethod='group',groupDistribution='COLLECT_LM',threshold=2,revision=1}}
                A.Active=function()return Raid end
                Plan={id='p',guild=M:ManagementGuildKey(),raid='ICC',size=10,slots={{characterName='Leader',lootMaster=false},{characterName='Other',lootMaster=true}}}
                """)
                def load_provider():
                    if provider:
                        for f in ('GroupLootPolicy.lua','RaidLootAPI.lua'):
                            v.execute(text(self.files,'ElvUI_GuildDKP',f),'ElvUI_GuildDKP',v.globals().A)
                if before:load_provider()
                if consumer:v.execute(text(self.files,'Mortoizes_RaidCooldowns','DKPLootBridge.lua'))
                if not before:load_provider()
                if provider and consumer:
                    v.execute("local c=assert(M:PremadeLootContext(Plan));assert(c.lm=='Leader'and c.desiredMethod=='group');local run={plan=Plan};M:RefreshPremadeLoot(run);assert(run.lootStatus=='APPLIED'and run.effectiveLM=='Leader');c.lm='X';assert(MortoizeGuildDKPRaidLootAPI.GetContext().lm=='Leader');assert(not Plan.slots[1].lootMaster and Plan.slots[2].lootMaster);MortoizeGuildDKPRaidLootAPI=nil;M:RefreshPremadeLoot(run);assert(not run.effectiveLM and run.lootStatus=='UNAVAILABLE')")
                elif consumer:
                    v.execute("assert(select(2,M:PremadeLootContext(Plan))=='UNAVAILABLE');assert(not Plan.slots[1].lootMaster and Plan.slots[2].lootMaster)")
                else:
                    self.assertTrue(v.eval("type(M.ApplyPremadeRaidRoles)=='function'"))
                    if provider:self.assertEqual(1,v.eval('MortoizeGuildDKPRaidLootAPI.GetCapabilities().context'))
                self.assertEqual(0,v.eval('NativeWrites'))

    files = None
    external = None
    subject = None
    subject_roots = None

    def test_whisper_optional_capabilities_keep_legacy_help_and_deliver_outcome_burst(self):
        v=whisper_vm(self.files)
        v.execute("Legacy={id='legacy',apiVersion=1,status=function()return 'ready'end,help=function(ctx,topic)return {'legacy syntax'}end};assert(W:RegisterProvider(Legacy));assert(W:Preview('legacy','enUS')=='legacy syntax');done=0;W.nextSend=Now+1;for i=1,20 do assert(W:Outcome('User'..string.char(64+i),'CONFIRMED',function(ok)assert(ok);done=done+1 end))end;Drain()")
        self.assertEqual(20,v.eval('done'));self.assertEqual(20,len(v.globals().Sent));self.assertEqual(0,v.eval('NoteWrites'))

    def test_whisper_grm_class_catalogue_and_exact_gs_reach_native_request_owner(self):
        v=whisper_vm(self.files)
        v.execute("assert(W:Catalogue('grm','huHU'):find('Feral Cat',1,true));Event('CHAT_MSG_WHISPER','?grm profile MM, 9999 (Engi, JC)','Hunter');Drain()")
        self.assertEqual('MM, 9999 (Eng, JC)',v.eval('(select(2,next(GRM335.Store.GetGuild().requestsV2))).v.argument'))
        self.assertEqual(0,v.eval('Count(Book.linkRequests)'));self.assertEqual(0,v.eval('NoteWrites'))

    def test_whisper_dkp_notification_waits_for_actual_send_and_survives_queue_burst(self):
        v=whisper_vm(self.files)
        v.execute("W.nextSend=Now+1;requests={};for i=1,20 do local r={whisperNotify='User'..string.char(64+i)};requests[i]=r;A.WhisperMainOutcome(r,true);assert(not r.whisperNotified)end;Drain();for _,r in ipairs(requests)do assert(r.whisperNotified)end")
        self.assertEqual(20,len(v.globals().Sent));self.assertEqual(0,v.eval('NoteWrites'))

    def test_whisper_mrc_conditions_remain_read_only_while_invites_are_stopped(self):
        v=whisper_vm(self.files)
        self.assertIn('Premade',v.eval("W:Catalogue('invite','huHU')"))
        self.assertFalse(v.eval('MortoizesRaidCooldowns.autoInviteEnabled'));self.assertEqual(0,v.eval('Invites or 0'));self.assertEqual(0,len(v.globals().Sent))

    def test_whisper_helper_invalidates_changed_native_cell_keyword(self):
        v=whisper_vm(self.files)
        v.execute("MortoizesWhisperHelper={W=W};Metadata={Cell='current'};function IsAddOnLoaded()return true end;function UnitInRaid()return true end;CellDB={spellRequest={enabled=true,responseType='whisper',spells={{spellId=10060,keywords='old-word'}}}}")
        v.execute(text(self.files,'Mortoizes_WhisperHelper','External.lua'))
        v.execute("W.nextSend=Now+1;Event('CHAT_MSG_WHISPER','?help cell','Hunter');CellDB.spellRequest.spells[1].keywords='new-word';Drain()")
        self.assertFalse(any('old-word' in row.text for row in v.globals().Sent.values()))
        v.execute("Event('CHAT_MSG_WHISPER','?help cell','Hunter');Drain()")
        self.assertTrue(any('new-word' in row.text for row in v.globals().Sent.values()))

    def test_guilddkp_optional_iterator_decoder_missing_and_returning_provider_preserves_state(self):
        import os,tempfile
        from unittest.mock import patch
        import profile_fixture
        from serializer_iterator_fixture import candidate_text
        from test_cooperative_decode import SETUP
        with tempfile.TemporaryDirectory(prefix='gdkp-iterator-installer-')as tmp:
            root=Path(tmp);source=root/'ElvUI_GuildDKP'
            for name,data in self.files.items():
                if name.startswith('ElvUI_GuildDKP/'):
                    dest=root/name
                    if not dest.resolve().is_relative_to(root.resolve()):raise AssertionError('Installer escapes fixture')
                    dest.parent.mkdir(parents=True,exist_ok=True);dest.write_bytes(data)
            peer=root/'iterator_peer.lua';peer.write_text(candidate_text(),'utf-8')
            for present in (False,True):
                with self.subTest(iterator_provider=present):
                    env={'GDKP_TEST_SOURCE':str(source)}
                    env['GDKP_TEST_SERIALIZER_SOURCE']=str(peer if present else profile_fixture.h.ACE/'AceSerializer-3.0/AceSerializer-3.0.lua')
                    with patch.dict(os.environ,env):
                        v=profile_fixture.client('Reader');v.execute(SETUP)
                    v.globals().Present=present
                    v.execute('''local p=Payload(string.rep(' ',10000));Fragments(p);Tick()
                      if Present then assert(#A.book.loot==0 and A.CommDecodeDiagnostics.active==1);Drain()
                      else assert(#A.book.loot==1 and A.CommDecodeDiagnostics.started==0)end
                      assert(#A.book.loot==1 and A.CommDecodeDiagnostics.active==0 and #A.book.events==0 and not NoteWrites)
                      if Present then
                       local function packet(n)return A.serializer:Serialize('HISTORY',{after=n-1,cursor=n,rows={{id='row'..n,seq=n,item=50363,character='Reader',cost=1,reason=string.rep(' ',10000)}}})end
                       A.serializer.iteratorDeserializeVersion=nil;Fragments(packet(2));Tick()
                       assert(#A.book.loot==2 and A.CommDecodeDiagnostics.started==1)
                       A.serializer.iteratorDeserializeVersion=1;Fragments(packet(3));Drain()
                       assert(#A.book.loot==3 and A.CommDecodeDiagnostics.decoded==2 and A.CommDecodeDiagnostics.active==0)
                      end''')

    def test_guilddkp_confirmed_kill_ignores_residual_combat_and_allows_explicit_new_pull(self):
        v=history_vm(self.files)
        v.execute("A.StartObservedBoss('Lord Marrowgar','DBM_Pull');A.EndObservedBoss('Lord Marrowgar','KILL','DBM_Kill');Now=Now+1;Frames[1].OnEvent(Frames[1],'COMBAT_LOG_EVENT_UNFILTERED',Now,'SPELL_AURA_APPLIED','Boss','Lord Marrowgar',0,'A','Alpha',0)")
        self.assertEqual(1,v.eval('#Raid.attempts'))
        self.assertIsNone(v.eval('A.CurrentObservedBoss()'))
        v.execute("Now=Now+120;A.StartObservedBoss('Lord Marrowgar','COMBAT_LOG')")
        self.assertEqual(1,v.eval('#Raid.attempts'))
        v.execute("A.StartObservedBoss('Lord Marrowgar','DBM_Pull')")
        self.assertEqual(2,v.eval('#Raid.attempts'))
        self.assertTrue(v.eval('A.CurrentObservedBoss().dbm'))

    def test_guilddkp_quiet_fallback_records_unknown_end_instead_of_confirmed_wipe(self):
        v=history_vm(self.files)
        v.execute("A.StartObservedBoss('Lord Marrowgar','COMBAT_LOG');Fighting=false;A.ObservedBossTick();Now=Now+10;A.ObservedBossTick()")
        self.assertEqual(('INTERRUPTED','RAID_COMBAT_ENDED'),v.eval('Raid.attempts[1].result,Raid.attempts[1].endSource'))
        v.execute("A.StartObservedBoss('Lord Marrowgar','DBM_Pull');Callbacks.DBM_Wipe(nil,{localization={general={name='Lord Marrowgar'}}})")
        self.assertEqual('WIPE',v.eval('Raid.attempts[2].result'))

    def test_installer_storage_owners_and_dependencies_match_architecture(self):
        architecture = json.loads((HERE / 'integration-architecture.json').read_text('utf-8'))
        products = architecture['products'] if self.subject is None else {self.subject: architecture['products'][self.subject]}
        actual_roots = set(self.subject_roots) if self.subject is not None else {name.split('/')[0] for name in self.files if name.lower().endswith('.toc') and name.count('/') == 1}
        expected_roots = {root for product in products.values() for root in product['roots']}
        self.assertEqual(expected_roots, actual_roots, 'New or removed addon roots require an architecture decision')
        for product in products.values():
            for root, expected in product['roots'].items():
                with self.subTest(root=root):
                    toc = text(self.files, root, root + '.toc')
                    metadata = {m[1].lower(): m[2].strip() for m in re.finditer(r'^##\s*([^:]+):\s*(.*)$', toc, re.M)}
                    split = lambda value: sorted(set(re.split(r'[,\s]+', value.strip())) - {''})
                    observed = {
                        'dependencies': split(metadata.get('dependencies', metadata.get('requireddeps', metadata.get('deps', '')))),
                        'optional_dependencies': split(metadata.get('optionaldeps', '')),
                        'account_saved_variables': split(metadata.get('savedvariables', '')),
                        'character_saved_variables': split(metadata.get('savedvariablespercharacter', '')),
                    }
                    self.assertEqual(expected, observed, 'Storage scope or dependency ownership drift')

    def test_embedded_whisper_works_without_optional_helper_addon(self):
        v = whisper_vm(self.files, WHISPER[:-1])
        v.execute("Event('CHAT_MSG_WHISPER','?grm profile MM, 5.8k (Eng, JC)','Hunter');Drain()")
        self.assertEqual(1, v.eval('Count(GRM335.Store.GetGuild().requestsV2)'))
        self.assertEqual('profile', v.eval('(select(2,next(GRM335.Store.GetGuild().requestsV2))).v.kind'))
        self.assertEqual(1, len(v.globals().Sent))
        self.assertEqual('Hunter', v.globals().Sent[1].target)
        self.assertEqual(0, v.eval('NoteWrites'))

    def test_missing_grm_provider_does_not_redirect_profile_requests_to_dkp(self):
        v = whisper_vm(self.files, tuple(n for n in WHISPER if n != 'ElvUI_GRM'))
        self.assertNotIn('grm', set(v.globals().W.providers.keys()))
        v.execute("Event('CHAT_MSG_WHISPER','?grm profile MM, 5.8k (Eng, JC)','Hunter');Drain()")
        self.assertEqual(0, v.eval('Count(GRM335.Store.GetGuild().requestsV2)'))
        self.assertEqual(0, v.eval('Count(Book.linkRequests)'))
        self.assertEqual(0, v.eval('NoteWrites'))
        self.assertEqual(1, len(v.globals().Sent))
        self.assertEqual('Hunter', v.globals().Sent[1].target)
        self.assertIn('GRM', v.globals().Sent[1].text)

    def test_mrc_keeps_local_encounter_when_optional_raidfails_is_missing(self):
        v = mrc_vm(self.files)
        v.execute("MortoizesRaidFails=nil;assert(M:BeginAutomatic('Festergut',4,100,epoch));Before=M.active")
        self.assertIsNone(v.eval('M:RegisterFailsSource()'))
        self.assertFalse(v.eval('M:PublishFailsV2({}, {})'))
        self.assertTrue(v.eval("M.active==Before and M.active.boss=='Festergut'"))

    def test_mrc_private_paladin_adapter_yields_to_native_pallypower(self):
        v = mrc_vm(self.files)
        v.execute('PallyPower=nil;Private=M:PaladinContext()')
        self.assertIsNone(v.eval('PallyPower'))
        self.assertEqual('PLPWR', v.eval('Private.commPrefix'))
        v.execute('PallyPower={native=true};Selected=M:PaladinContext()')
        self.assertTrue(v.eval('Selected==PallyPower and Selected~=Private'))

    def test_shared_gear_metrics_reach_grm_and_public_note_without_another_inspect(self):
        v = cached_profile_vm(self.files)
        v.execute("function GetTalentTabInfo()error('Foreign native talent read')end;function GetTalentInfo()error('Foreign native talent read')end")
        self.assertEqual(4900, v.eval("I:GetMetric('target','GearLensScore').value"))
        self.assertEqual(5800, v.eval("I:GetMetric('target','GearScore').value"))
        self.assertIsNone(v.eval('GRM335.Profile.pendingInspect'))
        v.execute("I:Emit('UPDATE','HunterGUID');Advance(11);I:Emit('UPDATE','HunterGUID');for i=1,20 do Advance(0.1)end")
        self.assertEqual(0, v.eval('NativeInspectRequests'), 'Shared metric intake must not enqueue another inspect')
        self.assertEqual([], list(v.globals().InspectErrors.values()))
        profile = v.eval("GRM335.Profile.GetProfile('icecrown:hunter')")
        self.assertIsNotNone(profile, 'A complete shared guild observation was not consumed by GRM')
        self.assertEqual('MM', profile.spec)
        self.assertEqual(5800, profile.gearScore)
        self.assertEqual(4900, profile.gearLensScore)
        self.assertEqual(1, v.eval('NoteWrites'))
        self.assertEqual((2, 'MM, 5.8k'), (v.globals().NoteRows[1].index, v.globals().NoteRows[1].note))

    def test_shared_metrics_remain_distinct_and_snapshot_bound_for_consumers(self):
        v=cached_profile_vm(self.files)
        self.assertEqual((5800,4900),v.eval("I:GetMetric('target','GearScore').value,I:GetMetric('target','GearLensScore').value"))
        v.execute("Shared.ranks=Shared.ranks..';1:10:4:1;' ")
        self.assertIsNone(v.eval("I:GetMetric('target','GearScore')"))
        self.assertIsNone(v.eval("I:GetMetric('target','GearLensScore')"))

    def test_grm_shared_intake_rejects_stale_incomplete_and_wrong_guid_snapshots(self):
        for mutation in ["Shared.stamp=Shared.stamp-31", "Shared.gearComplete=false", "Shared.guid='OtherGUID'", "Shared.ranks=';1:1:1:5;'", "GRM335DB.settings.profileCaptureEnabled=false"]:
            with self.subTest(mutation=mutation):
                v=cached_profile_vm(self.files)
                v.execute(mutation+";I:Emit('UPDATE','HunterGUID');Advance(11)")
                self.assertIsNone(v.eval("GRM335.Profile.GetProfile('icecrown:hunter')"))
                self.assertEqual((0,0),v.eval('NativeInspectRequests,NoteWrites'))
                self.assertEqual([],list(v.globals().InspectErrors.values()))

    def test_grm_shared_intake_never_writes_in_combat_or_without_optin(self):
        for setting in ["function InCombatLockdown()return true end", "GRM335DB.settings.profileAutoUpdatePublicNote=false", "GRM335DB.settings.guildWritesEnabled=false", "NativeEditor=false"]:
            with self.subTest(setting=setting):
                v=cached_profile_vm(self.files)
                v.execute(setting+";I:Emit('UPDATE','HunterGUID');Advance(11);I:Emit('UPDATE','HunterGUID');for i=1,20 do Advance(.1)end")
                self.assertEqual((0,0),v.eval('NativeInspectRequests,NoteWrites'))
                self.assertEqual([],list(v.globals().InspectErrors.values()))

    def test_grm_shared_observation_rejects_foreign_guild_and_realm_units(self):
        for mutation in ["local native=GetGuildInfo;function GetGuildInfo(unit)if unit=='target'then return 'Other Guild'end;return native(unit)end",
                         "local native=UnitName;function UnitName(unit)local name=native(unit);if unit=='target'then return name,'ForeignRealm'end;return name end"]:
            with self.subTest(mutation=mutation):
                v=cached_profile_vm(self.files)
                v.execute(mutation+";I:Emit('UPDATE','HunterGUID');Advance(11)")
                self.assertIsNone(v.eval("GRM335.Profile.GetProfile('icecrown:hunter')"))
                self.assertEqual((0,0),v.eval('NativeInspectRequests,NoteWrites'))
                self.assertEqual([],list(v.globals().InspectErrors.values()))

    def test_grm_shared_intake_upgrades_legacy_signature_and_keeps_inactive_build(self):
        v=cached_profile_vm(self.files)
        v.execute("""local gear=GRM335.ObservationGate.ReadGear('target')
        GRM335.Profile.CommitObservation('icecrown:hunter',{classFile='HUNTER',spec='MM',gearScore=5700,
          activeTalentGroup=1,talentGroupCount=2,gearFingerprint=gear.fingerprint,talentFingerprint='1:1:0;legacy',
          offSpec='SV',offGearScore=4800,offTalentFingerprint='inactive-preserved'},'fixture')
        I:Emit('UPDATE','HunterGUID');Advance(11);I:Emit('UPDATE','HunterGUID');for i=1,20 do Advance(.1)end""")
        profile=v.eval("GRM335.Profile.GetProfile('icecrown:hunter')")
        self.assertEqual((5800,'SV',4800,'inactive-preserved'),(profile.gearScore,profile.offSpec,profile.offGearScore,profile.offTalentFingerprint))
        self.assertTrue(profile.talentFingerprint.startswith('shared1:'))
        self.assertEqual(0,v.eval('NativeInspectRequests'))
        self.assertEqual([],list(v.globals().InspectErrors.values()))

    def test_grm_shared_active_second_build_keeps_first_build_score_association(self):
        v=cached_profile_vm(self.files)
        v.execute("""GRM335.Profile.CommitObservation('icecrown:hunter',{classFile='HUNTER',spec='BM',gearScore=5700,
          activeTalentGroup=1,talentGroupCount=2,gearFingerprint='previous-gear',talentFingerprint='previous-talent'},'fixture')
        I.preparingMetrics=true;Shared.activeGroup=2
        local signature,snapshot=Lens:CharacterScoreSignature(Shared)
        assert(I:SetMetric('target','GearScore',{version=1,value=5800,profile='HUNTER',signature='GearScoreLite-3x04',snapshot=snapshot}))
        assert(I:SetMetric('target','GearLensScore',{version=Lens.characterFormulaVersion,value=4900,profile='MM',signature=signature,snapshot=snapshot}))
        I.preparingMetrics=nil;I:Emit('UPDATE','HunterGUID');Advance(11);I:Emit('UPDATE','HunterGUID');for i=1,20 do Advance(.1)end""")
        profile=v.eval("GRM335.Profile.GetProfile('icecrown:hunter')")
        self.assertEqual(('BM',5700,'MM',5800,4900),(profile.spec,profile.gearScore,profile.offSpec,profile.offGearScore,profile.offGearLensScore))
        self.assertEqual((0,2),v.eval('NativeInspectRequests,GRM335.Profile.GetProfile("icecrown:hunter").activeTalentGroup'))
        self.assertEqual([],list(v.globals().InspectErrors.values()))

    def test_whisper_provider_failure_is_reported_as_error_and_recovers(self):
        v=whisper_vm(self.files)
        v.execute("SavedStatus=W.providers.grm.status;W.providers.grm.status=function()error('provider failed')end;Event('CHAT_MSG_WHISPER','?grm profile MM, 5.8k (Eng, JC)','Hunter');Drain()")
        self.assertEqual('PROVIDER_STATUS',v.eval('W.errors.grm'))
        self.assertEqual(0,v.eval('Count(GRM335.Store.GetGuild().requestsV2)'))
        self.assertIn('provider',v.globals().Sent[1].text)
        self.assertNotIn('nem elérhető',v.globals().Sent[1].text)
        v.execute("W.providers.grm.status=SavedStatus;Advance(6);Event('CHAT_MSG_WHISPER','?grm profile MM, 5.8k (Eng, JC)','Hunter');Drain()")
        self.assertIsNone(v.eval('W.errors.grm'))
        self.assertEqual(1,v.eval('Count(GRM335.Store.GetGuild().requestsV2)'))
        self.assertEqual(0,v.eval('NoteWrites'))

    def test_grm_whisper_distinguishes_roster_pending_from_missing_rights(self):
        v=whisper_vm(self.files)
        v.execute("GRM335.Permissions.ready=false;Event('CHAT_MSG_WHISPER','?grm profile MM, 5.8k (Eng, JC)','Hunter');Drain()")
        self.assertIn('guildn',v.globals().Sent[1].text)
        self.assertNotIn('nem elérhető',v.globals().Sent[1].text)
        v.execute("GRM335.Permissions.ready=true;NativeEditor=false;Advance(6);Event('CHAT_MSG_WHISPER','?grm profile MM, 5.8k (Eng, JC)','Hunter');Drain()")
        self.assertIn('note-',v.globals().Sent[2].text)
        self.assertEqual(0,v.eval('Count(GRM335.Store.GetGuild().requestsV2)'))

    def test_external_whisper_help_checks_capabilities_instead_of_release_labels(self):
        v=whisper_vm(self.files)
        v.execute("MortoizesWhisperHelper={W=W};Metadata={['DBM-Core']='99-independent',Cell='another-release'};function IsAddOnLoaded()return true end;DBM={Options={AutoRespond=true},CHAT_MSG_WHISPER=function()end};CellDB={spellRequest={enabled=true,responseType='whisper'}}")
        v.execute(text(self.files,'Mortoizes_WhisperHelper','External.lua'))
        self.assertEqual(('ready','ready'),v.eval("W.providers.dbm.status(),W.providers.cell.status()"))
        v.execute('DBM.CHAT_MSG_WHISPER=nil;CellDB.spellRequest=nil')
        self.assertEqual(('unknown','unknown'),v.eval("(W.providers.dbm.status()),(W.providers.cell.status())"))

    def test_raidfails_pack_abi_rejects_future_payload_but_accepts_independent_release_label(self):
        v=fails_vm(self.files)
        name=next(n for n in self.files if re.fullmatch(r'Mortoizes_RaidFails_[^/]+/Raid.lua',n))
        v.execute('SavedRegister=F.RegisterRaidPack;function F:RegisterRaidPack(k,version,data)Captured={key=k,data=data};return SavedRegister(self,k,"independent-release",data)end')
        v.execute(self.files[name].decode('utf-8-sig'))
        self.assertTrue(v.eval('F.raidPacks[Captured.key]~=nil'))
        v.execute('F.raidPacks[Captured.key]=nil;Captured.data.apiVersion=999')
        self.assertIsNone(v.eval('F:RegisterRaidPack(Captured.key,"same-as-core",Captured.data)')[0])
        self.assertIsNone(v.eval('F.raidPacks[Captured.key]'))

    def test_installer_whisper_copies_share_one_registry_in_every_load_order(self):
        for order in itertools.permutations(WHISPER):
            with self.subTest(order=','.join(order)):
                v = whisper_vm(self.files, order)
                self.assertEqual({'dkp', 'grm', 'invite'}, set(v.globals().W.providers.keys()))
                self.assertEqual(1, v.eval("(function()local n=0;for _,f in ipairs(Frames)do if f.events.CHAT_MSG_WHISPER then n=n+1 end end;return n end)()"))
                self.assertTrue(v.eval('GRM335.Whisper==W and A.whisper==W and MortoizesRaidCooldowns.whisper==W'))

    def test_grm_profile_whisper_creates_one_request_without_dkp_or_native_note_writes(self):
        v = whisper_vm(self.files)
        v.execute("Event('CHAT_MSG_WHISPER','?grm profile MM, 5.8k (Eng, JC)','Hunter');Drain()")
        self.assertEqual(1, v.eval('Count(GRM335.Store.GetGuild().requestsV2)'))
        self.assertEqual(0, v.eval('Count(Book.linkRequests)'))
        self.assertEqual('profile', v.eval('(select(2,next(GRM335.Store.GetGuild().requestsV2))).v.kind'))
        self.assertEqual('MM, 5.8k (Eng, JC)', v.eval('(select(2,next(GRM335.Store.GetGuild().requestsV2))).v.argument'))
        self.assertEqual(('Hunter', 'Officer', 'pending', False), v.eval("(function()local x=select(2,next(GRM335.Store.GetGuild().requestsV2)).v;return x.sender,x.owner,x.status,x.external end)()"))
        self.assertEqual(1, len(v.globals().Sent))
        self.assertEqual(('Hunter', 'WHISPER', '[Mortoize] A kérelmed beérkezett, officer jóváhagyására vár.'), (v.globals().Sent[1].target, v.globals().Sent[1].channel, v.globals().Sent[1].text))
        self.assertIsNone(v.globals().W.errors.grm)
        self.assertFalse(v.eval('GRM335DB.settings.guildWritesEnabled'))
        self.assertEqual(0, v.eval('NoteWrites'))

    def test_grm_readonly_receiver_rejects_profile_and_recovers_after_native_rights_return(self):
        v = whisper_vm(self.files)
        v.execute("NativeEditor=false;Event('CHAT_MSG_WHISPER','?grm profile MM, 5.8k (Eng, JC)','Hunter');Drain()")
        self.assertEqual(0, v.eval('Count(GRM335.Store.GetGuild().requestsV2)'))
        self.assertEqual('restricted', v.eval('W:Status(W.providers.grm,W:Context("Hunter"))')[0])
        v.execute("NativeEditor=true;Advance(6);Event('CHAT_MSG_WHISPER','?grm profile MM, 5.8k (Eng, JC)','Hunter');Drain()")
        self.assertEqual(1, v.eval('Count(GRM335.Store.GetGuild().requestsV2)'))

    def test_grm_pending_roster_cannot_write_and_fresh_roster_restores_profile_requests(self):
        v = whisper_vm(self.files)
        v.execute("GRM335.Permissions.ready=false;Event('CHAT_MSG_WHISPER','?grm profile MM, 5.8k (Eng, JC)','Hunter');Drain()")
        self.assertEqual(0, v.eval('Count(GRM335.Store.GetGuild().requestsV2)'))
        v.execute("GRM335.Permissions.ready=true;Advance(6);Event('CHAT_MSG_WHISPER','?grm profile MM, 5.8k (Eng, JC)','Hunter');Drain()")
        self.assertEqual(1, v.eval('Count(GRM335.Store.GetGuild().requestsV2)'))

    def test_ready_check_opens_required_response_window_with_legacy_auto_ready_disabled(self):
        v = mrc_vm(self.files)
        v.execute("M.db.raidTools.autoReady=false;M:CloseReadyBuffs();M.frame.scripts.OnEvent(M.frame,'READY_CHECK','Alpha',30)")
        self.assertTrue(v.eval('M.readyBuffFrame:IsShown()'), 'Ready Check response window is required even with a legacy autoReady=false setting')
        self.assertEqual('READY', v.eval('M.readyBuffReason'))

    def test_ready_check_keeps_initiator_and_player_responses_until_explicit_close(self):
        v = mrc_vm(self.files)
        v.execute("M.db.raidTools.autoReady=true;M.frame.scripts.OnEvent(M.frame,'READY_CHECK','Alpha',30);M.frame.scripts.OnEvent(M.frame,'READY_CHECK_CONFIRM','raid2',false)")
        self.assertTrue(v.eval('M.readyBuffFrame:IsShown()'))
        self.assertEqual('+', v.eval("M.readyResponses.A"))
        self.assertEqual('!', v.eval("M.readyResponses.B"))
        v.execute('M:CloseReadyBuffs()')
        self.assertFalse(v.eval('M.readyBuffFrame:IsShown()'))
        self.assertIsNone(v.eval('M.readyResponses'))

    def test_all_nine_raidfails_installer_modules_register_and_allow_encounter_start(self):
        v = fails_vm(self.files)
        modules = sorted(n for n in self.files if re.fullmatch(r'Mortoizes_RaidFails_[^/]+/Raid.lua', n))
        self.assertEqual(9, len(modules))
        failures = []
        for name in modules:
            v.execute(self.files[name].decode('utf-8-sig'))
        for key in v.globals().F.raidModules.keys():
            if not v.globals().F.raidPacks[key]:
                failures.append(key + ': ' + str(v.globals().F.raidModuleErrors[key]))
        self.assertEqual([], failures)
        v.execute("assert(F:Start({boss='LordMarrowgar',name='Lord Marrowgar',mode=1,epoch=1000,observer='observer',roster={}},100))")
        self.assertEqual('LordMarrowgar', v.globals().F.db.current.boss)
        self.assertEqual(1, v.globals().F.db.serial)

    def test_mrc_assignment_reaches_raidfails_with_the_same_pull_player_and_revision(self):
        v = fails_vm(self.files, catalog=False)
        v.execute('''
        assert(F:Start({boss='IntegrationBoss',name='Integration boss',mode=1,epoch=1000,observer='A',roster={A='Alpha',B='Beta'}},100))
        MortoizesRaidCooldowns={version='integration',active={revision=3},epoch=1000,roster={A={name='Alpha'},B={name='Beta'}},warningNames={DG='Divine Guardian'}}
        local M=MortoizesRaidCooldowns
        function M:Resolve(value)return value end
        function M:FamilyName(value)return value end
        function M:TaskInstruction()return 'Use Divine Guardian'end
        ''')
        v.execute(text(self.files, 'Mortoizes_RaidCooldowns', 'FailsBridge.lua'))
        v.execute('''local M=MortoizesRaidCooldowns
        Snapshot=F:GetEncounterSnapshot()
        Task={id='assignment1',family='DG',primary='A',target='raid',due=101,window=5,finished=106,result='UNKNOWN',reason='NOT_OBSERVED',resultRevision=2,evidence={}}
        M:PublishFailsV2(Task,Snapshot)
        ''')
        self.assertTrue(v.eval('Task.exported'), str(v.eval('Task.exportError')))
        self.assertEqual(1, len(v.globals().F.db.current.incidents))
        incident = v.globals().F.db.current.incidents[1]
        self.assertEqual('UNKNOWN', incident.externalResult)
        self.assertEqual(2, incident.externalRevision)
        self.assertTrue(incident.contextOnly)
        self.assertEqual('Alpha', incident.affected.A)
        self.assertEqual('MRC', incident.sourceId)
        self.assertEqual('A', incident.assignment.expectedCasterGUID)
        self.assertEqual('Divine Guardian', incident.assignment.spellName)
        self.assertEqual(v.globals().Snapshot.pullId, v.globals().F.db.current.id)
        v.execute("Task.result='SUCCESS';Task.resultRevision=3;MortoizesRaidCooldowns:PublishFailsV2(Task,Snapshot)")
        self.assertTrue(v.eval('Task.exported'))
        self.assertEqual(1, len(v.globals().F.db.current.incidents))
        self.assertEqual(3, incident.externalRevision)
        self.assertTrue(incident.retracted)
        v.execute("Task.result='UNKNOWN';Task.resultRevision=2;MortoizesRaidCooldowns:PublishFailsV2(Task,Snapshot)")
        self.assertFalse(v.eval('Task.exported'))
        self.assertEqual(3, incident.externalRevision)
        self.assertTrue(incident.retracted)

    def test_cell_accepts_fractional_dbm_pull_without_violating_integer_ticker_contract(self):
        from lupa.lua51 import LuaError
        compatibility = self.external['Cell/Compatibility.lua'].decode('utf-8-sig')
        ready = self.external['Cell/Utilities/ReadyAndPull.lua'].decode('utf-8-sig')
        validator = re.search(r'local function ValidateIterations\(iterations\).*?\n\s*end\s*\n\s*end', compatibility, re.S)
        self.assertIsNotNone(validator, 'Pinned Cell timer contract is not recognized')
        start = ready.index('local function Start(sec, sendToChat)')
        end = ready.index('local function Stop()', start)
        v = lua51()
        v.execute('''floor=math.floor;F={C_Timer={}};Texts={};pullBtn={SetMaxValue=function()end,Start=function()end,SetText=function(_,value)Texts[#Texts+1]=value end};L={['Go!']='Go',['Pull']='Pull'};Submitted={}
        ''')
        v.execute(validator[0] + '''
        function F.C_Timer.NewTicker(duration,callback,iterations)
          ValidateIterations(iterations);Submitted[#Submitted+1]=iterations;Tick=callback
          return {Cancel=function()end}
        end
        ''' + ready[start:end] + '\nRunPull=Start')
        for seconds in (28.66, 28.72, 28.64, 28.7, .001, 1, 1.001, 30):
            with self.subTest(seconds=seconds):
                try:
                    v.globals().RunPull(seconds)
                except LuaError as error:
                    self.fail('Cell rejected a valid fractional DBM pull: ' + str(error))
                iterations = v.globals().Submitted[len(v.globals().Submitted)]
                self.assertEqual(int(iterations), iterations)
                self.assertGreater(iterations, 0)
                self.assertEqual(math.ceil(seconds)+1,iterations)
                v.execute('Texts={};for i=1,Submitted[#Submitted]do Tick()end')
                self.assertIn('Go', list(v.globals().Texts.values()))
                self.assertEqual('Pull', v.globals().Texts[len(v.globals().Texts)])


REQUIRED_TESTS = tuple(sorted(n for n in vars(ReleaseIntegrationContracts) if n.startswith('test_')))

ARCHITECTURE_TEST = 'test_installer_storage_owners_and_dependencies_match_architecture'
SHARED_TEST = 'test_shared_gear_metrics_reach_grm_and_public_note_without_another_inspect'


def contract_subjects(name):
    if name=='test_raid_loot_optional_bridge_preserves_plan_and_native_writer_in_both_load_orders':
        return {'ElvUI_GuildDKP','Mortoizes_RaidCooldowns'}
    whisper_extensions={
        'test_whisper_optional_capabilities_keep_legacy_help_and_deliver_outcome_burst':set(WHISPER),
        'test_whisper_grm_class_catalogue_and_exact_gs_reach_native_request_owner':{'ElvUI_GRM'},
        'test_whisper_dkp_notification_waits_for_actual_send_and_survives_queue_burst':{'ElvUI_GuildDKP'},
        'test_whisper_mrc_conditions_remain_read_only_while_invites_are_stopped':{'Mortoizes_RaidCooldowns'},
        'test_whisper_helper_invalidates_changed_native_cell_keyword':{'Mortoizes_WhisperHelper'},
    }
    if name in whisper_extensions:return whisper_extensions[name]
    if name == ARCHITECTURE_TEST:
        return set(json.loads((HERE / 'integration-architecture.json').read_text('utf-8'))['products'])
    if name.startswith('test_cell_'):
        return set()  # External Cell regression belongs to the complete audit, not unrelated own releases.
    if name == SHARED_TEST or name.startswith('test_grm_shared_'):
        return {'ElvUI_GRM'}
    if name.startswith('test_guilddkp_'):
        return {'ElvUI_GuildDKP'}
    if name == 'test_grm_whisper_distinguishes_roster_pending_from_missing_rights':
        return {'ElvUI_GRM'}
    if name == 'test_shared_metrics_remain_distinct_and_snapshot_bound_for_consumers':
        return {'ElvUI_InspectData','ElvUI_GearLens','ElvUI_GRM'}
    if name.startswith('test_ready_') or name.startswith('test_mrc_'):
        return {'Mortoizes_RaidCooldowns','Mortoizes_RaidFails'} if 'reaches_raidfails' in name else {'Mortoizes_RaidCooldowns'}
    if 'raidfails' in name:
        return {'Mortoizes_RaidFails'}
    if name == 'test_external_whisper_help_checks_capabilities_instead_of_release_labels':
        return {'Mortoizes_WhisperHelper'}
    if name in {
        'test_installer_whisper_copies_share_one_registry_in_every_load_order',
        'test_grm_profile_whisper_creates_one_request_without_dkp_or_native_note_writes',
        'test_grm_readonly_receiver_rejects_profile_and_recovers_after_native_rights_return',
        'test_grm_pending_roster_cannot_write_and_fresh_roster_restores_profile_requests',
        'test_embedded_whisper_works_without_optional_helper_addon',
        'test_missing_grm_provider_does_not_redirect_profile_requests_to_dkp',
        'test_whisper_provider_failure_is_reported_as_error_and_recovers',
    }:
        return set(WHISPER)
    raise ValueError('Integration contract ownership is not registered: '+name)


def contract_names(subject=None):
    if subject is None:
        return REQUIRED_TESTS
    products=json.loads((HERE / 'integration-architecture.json').read_text('utf-8'))['products']
    if subject not in products:
        raise ValueError('Unknown integration candidate addon')
    return tuple(n for n in REQUIRED_TESTS if subject in contract_subjects(n))


def input_products(subject=None):
    products=set(json.loads((HERE / 'integration-architecture.json').read_text('utf-8'))['products'])
    if subject is None:
        return products
    needed={subject}
    for name in contract_names(subject):
        if name=='test_raid_loot_optional_bridge_preserves_plan_and_native_writer_in_both_load_orders':
            needed.update({'ElvUI_GuildDKP','Mortoizes_RaidCooldowns'});continue
        if name == ARCHITECTURE_TEST:
            continue
        if name.startswith('test_guilddkp_'):
            needed.add('ElvUI_GuildDKP')
        elif name.startswith('test_ready_') or name.startswith('test_mrc_private_') or name.startswith('test_mrc_keeps_'):
            needed.add('Mortoizes_RaidCooldowns')
        elif 'reaches_raidfails' in name:
            needed.update({'Mortoizes_RaidCooldowns','Mortoizes_RaidFails'})
        elif 'raidfails' in name:
            needed.add('Mortoizes_RaidFails')
        else:
            needed.update(WHISPER)
            if name == SHARED_TEST or name.startswith('test_grm_shared_') or name.startswith('test_shared_metrics_'):
                needed.update({'ElvUI_GearLens','ElvUI_InspectData'})
    return needed


def external_names(subject=None):
    return {'Cell/Compatibility.lua','Cell/Utilities/ReadyAndPull.lua'} if any(n.startswith('test_cell_') for n in contract_names(subject)) else set()


def suite(files, external, subject=None, subject_roots=None):
    bound = type('CandidateIntegrationContracts', (ReleaseIntegrationContracts,), {'files': files, 'external': external, 'subject': subject, 'subject_roots': subject_roots})
    return unittest.TestSuite(bound(name) for name in contract_names(subject))
