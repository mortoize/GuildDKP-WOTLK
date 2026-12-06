local _,A=...
-- Encounter identities; no loot database, spell names or translated boss names.
A.EncounterDefs={
 NAXX={name="Naxxramas",final="Kel'Thuzad",heroic=false,bosses={"Anub'Rekhan","Grand Widow Faerlina","Maexxna","Noth the Plaguebringer","Heigan the Unclean","Loatheb","Instructor Razuvious","Gothik the Harvester","The Four Horsemen","Patchwerk","Grobbulus","Gluth","Thaddius","Sapphiron","Kel'Thuzad"}},
 EOE={name="The Eye of Eternity",final="Malygos",heroic=false,bosses={"Malygos"}},
 OS={name="The Obsidian Sanctum",final="Sartharion",heroic=false,bosses={"Sartharion"}},
 ULDUAR={name="Ulduar",final="Yogg-Saron",heroic=false,bosses={"Flame Leviathan","Ignis the Furnace Master","Razorscale","XT-002 Deconstructor","Assembly of Iron","Kologarn","Auriaya","Hodir","Thorim","Freya","Mimiron","General Vezax","Yogg-Saron","Algalon the Observer"}},
 TOC={name="Trial of the Crusader",final="Anub'arak",heroic=true,bosses={"Northrend Beasts","Lord Jaraxxus","Faction Champions","Twin Val'kyr","Anub'arak"}},
 ONY={name="Onyxia's Lair",final="Onyxia",heroic=false,bosses={"Onyxia"}},
 ICC={name="Icecrown Citadel",final="The Lich King",heroic=true,bosses={"Lord Marrowgar","Lady Deathwhisper","Gunship Battle","Deathbringer Saurfang","Festergut","Rotface","Professor Putricide","Blood Prince Council","Blood-Queen Lana'thel","Valithria Dreamwalker","Sindragosa","The Lich King"}},
 RS={name="The Ruby Sanctum",final="Halion",heroic=true,bosses={"Baltharus the Warborn","Saviana Ragefire","General Zarithrian","Halion"}},
 VOA={name="Vault of Archavon",final="Toravon the Ice Watcher",heroic=false,bosses={"Archavon the Stone Watcher","Emalon the Storm Watcher","Koralon the Flame Watcher","Toravon the Ice Watcher"}},
}
local aliases={['Icecrown Gunship Battle']='Gunship Battle',['The Assembly of Iron']='Assembly of Iron',['The Twin Valkyr']="Twin Val'kyr",['Valithria']='Valithria Dreamwalker',['Blood Princes']='Blood Prince Council',['Four Horsemen']='The Four Horsemen',['The Northrend Beasts']='Northrend Beasts'}
function A.CanonicalBoss(raid,name)
 local d=A.EncounterDefs[raid];if not d then return end
 name=aliases[name]or name
 for _,boss in ipairs(d.bosses)do if name==boss then return boss end end
end
function A.EncounterChoices(raid)
 local out={};for _,boss in ipairs(A.EncounterDefs[raid]and A.EncounterDefs[raid].bosses or {})do out[boss]=boss end;return out
end
function A.DefaultTargetBoss(raid)return A.EncounterDefs[raid]and A.EncounterDefs[raid].final end
function A.RaidProgress(s)
 s=s or A.Active();local out={normal=0,heroic=0,total=0,bosses={}}
 for _,record in pairs(s and s.rewardState and s.rewardState.bosses or {})do
  local boss=A.CanonicalBoss(s.name,record.name)
  if boss and not out.bosses[boss]then
   out.bosses[boss]={difficulty=record.difficulty,at=record.at,source=record.source};out.total=out.total+1
   if tostring(record.difficulty):match(' HC$')then out.heroic=out.heroic+1 else out.normal=out.normal+1 end
  end
 end
 return out
end
function A.CompletionGate(s)
 local progress=A.RaidProgress(s);local minimum=tonumber(s.rewardPolicy and s.rewardPolicy.minHeroicBosses)or 0
 local modes=s.rewardPolicy and s.rewardPolicy.completionModes
 local mode=s.success and s.success.difficulty and s.success.difficulty:match(' (NM)$')or s.success and s.success.difficulty and s.success.difficulty:match(' (HC)$')
 local modeMet=not modes or mode and modes[mode]==true or false
 return {minimum=minimum,heroic=progress.heroic,normal=progress.normal,total=progress.total,mode=mode,modeMet=modeMet,met=progress.heroic>=minimum and modeMet}
end
function A.EnsureWotLKTemplates(p,copyLoot)
 if p.wotlkTemplatesVersion==1 then return end
 local present={};for _,t in pairs(p.namedRaidTemplates)do if t.builtin then present[t.raid..'/'..t.size]=true end end
 for _,raid in ipairs(A.Raids)do for _,size in ipairs({'10','25'})do
  if not present[raid..'/'..size]then
   p.raidTemplateSerial=(p.raidTemplateSerial or 0)+1;local id='T'..p.raidTemplateSerial
   while p.namedRaidTemplates[id]do p.raidTemplateSerial=p.raidTemplateSerial+1;id='T'..p.raidTemplateSerial end
   local t={id=id,name=A.EncounterDefs[raid].name..' '..size,raid=raid,size=size,rewardSchema=3,builtin=true,loot=copyLoot(A.LMDefaults()),common={enabled=false,finish=0,onlineOnly=true,autoSuccess=true,successBoss=A.DefaultTargetBoss(raid),minHeroicBosses=0},modes={}}
   for _,key in ipairs({'NM','HC'})do t.modes[key]={enabled=false,boss=0,finish=0,timing='BOSS',bossValues={},consumables={},bonuses={tank=0,healer=0}}end
   p.namedRaidTemplates[id]=t
   if raid=='ICC'and size=='25'and not p.selectedRaidTemplate then p.selectedRaidTemplate=id end
  end
 end end
 p.wotlkTemplatesVersion=1
end

local special={['The Four Horsemen']=true,['Assembly of Iron']=true,Hodir=true,Thorim=true,Freya=true,Mimiron=true,['Algalon the Observer']=true,['Northrend Beasts']=true,['Faction Champions']=true,["Twin Val'kyr"]=true,['Gunship Battle']=true,['Valithria Dreamwalker']=true,['Blood Prince Council']=true}
function A.BossFromDeath(raid,name)
 local boss=A.CanonicalBoss(raid,name);return boss and not special[boss]and boss or nil
end
