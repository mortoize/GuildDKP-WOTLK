local _,A=...
local T=A.Text
-- Curated raid-facing UI only. The full catalog remains for saved rules and observations.
A.RaidConsumables={
 {name='Potions',items={40211,40212,40093,33448,33447,40081}},
 {name='Flasks',items={46376,46377,46378,46379}},
 {name='Elixirs',items={39666,40068,40070,40072,40073,40078,40097,40109,44325,44327,44328,44329,44330,44331,44332}},
}
function A.ConsumableEditorOptions()
 local function template()return A.RaidTemplateEditor()end
 local function notify()if A.NotifyBidderConfiguration then A.NotifyBidderConfiguration(true)end end
 local function rule(item,mode)return template().modes[mode].consumables and template().modes[mode].consumables[item]end
 local function set(item,mode,on)
  local ok,err=A.CommitConsumableGrids();if not ok then return A.Message(A.FinanceError(err))end
  local policy=template().modes[mode];policy.consumables=policy.consumables or {}
  local r=policy.consumables[item]
  if not r and on then
   local other=rule(item,mode=='NM'and 'HC'or 'NM')
   r=A.ValidateConsumableRule(item,A.Copy(other and other.stages or {{count=0,dkp=0},{count=11,dkp=10},{count=21,dkp=20}}));policy.consumables[item]=r
  end
  if r then r.enabled=on==true end;notify()
 end
 local function itemGroup(item,order)
  local row=A.ConsumableCatalog[item];local args={}
  for i,key in ipairs({'NM','HC'})do local mode=key
   args[mode]={type='toggle',name=mode=='NM'and 'Normal'or 'Heroic',order=i,width='half',
    disabled=function()return mode=='HC'and not A.EncounterDefs[template().raid].heroic end,
    get=function()local r=rule(item,mode);return r and r.enabled==true or false end,set=function(_,on)set(item,mode,on)end}
   args[mode..'stages']={type='description',dialogControl='MortoizeGuildDKPConsumableStages',name=item..'/'..mode,order=2+i,width='full',hidden=function()local r=rule(item,mode);return not r or not r.enabled or mode=='HC'and not A.EncounterDefs[template().raid].heroic end}
  end
  return {type='group',inline=true,name=row.name,order=order,args=args}
 end
 local args={
  template={type='description',order=0,width='full',name=function()local t=template();return T('Sablon: ','Template: ')..t.name..' · '..t.size end},
  info={type='description',order=.1,width='full',name=function()return T('A jutalmazást a raidmátrixban is engedélyezni kell. Csak a bejelölt item/mód kap jutalomszabályt. Minden item saját lépcsőket kap; Normal és Heroic együtt is kijelölhető. A különböző itemek jutalmai összeadódnak.','Rewards must also be enabled in the raid matrix. Only checked item/mode pairs receive a reward rule. Every item has its own thresholds; Normal and Heroic may both be selected. Rewards from different items add together.')end},
  save={type='execute',order=.2,width='full',name=function()return T('Összes módosítás és sablon mentése','Save all changes and template')end,func=function()local ok,err=A.SaveRaidTemplate();if not ok then A.Message(A.FinanceError(err))end;notify()end},
 }
 local seen={};local order=1
 for _,category in ipairs(A.RaidConsumables)do
  args['category'..order]={type='header',name=category.name,order=order};order=order+1
  for _,item in ipairs(category.items)do seen[item]=true;args['item'..item]=itemGroup(item,order);order=order+1 end
 end
 local extra={}
 local saved=A.SelectedRaidTemplate();local p=A.Prefs();if not saved then return {empty={type='description',name=T('Nincs raid sablon.','No raid template.'),order=1}}end
 local existing=p.raidTemplateDrafts and p.raidTemplateDrafts[saved.id]or saved
 for _,policy in pairs(existing.modes)do for item in pairs(policy.consumables or {})do if not seen[item]and A.ConsumableCatalog[item]then extra[item]=true end end end
 if next(extra)then
  args.legacy={type='header',order=order,name=function()return T('Korábbi egyedi szabályok (megtartva)','Previous custom rules (retained)')end};order=order+1
  local ids={};for item in pairs(extra)do ids[#ids+1]=item end;table.sort(ids)
  for _,item in ipairs(ids)do args['item'..item]=itemGroup(item,order);order=order+1 end
 end
 local bonus={}
 for i,key in ipairs({'NM','HC'})do local mode=key
  for j,role in ipairs({'tank','healer'})do local kind=role
   bonus[mode..kind]={type='input',order=(i-1)*2+j,width='half',name=(mode=='NM'and 'Normal'or 'Heroic')..' · '..(kind=='tank'and 'Tank'or 'Healer')..' DKP',disabled=function()return mode=='HC'and not A.EncounterDefs[template().raid].heroic end,
    get=function()return tostring(A.RaidBonusPolicy(template().modes[mode])[kind]or 0)end,
    set=function(_,text)local n=A.Number(text,0,1000000000);if n then A.RaidBonusPolicy(template().modes[mode])[kind]=n else A.Message(A.FinanceError('INVALID_AMOUNT'))end;notify()end}
  end
 end
 args.roles={type='group',inline=true,order=order+1,name=function()return T('Szerepbónusz (sikeres raid)','Role bonus (successful raid)')end,args=bonus}
 args.roleInfo={type='description',order=order+2,width='full',name=function()return T('Tank+healer közös banknál egyszer a magasabb jogosult bónusz jár.','A shared tank/healer bank receives the higher eligible bonus once.')end}
 return args
end
