local _,A=...
local scan,cache,order=nil,{},{}
local function store(id,value)
 if cache[id]==nil then
  if #order>=512 then cache[table.remove(order,1)]=nil end
  order[#order+1]=id
 end
 cache[id]=value;return value
end
function A.RaidItemIsBoE(item)
 local id=A.ItemID(item);if not id then return nil end
 if cache[id]~=nil then return cache[id] end
 if not GetItemInfo(id) or not ITEM_BIND_ON_EQUIP then return nil end
 if not scan then scan=CreateFrame('GameTooltip','MortoizeGuildDKP_BindingScan',UIParent,'GameTooltipTemplate') end
 local ok,count=pcall(function()
  scan:SetOwner(UIParent,'ANCHOR_NONE');scan:ClearLines();scan:SetHyperlink('item:'..id)
  return scan:NumLines()
 end)
 if not ok or not count or count<2 then scan:Hide();return nil end
 local boe=false
 for i=1,count do
  local font=_G['MortoizeGuildDKP_BindingScanTextLeft'..i]
  local text=font and font:GetText()
  if text then
   text=A.Trim(text:gsub('|c%x%x%x%x%x%x%x%x',''):gsub('|r',''))
   if RETRIEVING_ITEM_INFO and text==RETRIEVING_ITEM_INFO then scan:Hide();return nil end
   if text==ITEM_BIND_ON_EQUIP then boe=true end
  end
 end
 scan:Hide();return store(id,boe)
end
function A.RaidBoEAction(drop,policy)
 policy=policy or A.LMPolicy()
 -- Existing running 0.7.0 sessions retain their original routing.
 if policy.boeMode~='GUILD_BANK' and policy.boeMode~='AUCTION' then return false end
 local boe=A.RaidItemIsBoE(drop.item)
 if boe==nil then return nil end
 if boe then return policy.boeMode end
 return false
end
function A.GuildBankBoEProtected(drop)
 if drop.guildBank then return true end
 if A.HasLootPolicy and A.HasLootPolicy(A.Active())then return A.MandatoryLootRoute(A.Active(),drop)=='GUILD_BANK'end
 local s=A.Active();if not s or not s.lm or s.lm.boeMode~='GUILD_BANK' then return false end
 local action=A.RaidBoEAction(drop,s.lm)
 if action==nil then return nil end
 return action=='GUILD_BANK'
end
