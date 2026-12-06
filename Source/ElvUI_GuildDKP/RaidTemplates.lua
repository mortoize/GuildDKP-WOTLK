local _,A=...
local lootKeys={'flow','autoCollect','autoAward','mode','spec','maximum','step','countdown','seconds','boeMode','opening','initialDelay','noWinner','earlyClose','disenchanter','gearWarnings'}
local function lootCopy(p)
 local out={};local defaults=A.LMDefaults()
 for _,k in ipairs(lootKeys) do out[k]=p[k];if out[k]==nil then out[k]=defaults[k] end end
 return out
end
local function cleanName(v) return A.Trim(v):gsub('[\r\n|]',' ') end
local function migrateRewards(t)
 if t.rewardSchema==3 then return end
 t.legacyRewards={common=A.Copy(t.common),modes=A.Copy(t.modes)}
 local bonus=t.common.bonuses or {}
 for _,key in ipairs({'NM','HC'})do
  local mode=t.modes[key]
  mode.finish=t.common.finish or 0
  mode.bonuses={tank=bonus.tank or 0,healer=bonus.healer or 0,roles={}}
 end
 t.rewardSchema=3
end
function A.RaidTemplates()
 local p=A.Prefs()
 if p.namedRaidTemplates==nil then
  p.namedRaidTemplates={};p.raidTemplateSerial=0
  for _,raid in ipairs(A.Raids) do for _,size in ipairs({'10','25'}) do
   local old=A.Prefs().rewardTemplates and A.Prefs().rewardTemplates[raid]
   local shared=A.Prefs().rewardRaidTemplates and A.Prefs().rewardRaidTemplates[raid]
   if old or shared then
   local c=A.RewardRaidTemplate(raid,size);local nm=A.RewardTemplate(raid,size..' NM');local hc=A.RewardTemplate(raid,size..' HC')
   if c.enabled or (c.finish or 0)>0 or (nm.boss or 0)>0 or (hc.boss or 0)>0 then
    p.raidTemplateSerial=p.raidTemplateSerial+1;local id='T'..p.raidTemplateSerial
    p.namedRaidTemplates[id]={id=id,name=raid..' '..size..' · áthozott',raid=raid,size=size,loot=lootCopy(A.LMSettings()),common=A.Copy(c),modes={NM=A.Copy(nm),HC=A.Copy(hc)}}
    p.selectedRaidTemplate=p.selectedRaidTemplate or id
   end
  end end end
  if not next(p.namedRaidTemplates)and not A.EnsureWotLKTemplates then
   p.raidTemplateSerial=1;p.selectedRaidTemplate='T1'
   p.namedRaidTemplates.T1={id='T1',name='ICC 25 · alap',raid='ICC',size='25',loot=lootCopy(A.LMSettings()),common=A.Copy(A.RewardRaidTemplate('ICC','25')),modes={NM=A.Copy(A.RewardTemplate('ICC','25 NM')),HC=A.Copy(A.RewardTemplate('ICC','25 HC'))}}
  end
 end
 if A.EnsureWotLKTemplates then A.EnsureWotLKTemplates(p,lootCopy)end
 for id,t in pairs(p.namedRaidTemplates) do
  migrateRewards(t)
  if A.DefaultTargetBoss and not t.common.successBoss then t.common.successBoss=A.DefaultTargetBoss(t.raid)end
  if t.common.minHeroicBosses==nil then t.common.minHeroicBosses=0 end
  local legacyDraft=p.raidTemplateDrafts and p.raidTemplateDrafts[id];if legacyDraft then migrateRewards(legacyDraft);if A.DefaultTargetBoss and not legacyDraft.common.successBoss then legacyDraft.common.successBoss=A.DefaultTargetBoss(legacyDraft.raid)end;if legacyDraft.common.minHeroicBosses==nil then legacyDraft.common.minHeroicBosses=0 end end
  for key,value in pairs({opening=10,initialDelay=10,noWinner='MANUAL',earlyClose=false,gearWarnings=true})do
   if t.loot[key]==nil then t.loot[key]=value end
   local d=p.raidTemplateDrafts and p.raidTemplateDrafts[id];if d and d.loot and d.loot[key]==nil then d.loot[key]=value end
  end
  if t.loot.boeMode==nil then t.loot.boeMode='AUCTION' end
  local d=p.raidTemplateDrafts and p.raidTemplateDrafts[id]
  if d and d.loot and d.loot.boeMode==nil then d.loot.boeMode='AUCTION' end
 end
 return p.namedRaidTemplates
end
function A.SelectedRaidTemplate()
 local all=A.RaidTemplates();local p=A.Prefs();local t=all[p.selectedRaidTemplate or '']
 if not t then local keys={};for id in pairs(all) do keys[#keys+1]=id end;table.sort(keys);p.selectedRaidTemplate=keys[1];t=keys[1] and all[keys[1]] end
 return t
end
local function equal(a,b)
 if type(a)~=type(b) then return false end
 if type(a)~='table' then return a==b end
 for k,v in pairs(a) do if not equal(v,b[k]) then return false end end
 for k in pairs(b) do if a[k]==nil then return false end end
 return true
end
function A.RaidTemplateEditor(id)
 local selected=A.SelectedRaidTemplate();id=id or selected and selected.id
 local saved=id and A.RaidTemplates()[id];if not saved then return end
 A.RaidBonusPolicy(saved.common)
 local p=A.Prefs();p.raidTemplateDrafts=p.raidTemplateDrafts or {}
 p.raidTemplateDrafts[id]=p.raidTemplateDrafts[id] or A.Copy(saved)
 return p.raidTemplateDrafts[id]
end
function A.RaidTemplateDirty(id)
 local selected=A.SelectedRaidTemplate();id=id or selected and selected.id
 local p=A.Prefs();local draft=p.raidTemplateDrafts and p.raidTemplateDrafts[id or '']
 return draft and not equal(draft,A.RaidTemplates()[id]) or false
end
function A.ReloadRaidTemplate(id)
 local selected=A.SelectedRaidTemplate();id=id or selected and selected.id
 if not id or not A.RaidTemplates()[id] then return false end
 local p=A.Prefs();p.raidTemplateDrafts=p.raidTemplateDrafts or {};p.raidTemplateDrafts[id]=A.Copy(A.RaidTemplates()[id])
 return true
end
function A.SaveRaidTemplate(id)
 local selected=A.SelectedRaidTemplate();id=id or selected and selected.id
 local d=id and A.RaidTemplateEditor(id);if not d then return false,'Nincs kiválasztott sablon.' end
 if A.EncounterDefs then
  local def=A.EncounterDefs[d.raid];local minimum=A.Number(d.common.minHeroicBosses or 0,0,def and def.heroic and #def.bosses or 0)
  if not minimum or d.common.successBoss and not A.CanonicalBoss(d.raid,d.common.successBoss)then return false,'INVALID_BOSS' end
 end
 if A.CommitRewardMatrix then local ok,err=A.CommitRewardMatrix();if not ok then return false,err end end
 if A.CommitConsumableGrids then local ok,err=A.CommitConsumableGrids();if not ok then return false,err end end
 local name=cleanName(d.name)
 if name=='' or #name>80 then return false,'Egyedi, nem üres, legfeljebb 80 bájtos sablonnevet adj meg.' end
 for key,v in pairs(A.RaidTemplates()) do if key~=id and v.name:lower()==name:lower() then return false,'Ez a sablonnév már létezik.' end end
 if not A.RaidDefs[d.raid] or d.size~='10' and d.size~='25' then return false,'Érvénytelen raid vagy létszám.' end
 if d.loot.boeMode~='AUCTION' and d.loot.boeMode~='GUILD_BANK' then return false,'Érvénytelen BoE-kezelés.' end
 if d.loot.mode~='ROLL'and d.loot.maximum>0 and d.loot.maximum<10 then return false,'A raidplafon legalább 10 DKP legyen, vagy 0.' end
 if d.loot.mode~='DKP' and d.loot.mode~='ROLL' and d.loot.mode~='MIXED' then return false,'INVALID_MODE' end
 if d.loot.mode~='ROLL'and (not A.Number(d.loot.opening or 10,1,1000000000)or not A.Number(d.loot.step,1,1000000000))then return false,'INVALID_AMOUNT'end
 if not A.Number(d.loot.seconds,5,300)or not A.Number(d.loot.initialDelay or 10,0,120)then return false,'INVALID_AMOUNT'end
 for _,policy in pairs(d.modes)do
  if not A.Number(policy.boss or 0,0,1000000000) or not A.Number(policy.finish or 0,0,1000000000) then return false,'INVALID_AMOUNT' end
  for item,rule in pairs(policy.consumables or {})do if not A.ValidateConsumableRule or not A.ValidateConsumableRule(item,rule.stages)then return false,'INVALID_CONSUMABLE'end end
 end
 d.name=name;d.id=id;A.RaidTemplates()[id]=A.Copy(d)
 return true
end
function A.RaidTemplateValues()
 local values={};for id,t in pairs(A.RaidTemplates()) do values[id]=t.builtin and t.name or t.name..' · '..t.raid..' '..t.size end;return values
end
function A.SelectRaidTemplate(id)
 if not A.RaidTemplates()[id] then return false end
 A.Prefs().selectedRaidTemplate=id;A.lmDraft=nil;A.rewardDraft=nil;A.rewardDrafts=nil;return true
end
function A.NewRaidTemplate(name,copyID)
 local all=A.RaidTemplates();local p=A.Prefs();p.raidTemplateSerial=(p.raidTemplateSerial or 0)+1
 local id='T'..p.raidTemplateSerial;while all[id] do p.raidTemplateSerial=p.raidTemplateSerial+1;id='T'..p.raidTemplateSerial end
 local source=copyID and all[copyID];local t
 if source then t=A.Copy(source) else
  t={raid='ICC',size='25',loot=lootCopy(A.LMSettings()),common={enabled=false,finish=0,onlineOnly=true,splitPosting=true},modes={NM={enabled=false,boss=0,timing='BOSS',bossValues={}},HC={enabled=false,boss=0,timing='BOSS',bossValues={}}}}
 end
 t.id=id;t.rewardSchema=3;t.name=cleanName(name or (source and source.name..' · másolat' or 'Új sablon'))
 if t.name=='' then t.name='Új sablon' end
 local base=t.name;local n=2;local used=true
 while used do used=false;for _,v in pairs(all) do if v.name==t.name then used=true;t.name=base..' ('..n..')';n=n+1;break end end end
 all[id]=t;A.SelectRaidTemplate(id);return t
end
function A.RenameRaidTemplate(id,name)
 local t=A.RaidTemplates()[id];name=cleanName(name)
 if not t or name=='' or #name>80 then return false end
 for key,v in pairs(A.RaidTemplates()) do if key~=id and v.name:lower()==name:lower() then return false end end
 t.name=name;if A.Prefs().raidTemplateDrafts then A.Prefs().raidTemplateDrafts[id]=nil end;return true
end
function A.DeleteRaidTemplate(id)
 if not A.RaidTemplates()[id] then return false end
 if A.Prefs().raidTemplateDrafts then A.Prefs().raidTemplateDrafts[id]=nil end
 A.RaidTemplates()[id]=nil;if A.Prefs().selectedRaidTemplate==id then A.Prefs().selectedRaidTemplate=nil end
 A.SelectedRaidTemplate();return true
end
function A.StartRaidTemplate(id)
 local t=A.RaidTemplates()[id]
 if not t or A.Active() and A.Active().active then return false end
 if A.RaidTemplateDirty(id) then A.Message('A sablon módosult. Indítás előtt mentsd el, vagy töltsd vissza a mentett változatot.');return false end
 if t.loot.maximum and t.loot.maximum>0 and t.loot.maximum<10 then A.Message('A raidplafon legalább 10 DKP legyen, vagy 0.');return false end
 if not A.CanHost() then return A.Message('Az aktuális Loot Master és officer-note írási jogosultság szükséges.') end
 A.SelectRaidTemplate(id)
 local lm=A.Copy(A.LMSettings());for _,k in ipairs(lootKeys) do lm[k]=t.loot[k] end
 A.lmDraft=A.NormalizeLMPolicy(lm);A.rewardDraft=A.Copy(t.common);A.rewardDrafts={[t.size..' NM']=A.Copy(t.modes.NM),[t.size..' HC']=A.Copy(t.modes.HC)}
 A.StartRaid(t.raid,t.size)
 local s=A.Active();if not s or not s.active then return false end
 s.templateID=t.id;s.templateName=t.name;A.Touch(s);A.Publish(nil,nil,true);return true
end
function A.ReserveLootRows(r)
 r=r or {};local provider=r.source or A.Prefs().catalog or 'Merfin';local raid=r.raid or 'ICC';local diff=r.lootDifficulty or (r.difficulty~='ANY' and r.difficulty) or 'ALL'
 if diff~='ALL' and not ({['10 NM']=true,['25 NM']=true,['10 HC']=true,['25 HC']=true})[diff] then diff='ALL' end
 local rows=A.RaidCatalog(provider,raid,diff)
 if #rows==0 then local other=provider=='Merfin' and 'Atlas' or 'Merfin';local fallback=A.RaidCatalog(other,raid,diff);if #fallback>0 then return fallback,other end end
 return rows,provider
end
