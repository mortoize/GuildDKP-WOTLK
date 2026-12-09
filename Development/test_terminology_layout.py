"""Reviewed HU terminology and bounded, addon-owned button captions (Lua 5.1)."""
import unittest
from test_localization import runtime

CASES = [(' DKP\nTank / healer bonus: ', ' DKP\nTank / healer bónusz: '), (' DKP. Click again to attest that the item was physically delivered.', ' DKP. Újabb kattintással igazolod, hogy az itemet valóban átadtad.'), (' item routing', ' itemek útvonala'), ('< Loot', '< Loot'), ('A live raid requires the designated RL with Officer Note write access.', 'Éles raidhez a kijelölt RL és Officer Note írásjog szükséges.'), ('Automatic bidding for this item', 'Automatikus licit erre az itemre'), ('The LM must classify the original Normal/Heroic item mode.', 'Az LM válassza ki az item eredeti Normal/Heroic módját.'), ('Bind on Equip items dropped in raids', 'Raidből eső Bind on Equip itemek'), ('Choose a GearLens OS profile for your own class, or NONE.', 'Válassz a saját classodhoz tartozó GearLens OS-profilt vagy NONE értéket.'), ('Choose an item, GLS profile or upgrade reservation instead of the retired category rule.', 'Válassz konkrét itemet, GLS-profilt vagy upgrade-foglalást a megszűnt kategóriaszabály helyett.'), ('One row per item. MS and OS: MIN / MAX / STEP. Checkbox: automatic bidding; Edit: rule for that spec.', 'Egy sor = egy item. MS és OS: MIN / MAX / STEP. Jelölőnégyzet: automatikus licit; Szerk.: az adott spec szabálya.'), ('Equipment shows only GLS upgrades not already owned. Loot type can separately include tokens, blood, materials and other raid loot without GLS, including repeated copies. All 10/25 NM/HC loot is combined. Choose an item, then MAX, then Save. MIN/STEP defaults to 10/10; apply the recommendation with its separate button.', 'Felszerelésnél csak a még nem birtokolt GLS upgrade-ek. A Loot típusa választóban külön token, vér, alapanyag és más raidloot is beállítható GLS nélkül, ismételt példányokra is. Minden 10/25 NM/HC loot együtt. Válassz itemet -> MAX -> Mentés. MIN/STEP alapból 10/10; az ajánlás külön gombbal alkalmazható.'), ('Guild', 'Guild'), ('Guild DKP', 'Guild DKP'), ('Healer bonus (DKP)', 'Healer bónusz (DKP)'), ('Previously configured item', 'Korábban beállított item'), ('Legacy item reservation. Changing its type clears old class/boss/mode conditions.', 'Korábbi tételes foglalás. A típus újraválasztása törli a régi kiegészítő class/boss/mód feltételeket.'), ('Native loot settings can be selected by the raid leader. A modern raid keeps the chosen Group/Master Loot mode; RL and LM are separate roles.', 'A natív lootbeállításokat a raidvezető választhatja ki. A raid megtartja a választott Group Loot / Master Loot módot; az RL és az LM külön szerep.'), ('Native raid loot · Master Loot', 'Játékbeli raidloot · Master Loot'), ('Officer note · N / B', 'Officer Note · N / B'), ('Other raid loot – select an item', 'Egyéb raidloot – válassz itemet'), ('Raid BoE items · template setting', 'Raid BoE itemek · sablonbeállítás'), ('Reserved item · complete raid loot list', 'Reserved item · teljes raidloot-lista'), ('Retired loot category reservation · inactive. Choose an item, GLS profile or upgrade condition.', 'Korábbi lootkategória-foglalás · inaktív. Válassz konkrét itemet, GLS-profilt vagy upgrade-feltételt.'), ('Select an item for the category.', 'Válassz egy itemet a kategóriához.'), ('Select an item from the raid list or enter an item ID.', 'Válassz egy itemet a raidlistából vagy adj meg item ID-t.'), ('Select an item to reserve.', 'Válassz egy itemet a foglaláshoz.'), ('Select an item.', 'Válassz egy itemet.'), ('Specific item', 'Konkrét item'), ('The item cannot be evaluated yet, or is not permitted new raid loot / gear upgrade.', 'Az item még nem értékelhető, vagy nem engedélyezett új raidloot / felszerelés-upgrade.'), ('The item category is not known yet.', 'Az item kategóriája még nem ismert.'), ('This item has no confirmed recipient.', 'Ehhez az itemhez nincs megerősíthető átvevő.'), ('Waiting for RL funding approval; item delivery has not started.', 'Az RL DKP-fedezetigazolására várunk; az item átadása még nem indul.'), ('Which items should be processed?', 'Milyen itemeket dolgozzon fel?'), ("Green/blue items default to DE; epic/legendary items default to bidding or rolls. Completed rounds without a winner also follow the DE route. A missing or ineligible disenchanter, a non-equipment item or a legendary goes to the Loot Master's bags. Disenchanting is manual. DE and collection incur no DKP cost.", 'Zöld/kék alapból DE, epic/legendary alapból licit/roll. Nyertes nélküli lezárt kör is DE-re kerül. Hiányzó/nem jogosult DE vagy nem felszerelés / legendary item -> LM-táska. Szétszedést a DE végzi kézzel. Nincs DKP-költség a DE/gyűjtés miatt.'), ('|cffd7b56dRaid general · processed items|r', '|cffd7b56dRaid általános · feldolgozott itemek|r')]
ALIASES = [(' DKP\nTank / heal bónusz: ', ' DKP\nTank / healer bónusz: ', 'DKP_TANK_HEALER_BONUS_A3435A6D'), (' DKP. Újabb kattintással igazolod, hogy a tárgyat valóban átadtad.', ' DKP. Újabb kattintással igazolod, hogy az itemet valóban átadtad.', 'DKP_CLICK_AGAIN_TO_ATTEST_THAT_THE_ITEM_WAS_PHYSICAL_13F21C59'), (' tárgyak útvonala', ' itemek útvonala', 'ITEM_ROUTING_018AEF51'), ('Éles raidhez az aktuális Loot Master és officer-note írási jog szükséges.', 'Éles raidhez a kijelölt RL és Officer Note írásjog szükséges.', 'A_LIVE_RAID_REQUIRES_THE_DESIGNATED_RL_WITH_OFFICER_1B7BC948'), ('Automatikus licit erre a tárgyra', 'Automatikus licit erre az itemre', 'AUTOMATIC_BIDDING_FOR_THIS_ITEM_B1458898'), ('Az LM válassza ki a tárgy eredeti Normal/Heroic módját.', 'Az LM válassza ki az item eredeti Normal/Heroic módját.', 'THE_LM_MUST_CLASSIFY_THE_ORIGINAL_NORMAL_HEROIC_ITEM_DEFCD82E'), ('Raidből eső Bind on Equip tárgyak', 'Raidből eső Bind on Equip itemek', 'BIND_ON_EQUIP_ITEMS_DROPPED_IN_RAIDS_FA7E0CC9'), ('Az OS profil legyen saját kasztú GearLens profilazonosító, vagy NONE.', 'Válassz a saját classodhoz tartozó GearLens OS-profilt vagy NONE értéket.', 'CHOOSE_A_GEARLENS_OS_PROFILE_FOR_YOUR_OWN_CLASS_OR_N_89360516'), ('Válassz konkrét tárgyat, GLS-profilt vagy upgrade-foglalást a megszűnt kategóriaszabály helyett.', 'Válassz konkrét itemet, GLS-profilt vagy upgrade-foglalást a megszűnt kategóriaszabály helyett.', 'CHOOSE_AN_ITEM_GLS_PROFILE_OR_UPGRADE_RESERVATION_IN_7031F69F'), ('Egy sor = egy tárgy. MS és OS: MIN / MAX / STEP. Jelölőnégyzet: automatikus licit; Szerk.: az adott spec szabálya.', 'Egy sor = egy item. MS és OS: MIN / MAX / STEP. Jelölőnégyzet: automatikus licit; Szerk.: az adott spec szabálya.', 'ONE_ROW_PER_ITEM_MS_AND_OS_MIN_MAX_STEP_CHECKBOX_AUT_9AFE9900'), ('Felszerelésnél csak a még nem birtokolt GLS upgrade-ek. A Loot típusa választóban külön token, vér, alapanyag és más raidloot is beállítható GLS nélkül, ismételt példányokra is. Minden 10/25 NM/HC loot együtt. Válassz tárgyat -> MAX -> Mentés. MIN/STEP alapból 10/10; az ajánlás külön gombbal alkalmazható.', 'Felszerelésnél csak a még nem birtokolt GLS upgrade-ek. A Loot típusa választóban külön token, vér, alapanyag és más raidloot is beállítható GLS nélkül, ismételt példányokra is. Minden 10/25 NM/HC loot együtt. Válassz itemet -> MAX -> Mentés. MIN/STEP alapból 10/10; az ajánlás külön gombbal alkalmazható.', 'FELSZEREL_SN_L_CSAK_A_M_G_NEM_BIRTOKOLT_GLS_UPGRADE_9F433777'), ('Heal bónusz (DKP)', 'Healer bónusz (DKP)', 'HEALER_BONUS_DKP_C3F64711'), ('Korábban beállított tárgy', 'Korábban beállított item', 'PREVIOUSLY_CONFIGURED_ITEM_83E5E9BE'), ('Korábbi tételes foglalás. A típus újraválasztása törli a régi kiegészítő kaszt/boss/mód feltételeket.', 'Korábbi tételes foglalás. A típus újraválasztása törli a régi kiegészítő class/boss/mód feltételeket.', 'LEGACY_ITEM_RESERVATION_CHANGING_ITS_TYPE_CLEARS_OLD_29C041A1'), ('Raidinstance-ben a raidvezető automatikusan Master Lootot és zöld lootküszöböt állít. Meglévő Loot Mastert megtartunk. Átadás addon-raid lezárása után; a DKP-könyvelő mindig az aktuális LM.', 'A natív lootbeállításokat a raidvezető választhatja ki. A raid megtartja a választott Group Loot / Master Loot módot; az RL és az LM külön szerep.', 'NATIVE_LOOT_SETTINGS_CAN_BE_SELECTED_BY_THE_RAID_LEA_0DC49EF2'), ('Játékbeli raidloot · automatikus Master Loot', 'Játékbeli raidloot · Master Loot', 'NATIVE_RAID_LOOT_MASTER_LOOT_16CEA67E'), ('Egyéb raidloot – válassz tárgyat', 'Egyéb raidloot – válassz itemet', 'OTHER_RAID_LOOT_SELECT_AN_ITEM_944F9267'), ('Raid BoE tárgyak · sablonbeállítás', 'Raid BoE itemek · sablonbeállítás', 'RAID_BOE_ITEMS_TEMPLATE_SETTING_CCFE1B95'), ('Reserved tárgy · teljes raidloot-lista', 'Reserved item · teljes raidloot-lista', 'RESERVED_ITEM_COMPLETE_RAID_LOOT_LIST_9E15E517'), ('Korábbi lootkategória-foglalás · inaktív. Válassz konkrét tárgyat, GLS-profilt vagy upgrade-feltételt.', 'Korábbi lootkategória-foglalás · inaktív. Válassz konkrét itemet, GLS-profilt vagy upgrade-feltételt.', 'RETIRED_LOOT_CATEGORY_RESERVATION_INACTIVE_CHOOSE_AN_3439DA12'), ('Válassz egy tárgyat a kategóriához.', 'Válassz egy itemet a kategóriához.', 'SELECT_AN_ITEM_FOR_THE_CATEGORY_CD8F2553'), ('Válassz egy tárgyat a raidlistából vagy adj meg item ID-t.', 'Válassz egy itemet a raidlistából vagy adj meg item ID-t.', 'SELECT_AN_ITEM_FROM_THE_RAID_LIST_OR_ENTER_AN_ITEM_I_8949471F'), ('Válassz egy tárgyat a foglaláshoz.', 'Válassz egy itemet a foglaláshoz.', 'SELECT_AN_ITEM_TO_RESERVE_D42F885F'), ('Válassz egy tárgyat.', 'Válassz egy itemet.', 'SELECT_AN_ITEM_19C937FD'), ('Konkrét tárgy', 'Konkrét item', 'SPECIFIC_ITEM_41345325'), ('A tárgy még nem értékelhető, vagy nem engedélyezett új raidloot / felszerelés-upgrade.', 'Az item még nem értékelhető, vagy nem engedélyezett új raidloot / felszerelés-upgrade.', 'THE_ITEM_CANNOT_BE_EVALUATED_YET_OR_IS_NOT_PERMITTED_68D52CD1'), ('A tárgy kategóriája még nem ismert.', 'Az item kategóriája még nem ismert.', 'THE_ITEM_CATEGORY_IS_NOT_KNOWN_YET_CDCAE5C4'), ('Ehhez a tárgyhoz nincs megerősíthető átvevő.', 'Ehhez az itemhez nincs megerősíthető átvevő.', 'THIS_ITEM_HAS_NO_CONFIRMED_RECIPIENT_C431F777'), ('Az RL DKP-fedezetigazolására várunk; a tárgy átadása még nem indul.', 'Az RL DKP-fedezetigazolására várunk; az item átadása még nem indul.', 'WAITING_FOR_RL_FUNDING_APPROVAL_ITEM_DELIVERY_HAS_NO_9DA967EA'), ('Milyen tárgyakat dolgozzon fel?', 'Milyen itemeket dolgozzon fel?', 'WHICH_ITEMS_SHOULD_BE_PROCESSED_EB781092'), ('Zöld/kék alapból DE, epic/legendary alapból licit/roll. Nyertes nélküli lezárt kör is DE-re kerül. Hiányzó/nem jogosult DE vagy nem felszerelés / legendary tárgy -> LM-táska. Szétszedést a DE végzi kézzel. Nincs DKP-költség a DE/gyűjtés miatt.', 'Zöld/kék alapból DE, epic/legendary alapból licit/roll. Nyertes nélküli lezárt kör is DE-re kerül. Hiányzó/nem jogosult DE vagy nem felszerelés / legendary item -> LM-táska. Szétszedést a DE végzi kézzel. Nincs DKP-költség a DE/gyűjtés miatt.', 'Z_LD_K_K_ALAPB_L_DE_EPIC_LEGENDARY_ALAPB_L_LICIT_ROL_5FDB4C62'), ('|cffd7b56dRaid általános · feldolgozott tárgyak|r', '|cffd7b56dRaid általános · feldolgozott itemek|r', 'CFFD7B56DRAID_GENERAL_PROCESSED_ITEMS_R_8F433028')]
HAS_BUTTON_LAYOUT = True

def client():
    v=runtime('huHU')
    if v.globals().L is None:v.globals().L=v.globals().A.Locale
    return v

class TerminologyLayoutTests(unittest.TestCase):
    def test_corrected_source_labels_keep_multilingual_aliases(self):
        v=client();g=v.globals()
        for i,(before,after,key) in enumerate(ALIASES):
            with self.subTest(case=i):
                g.before=before;g.after=after;g.key=key
                for code in ('huHU','enUS','deDE','frFR','ruRU','zhCN'):
                    g.code=code
                    self.assertEqual(v.eval('L:Source(after,code)'),v.eval('L:TextID(key,code)'))
                    self.assertEqual(v.eval('L:Source(before,code)'),v.eval('L:Source(after,code)'))

    def test_game_terms_ignore_obsolete_inline_hungarian(self):
        v=client()
        for i,term in enumerate(('Guild','Main','Alt','Class','Spec','Spell','Talent','Glyph','Quest','Loot','Cooldown','Premade','Healer','Tank','Strength','Armor Penetration')):
            with self.subTest(case=i):
                v.globals().term=term
                self.assertEqual(v.eval('L:Text(term,"Elavult magyarítás")'),term)

    def test_reviewed_hungarian_reaches_legacy_and_catalog_paths(self):
        v=client();g=v.globals()
        for i,(english,expected) in enumerate(CASES):
            with self.subTest(case=i):
                g.english=english;g.expected=expected
                self.assertEqual(v.eval('L:Text(english,"obsolete translation")'),expected)
                self.assertEqual(v.eval('L:TextID(L.englishIndex[english])'),expected)
                self.assertEqual(v.eval('L:Source(english)'),expected)

    def test_unreviewed_manual_text_and_non_hungarian_locale_keep_their_contract(self):
        v=client();g=v.globals()
        self.assertEqual(v.eval('L:Text("Uncatalogued local caption","Egyedi felirat")'),'Egyedi felirat')
        for i,(english,_) in enumerate(CASES):
            with self.subTest(case=i):
                g.english=english
                for code in ('enUS','deDE','frFR','ruRU','zhCN'):
                    g.code=code
                    self.assertEqual(v.eval('L:Text(english,"obsolete translation",code)'),v.eval('L:TextID(L.englishIndex[english],code)'))
        self.assertEqual(v.eval('GetLocale()'),'huHU')

    def layout(self):
        v=client()
        self.assertIsNotNone(v.globals().L.FitButton,'Caption layout API must exist')
        v.execute('''
        function widget(width)
         local b={width=width,scripts={}}
         local f={points={},text="Very long Hungarian caption",font="profile font",size=15,wrap=true}
         function f:ClearAllPoints()self.points={}end
         function f:SetPoint(point,parent,relative,x,y)self.points[point]={parent=parent,x=x,y=y}end
         function f:SetWordWrap(value)self.wrap=value end
         function f:SetNonSpaceWrap(value)self.nonspace=value end
         function f:SetJustifyV(value)self.vertical=value end
         function f:GetText()return self.text end
         function f:GetStringWidth()return #self.text*8 end
         function f:GetWidth()
          local left=self.points.LEFT;local right=self.points.RIGHT
          if left and right then return right.parent.width+right.x-left.x end
          return #self.text*8
         end
         function b:GetFontString()return f end
         function b:GetScript(event)return self.scripts[event]end
         function b:SetScript(event,handler)self.scripts[event]=handler end
         function b:IsProtected()return self.protected end
         b.label=f;return b
        end
        GameTooltip={visible=false}
        function GameTooltip:SetOwner(owner)self.owner=owner end
        function GameTooltip:GetOwner()return self.owner end
        function GameTooltip:SetText(text)self.text=text end
        function GameTooltip:Show()self.visible=true end
        function GameTooltip:Hide()self.visible=false end
        ''')
        return v

    def test_caption_bounds_follow_resize_without_changing_text_or_profile_font(self):
        v=self.layout();v.execute('b=widget(100);L:FitButton(b)')
        self.assertEqual(v.eval('b.label:GetWidth()'),92)
        v.execute('b.width=52')
        self.assertEqual(v.eval('b.label:GetWidth()'),44)
        self.assertEqual(v.eval('b.label.text'),'Very long Hungarian caption')
        self.assertEqual(v.eval('b.label.font'),'profile font')
        self.assertEqual(v.eval('b.label.size'),15)
        self.assertFalse(v.eval('b.label.wrap'));self.assertFalse(v.eval('b.label.nonspace'))
        v.execute('b.width=400')
        self.assertEqual(v.eval('b.label:GetWidth()'),392)

    def test_clipped_caption_tooltip_preserves_existing_handlers_and_owner(self):
        v=self.layout();v.execute('b=widget(80);L:FitButton(b);b.scripts.OnEnter(b)')
        self.assertTrue(v.eval('GameTooltip.visible'))
        self.assertEqual(v.eval('GameTooltip.text'),'Very long Hungarian caption')
        v.execute('other={};GameTooltip.owner=other;b.scripts.OnLeave(b)')
        self.assertTrue(v.eval('GameTooltip.visible'))
        v.execute('GameTooltip.owner=b;b.scripts.OnLeave(b)')
        self.assertFalse(v.eval('GameTooltip.visible'))
        v.execute('b.width=400;b.scripts.OnEnter(b)')
        self.assertFalse(v.eval('GameTooltip.visible'))
        v.execute('''
        b.scripts.OnEnter=nil;b.scripts.OnLeave=nil
        L:FitButton(b);enter=b.scripts.OnEnter;leave=b.scripts.OnLeave
        L:FitButton(b)
        assert(b.scripts.OnEnter==enter and b.scripts.OnLeave==leave)
        c=widget(80);handler=function()end;c.scripts.OnEnter=handler
        L:FitButton(c);assert(c.scripts.OnEnter==handler and c.scripts.OnLeave==nil)
        ''')

    def test_protected_and_label_free_buttons_are_untouched(self):
        v=self.layout();v.execute('''
        b=widget(80);b.protected=true;L:FitButton(b)
        assert(next(b.label.points)==nil and next(b.scripts)==nil and b.label.wrap)
        c={GetFontString=function()end};L:FitButton(c);L:FitButton(nil)
        ''')

if __name__=='__main__':unittest.main()
