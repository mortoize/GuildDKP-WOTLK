local _,A=...
-- Encounter identifiers only. Item facts and loot rows remain owned by AtlasLoot.
A.RaidDefs={
 NAXX={tier=7,merfin='NaxxramasWrath',prefix='Naxx80'},
 EOE={tier=7,merfin='TheEyeOfEternity',prefix='Malygos'},
 OS={tier=7,merfin='ObsidianSanctum',prefix='Sartharion'},
 ULDUAR={tier=8,merfin='Ulduar',prefix='Ulduar'},
 TOC={tier=9,merfin='TrialoftheCrusader',prefix='TrialoftheCrusader'},
 ONY={tier=9,merfin='WrathOnyxiasLair',prefix='Onyxia_'},
 ICC={tier=10,merfin='IcecrownCitadel',prefix='ICC'},
 RS={tier=10,merfin='RubySanctum',prefix='Halion'},
 VOA={tier=0,merfin='VaultofArchavon',prefix='VaultofArchavon'},
}
A.Raids={'NAXX','EOE','OS','ULDUAR','TOC','ONY','ICC','RS','VOA'}
local diffs={['10 NM']='r10',['25 NM']='r25',['10 HC']='r10h',['25 HC']='r25h'}
local mod='MerfinAtlasLoot_DungeonsAndRaids'
local index,origins,queue,position={},{},nil,1
local function catalogCache()
 ElvUI_MortoizeGuildDKPDB=ElvUI_MortoizeGuildDKPDB or {guilds={},characters={}}
 local db=ElvUI_MortoizeGuildDKPDB
 if type(db.lootCatalog)~='table' or db.lootCatalog.schema~=1 then db.lootCatalog={schema=1,entries={}} end
 return db.lootCatalog.entries
end
local function cacheKey(provider,raid)
 local addon=provider=='Merfin' and mod or 'AtlasLoot_WrathoftheLichKing'
 local version=GetAddOnMetadata and GetAddOnMetadata(addon,'Version') or 'unknown'
 return table.concat({GetRealmName and GetRealmName() or '',UnitFactionGroup and UnitFactionGroup('player') or '',provider,raid,version},'/')
end
local function restoreIndex(rows,raid)
 for _,row in ipairs(rows) do
  if A.ItemID(row.item) and row.tier and row.tier>=7 and row.tier<=10 then
   index[row.item]=index[row.item] or {};index[row.item][row.tier]=true
   origins[row.item]=origins[row.item] or {};origins[row.item][raid]=true
  end
 end
end
function A.InvalidateRaidCatalog(provider,raid) catalogCache()[cacheKey(provider,raid)]=nil end
local function tierFor(def,boss)
 if def.tier~=0 then return def.tier end
 local s=(boss or ''):lower()
 if s:find('archavon',1,true) then return 7 end
 if s:find('emalon',1,true) then return 8 end
 if s:find('koralon',1,true) then return 9 end
 if s:find('toravon',1,true) then return 10 end
end
local function add(out,seen,rows,boss,def,raid,diff,provider)
 for _,r in ipairs(type(rows)=='table' and rows or {}) do
  local token=provider=='Merfin' and MerfinAtlasLoot and MerfinAtlasLoot.Data and MerfinAtlasLoot.Data.Token
  if type(r)=='table' and type(r[6])=='string' and token and token.GetTokenType(r[6])==9 then
   local linked={}
   for _,id in ipairs(token.GetTokenData(r[6]) or {}) do if type(id)=='number' and id>0 then linked[#linked+1]={1,id} end end
   add(out,seen,linked,boss,def,raid,diff,provider)
  end
  local id=type(r)=='table' and type(r[2])=='number' and A.ItemID(r[2])
  local tier=tierFor(def,boss)
  if id and tier and not seen[id] then
   seen[id]=true
   out[#out+1]={item=id,boss=boss,raid=raid,tier=tier,difficulty=diff,provider=provider}
   index[id]=index[id] or {};index[id][tier]=true
   origins[id]=origins[id] or {};origins[id][raid]=true
  end
 end
end
function A.ItemsFromRaid(raid) return origins,raid end
function A.ItemFromRaid(item,raid) return origins[item] and origins[item][raid] end
function A.Catalog(provider,raid,diff)
 local def=A.RaidDefs[raid];local out,seen={},{}
 if not def or not diffs[diff] then return out end
 if provider=='Merfin' and MerfinAtlasLoot and MerfinAtlasLoot.ItemDB then
  local loader=MerfinAtlasLoot.Loader
  if loader and not loader:IsModuleLoaded(mod) then loader:LoadModule(mod) end
  local db=MerfinAtlasLoot.ItemDB:Get(mod)
  local data=db and db[def.merfin]
  local d=db and db:GetDifficultyByName(diffs[diff])
  if data and d then
   for n,boss in ipairs(data.items or {}) do
    if not boss.ExtraList and not boss.IgnoreAsSource and (boss[d] or boss.link) then
     local ok,rows,_,matched=pcall(function()
      local rows,format,difficulty=MerfinAtlasLoot.ItemDB:GetItemTable(mod,def.merfin,n,d)
      return rows,format,difficulty
     end)
     if ok and matched and matched.uniqueName==diffs[diff] then
      local tier=({[31125]=7,[33993]=8,[35013]=9,[38433]=10})[boss.npcID]
      add(out,seen,rows,boss.name,tier and {tier=tier} or def,raid,diff,provider)
     end
    end
   end
  end
 elseif provider=='Atlas' and AtlasLoot then
  if IsAddOnLoaded and not IsAddOnLoaded('AtlasLoot_WrathoftheLichKing') then LoadAddOn('AtlasLoot_WrathoftheLichKing') end
  local faction=UnitFactionGroup and UnitFactionGroup('player')=='Horde' and '_H' or '_A'
  for key,rows in pairs(AtlasLoot_Data or {}) do
   if type(key)=='string' and key:sub(1,#def.prefix)==def.prefix and
      not key:find('Patterns',1,true) and not key:find('Tribute',1,true) then
    local base=key:gsub('_[AH]$','')
    local factionOK=not key:match('_[AH]$') or key:sub(-2)==faction
    local heroic=base:find('HEROIC',1,true)~=nil
    local size25=base:find('25Man',1,true)~=nil
    if factionOK and heroic==(diff:find('HC',1,true)~=nil) and size25==(diff:sub(1,2)=='25') then
     add(out,seen,rows,key,def,raid,diff,provider)
    end
   end
  end
 end
 table.sort(out,function(a,b) return a.item<b.item end)
 return out
end
function A.RaidCatalog(provider,raid,diff)
 if not diff or diff=='ALL' then
  local cache=catalogCache();local key=cacheKey(provider,raid);local cached=cache[key]
  if cached and type(cached.rows)=='table' and #cached.rows>0 then restoreIndex(cached.rows,raid);return cached.rows end
  local result,seen={},{}
  for _,mode in ipairs(A.Difficulties) do
   for _,row in ipairs(A.RaidCatalog(provider,raid,mode)) do
    if not seen[row.item] then
     seen[row.item]=row;row.modes={mode};result[#result+1]=row
    else seen[row.item].modes[#seen[row.item].modes+1]=mode end
   end
  end
  table.sort(result,function(a,b) return a.item<b.item end)
  if #result>0 then
   local count,oldest,stamp=0,nil,math.huge
   for k,v in pairs(cache) do count=count+1;if (v.stamp or 0)<stamp then oldest,stamp=k,v.stamp or 0 end end
   if count>=96 and oldest then cache[oldest]=nil end
   cache[key]={rows=A.Copy(result),stamp=time and time() or 0}
  end
  return result
 end
 local rows=A.Catalog(provider,raid,diff)
 if #rows==0 then rows=A.Catalog(provider=='Atlas' and 'Merfin' or 'Atlas',raid,diff) end
 return rows
end
function A.QueueCatalogIndex()
 queue={};position=1
 for _,raid in ipairs(A.Raids) do queue[#queue+1]={raid,'ALL'} end
end
function A.PumpCatalogIndex()
 if not queue then A.QueueCatalogIndex() end
 local row=queue[position]
 if row then
  A.RaidCatalog(A.Prefs().catalog,row[1],row[2]);position=position+1
 end
 return position>#queue
end
function A.RaidLootKnown(item) return index[item]~=nil end
function A.RaidItemAllowed(item)
 local tiers=index[item]
 if not tiers then return false,'A lootforrás még nem ismert az AtlasLootból.' end
 for tier in pairs(tiers) do if A.Prefs().tiers[tier] then return true end end
 return false,'Ez a raid tier ki van kapcsolva.'
end
