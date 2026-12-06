local _,A=...
function A.InitializeLootRouting(p)
 p.routingVersion=2
 p.qualityRoutes=p.qualityRoutes or {[2]='DISENCHANT',[3]='DISENCHANT',[4]='AUCTION',[5]='AUCTION'}
 for q=2,5 do if p.qualityRoutes[q]==nil then p.qualityRoutes[q]=q<=3 and 'DISENCHANT' or 'AUCTION' end end
 p.disenchanter=p.disenchanter or ''
 return p
end
function A.LMQualityAction(drop,p)
 p=p or A.LMPolicy()
 local s=A.Active();if s and s.policy and s.policy.schema==4 then local action=A.ProfileLootAction(s,drop);return(action=='ROLL'or action=='DKP')and 'AUCTION'or action=='DE'and 'DISENCHANT'or action end
 local boe=A.RaidBoEAction(drop,p)
 if boe==nil then return nil end
 if boe=='GUILD_BANK' then return 'GUILD_BANK' end
 if drop.reserve then return 'RESERVE' end
 if drop.unclaimedDE then return 'DISENCHANT' end
 if boe=='AUCTION' then return 'AUCTION' end
 local quality=select(3,GetItemInfo(drop.item))
 return p.qualityRoutes and p.qualityRoutes[quality] or 'AUCTION'
end
function A.LMImmediate(drop)
 local s=A.Active();if s and s.protocol==3 then return false end
 local p=A.LMPolicy()
 return p.routingVersion==2 or p.flow=='IMMEDIATE'
end
function A.LMDisenchantable(item)
 local _,_,quality,_,_,_,_,_,slot=GetItemInfo(item)
 return quality and quality>=2 and quality<=4 and slot and slot~='' and slot~='INVTYPE_BAG' and slot~='INVTYPE_QUIVER' and slot~='INVTYPE_AMMO' and slot~='INVTYPE_BODY' and slot~='INVTYPE_TABARD'
end
function A.RouteLMDrop(s,d)
 if s.protocol==3 then return A.RouteModernDrop and A.RouteModernDrop(s,d) or false end
 if d.custody or d.pending or d.custodyPending or d.status=='AWARDED' then return false end
 local action=A.LMQualityAction(d,s.lm)
 if action==nil then return true end
 if action=='RESERVE' then if d.reserve.auto then A.Transfer(d,true);return true end;return false end
 if action=='AUCTION' then
  if d.started then return false end
  A.Start(d,s.lm.mode,s.lm.spec)
  if s.round and s.round.drop==d.id then d.started=true end
  return true
 end
 local target=UnitName('player');local route=action=='GUILD_BANK' and 'GUILD_BANK' or 'LM';local candidate
 if action=='GUILD_BANK' then d.guildBank=true;d.reserve=nil end
 local de=A.GetRoster()[A.Name(s.lm.disenchanter)]
 if action~='GUILD_BANK' and de and (not UnitIsConnected or UnitIsConnected(de.unit)) and A.LMDisenchantable(d.item) then
  candidate=A.MasterLootSlot(d,de.name)
  if candidate then target=de.name;route='DE' end
 end
 if not candidate then candidate=A.MasterLootSlot(d,target) end
 if not candidate then return false end
 d.custodyPending={target=target,route=route,time=GetTime(),before=GetItemCount(d.item) or 0}
 local ok=pcall(GiveMasterLoot,d.slot,candidate)
 if not ok then d.custodyPending=nil;d.autoSuppressed=true;A.Message('DE / LM átadás elutasítva; kézi ellenőrzés kell.') end
 return true
end
