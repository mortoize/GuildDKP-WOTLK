local _,A=...
local E=ElvUI[1]
function A.EquipmentWarnings(character,item,session)
 if A.LMPolicy().gearWarnings==false then return {} end
 local out={};local inspect=E.InspectData;local record,state
 if inspect then record,state=inspect:GetCharacter(character)end
 local gear=record and record.equipment or {};local own=A.Name(character)==A.Name(A.Viewer())
 local duplicate,sets=false,{}
 local threshold=A.T10Tokens[item]
 for slot=1,18 do
  local id=A.ItemID(own and GetInventoryItemLink and GetInventoryItemLink('player',slot) or gear[slot])
  if id==item then duplicate=true end
  local fact=id and A.T10Items[id]
  if threshold and fact and fact.level>=threshold then sets[fact.set]=(sets[fact.set] or 0)+1 end
 end
 if duplicate then out[#out+1]={code='EQUIPPED',source=own and 'SELF' or 'InspectData',at=record and (record.stamp or record.updated),state=state} end
 for _,e in ipairs(A.ActiveBook().loot) do
  if e.session==(session or A.Active()).id and e.item==item and A.Name(e.character)==A.Name(character) then out[#out+1]={code='RAID_RECEIPT',source='GuildDKP',at=e.stamp};break end
 end
 for set,count in pairs(sets) do if count>=4 then out[#out+1]={code='T10_FOUR_PIECE',source=own and 'SELF' or 'InspectData',set=set,count=count,level=threshold,at=record and record.stamp,state=state};break end end
 return out
end
local submit=A.SubmitHost
function A.SubmitHost(character,kind,...)
 local s=A.Active();local ok=submit(character,kind,...)
 if ok and s and s.protocol==3 and s.round and (kind=='BID' or kind=='ALLIN' or kind=='ROLL') then
  s.round.warnings=s.round.warnings or {};s.round.warnings[A.Name(character)]=A.EquipmentWarnings(character,s.round.item,s)
 end
 return ok
end
