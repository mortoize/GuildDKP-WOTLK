local _,A=...
-- Pure native-choice policy. A choice is never receipt/custody evidence.
local function answer(state,rollType,reason)return {state=state,rollType=rollType,reason=reason}end
function A.DecideNativeLoot(x)
 if x.method~='group'then return answer('NONE')end
 if x.simulation or not x.valid then return answer('MANUAL',nil,'CONTEXT')end
 if x.currency or x.material then return answer('NONE')end
 if x.mode~='NATIVE_NEED'and x.mode~='COLLECT_LM'then return answer('MANUAL',nil,'SELECT_MODE')end
 if not x.lm and not x.optIn or x.lm and not x.collect then return answer('NONE')end
 local q=x.quality
 if not q then return answer('DKP',nil,'WAIT_ITEM_INFO')end
 if q==2 or q==3 then
  if x.equipment==nil then return answer('DKP',nil,'WAIT_ITEM_INFO')end
  if not x.equipment then return answer('NONE')end
  if not x.lm then return answer('DKP',0)end
  if x.canDE then return answer('DKP',3)end
  if x.canGreed then return answer('DKP',2)end
  return answer('MANUAL',nil,'NO_NATIVE_CHOICE')
 end
 if q~=4 then return answer('NONE')end
 if x.mode=='NATIVE_NEED'and x.bop then
  if not x.lm then return answer('MANUAL',nil,'FREE_BOP')end
  if x.canDE then return answer('DKP',3)end
  if x.canGreed then return answer('DKP',2)end
  return answer('MANUAL',nil,'NO_NATIVE_CHOICE')
 end
 if x.mode=='NATIVE_NEED'then
  if x.boe==nil then return answer('DKP',nil,'WAIT_ITEM_INFO')end
  if not x.boe then return answer('MANUAL',nil,'BINDING')end
 end
 if not x.lm then return answer('DKP',0)end
 return x.canNeed and answer('DKP',1)or answer('MANUAL',nil,'CANNOT_NEED')
end
function A.HasLootPolicy(s)
 local p=s and s.lm
 return p and p.lootPolicyABI==1 and(p.nativeMethod=='master'or p.nativeMethod=='group'and(p.groupDistribution=='NATIVE_NEED'or p.groupDistribution=='COLLECT_LM'))or false
end
-- Stable DE reagent IDs, not gear/provider or score data. Native subclass data
-- also covers localized reagent variants when a reference item is cached.
local materials={}
for _,id in ipairs({10938,10939,10940,10978,11082,11083,11084,11134,11135,11137,11138,11139,11174,11175,11176,11177,11178,14343,14344,16202,16203,16204,20725,22445,22446,22447,22448,22449,22450,34052,34053,34054,34055,34056,34057})do materials[id]=true end
function A.IsDisenchantMaterial(item)
 local id=A.ItemID and A.ItemID(item)or tonumber(item)
 if materials[id]then return true end
 local _,_,_,_,_,kind,sub,_,slot=GetItemInfo(id)
 if not kind then return nil end
 if slot and slot~=''then return false end
 local _,_,_,_,_,refKind,refSub=GetItemInfo(34057)
 return refKind~=nil and kind==refKind and sub==refSub or false
end
function A.LootLogItemEligible(item)
 if A.IsCurrencyItem(item)or A.IsDisenchantMaterial(item)then return false end
 if not GetItemInfo(item)then return nil end
 return A.LMDisenchantable(item)and true or false
end
function A.MandatoryLootRoute(s,d)
 if A.IsDisenchantMaterial(d.item)then return 'IGNORE'end
 if not A.HasLootPolicy(s)then return nil,'LEGACY'end
 local q=d.quality or select(3,GetItemInfo(d.item))
 if not q then return nil,'WAIT_ITEM_INFO'end
 if(q==2 or q==3)and A.LMDisenchantable(d.item)then return 'DE'end
 if q~=4 then return nil,'MATRIX'end
 local method=s.lm.nativeMethod
 local boe
 if d.nativeBOP==true then boe=false else boe=A.RaidItemIsBoE(d.item)end
 if boe==nil then return nil,'WAIT_ITEM_INFO'end
 if method=='group'and s.lm.groupDistribution=='COLLECT_LM'then
  if boe then return 'ROLL'end
  return nil,'MATRIX'
 end
 if boe then return 'GUILD_BANK'end
 if method=='group'and s.lm.groupDistribution=='NATIVE_NEED'then return 'NATIVE'end
 return nil,'MATRIX'
end
