local _,A=...
local E=ElvUI[1]
local memo={}
-- Compare semantics, independent of UI-only release version. Preserve 0.3.5 keys.
local comparisonVersion='0.3.5-beta1'
-- Exact deterministic input snapshot, not a hash: no collision can reuse another build.
-- Derived advice/profile caches do not change the comparison inputs.
local omit={revision=true,profileContexts=true,advice=true,advicePlan=true,divisor=true}
local function signature(value,seen,depth)
 local kind=type(value)
 if kind=='nil' then return 'z' end
 if kind=='string' then return 's'..#value..':'..value end
 if kind=='boolean' then return value and 't' or 'f' end
 if kind=='number' then return 'n'..string.format('%.17g',value)..';' end
 if kind~='table' or depth>16 or seen[value] then error('unsupported cache input') end
 seen[value]=true
 local keys={};for k in pairs(value) do if not omit[k] then keys[#keys+1]=k end end
 table.sort(keys,function(a,b) return type(a)..tostring(a)<type(b)..tostring(b) end)
 local parts={'{'}
 for _,k in ipairs(keys) do
  parts[#parts+1]=signature(k,seen,depth+1);parts[#parts+1]=signature(value[k],seen,depth+1)
 end
 seen[value]=nil;parts[#parts+1]='}';return table.concat(parts)
end
function A.InvalidateComparisonMemory() memo={} end
local function bucket(spec,c,profile)
 local gl=E.GearLens
 if not gl or not c or not gl.byID[profile] or A.sim then return end
 local m=memo[spec]
 if m and m.context==c and m.revision==c.revision and m.profile==profile then return m.bucket end
 local bag={}
 if spec=='OS' then
  for b=0,4 do for s=1,(GetContainerNumSlots and GetContainerNumSlots(b) or 0) do
   local link=GetContainerItemLink(b,s);if link then bag[#bag+1]=link end
  end end
  table.sort(bag)
 end
 local settings=gl.Settings and gl:Settings() or {}
 local ok,key=pcall(signature,{character=UnitGUID and UnitGUID('player') or A.Viewer(),
  realm=GetRealmName and GetRealmName() or '',consumer=comparisonVersion,
  producer=GetAddOnMetadata and GetAddOnMetadata('ElvUI_GearLens','Version') or gl.version or '',
  context=c,profile=gl.byID[profile],settings=settings.model,bags=bag,spec=spec},{},0)
 local result
 if ok and #key<=262144 then
  ElvUI_MortoizeGuildDKPDB=ElvUI_MortoizeGuildDKPDB or {}
  local db=ElvUI_MortoizeGuildDKPDB
  if not db.bidComparisons or db.bidComparisons.schema~=1 then db.bidComparisons={schema=1,buckets={}} end
  local buckets=db.bidComparisons.buckets
  for _,b in ipairs(buckets) do if b.key==key then result=b;break end end
  if not result then
   if #buckets>=6 then
    table.sort(buckets,function(a,b) return a.used<b.used end);table.remove(buckets,1)
   end
   result={key=key,items={},count=0};buckets[#buckets+1]=result
  end
  result.used=time and time() or GetTime()
 end
 memo[spec]={context=c,revision=c.revision,profile=profile,bucket=result}
 return result
end
function A.ReadBidComparison(id,spec,c,profile)
 local b=bucket(spec,c,profile);local entry=b and b.items[id]
 if entry then A.bidderCacheHits=(A.bidderCacheHits or 0)+1;return entry end
end
function A.SaveBidComparison(id,spec,c,profile,result,why,detail)
 if why=='DATA' or why=='TIER' or why=='OWNED' or why=='PROFILE' then return end
 local b=bucket(spec,c,profile);if not b then return end
 if not b.items[id] then
  if b.count>=4096 then return end
  b.count=b.count+1
 end
 b.items[id]={result=A.Copy(result),why=why,detail=A.Copy(detail)}
end
