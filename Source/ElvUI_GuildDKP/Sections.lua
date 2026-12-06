local _,A=...
local T=A.Text
local gold={215/255,181/255,109/255,1}
local leases=setmetatable({},{__mode='k'})
local owners=setmetatable({},{__mode='k'})
local framedGroups=setmetatable({},{__mode='k'})

-- Several addon widgets can decorate the same native pooled InlineGroup.
-- Restore its original border only after the last decoration is released.
function A.ReleaseSectionBorder(owner)
 local surface=owners[owner];if not surface then return end;owners[owner]=nil
 local lease=leases[surface];if not lease then return end
 lease.count=lease.count-1
 if lease.count==0 then surface:SetBackdropBorderColor(unpack(lease.color));leases[surface]=nil end
end
function A.AcquireSectionBorder(owner,surface)
 if not surface or not surface.GetBackdropBorderColor or not surface.SetBackdropBorderColor then return end
 if owners[owner]~=surface then
  A.ReleaseSectionBorder(owner)
  local lease=leases[surface]
  if not lease then lease={count=0,color={surface:GetBackdropBorderColor()}};leases[surface]=lease end
  lease.count=lease.count+1;owners[owner]=surface
 end
 surface:SetBackdropBorderColor(unpack(gold))
end
function A.StyleSection(frame,heading)
 if frame and frame.SetBackdropBorderColor then frame:SetBackdropBorderColor(unpack(gold))end
 if heading then A.StyleFont(heading,'gold')end
end
function A.RuntimeSection(parent,x,y,width,height,heading)
 local f=CreateFrame('Frame',nil,parent);f:SetPoint('TOPLEFT',x,y);f:SetSize(width,height)
 if f.SetTemplate then f:SetTemplate('Transparent')else f:SetBackdrop({edgeFile='Interface\\Buttons\\WHITE8X8',edgeSize=1})end
 f:SetBackdropColor(0,0,0,0);f:EnableMouse(false);A.StyleSection(f,heading)
 return f
end

local function value(v)if type(v)=='function'then return v()end;return v end
local function namedInline(o)local name=value(o.name);return o.type=='group'and o.inline and type(name)=='string'and name~=''end
local function framed(group)
 if framedGroups[group]then return end;framedGroups[group]=true
 local name=group.name
 group.name=function(info)
  local text=type(name)=='function'and name(info)or name or ''
  return text:find('|cffd7b56d',1,true)==1 and text or '|cffd7b56d'..text..'|r'
 end
 group.args.sectionBorder=group.args.sectionBorder or {type='description',name=' ',order=-100,width='full',dialogControl='MortoizeGuildDKPSection'}
end
local function section(name,order,args)
 local group={type='group',name=name,order=order,inline=true,width='full',args=args,arg={mgdkpSection=true}}
 framed(group);return group
end
local function caption(hu,en)return function()return T(hu,en)end end
local function pull(page,key,name,keys,order)
 local args={};local first=math.huge
 for _,id in ipairs(keys)do local o=page.args[id];if o then args[id]=o;page.args[id]=nil;first=math.min(first,o.order or 0)end end
 if next(args)then page.args[key]=section(name,order or first,args)end
end
local function decorateInline(group)
 if namedInline(group)then framed(group)end
 for _,child in pairs(group.args or {})do if child.type=='group'and child.inline then decorateInline(child)end end
end
local function decoratePage(page,path)
 -- Menu nodes remain in the external tree. Inline sections add no tree level.
 for key,child in pairs(page.args or {})do if child.type=='group'and not child.inline then decoratePage(child,path..'/'..key)end end
 if page.args.selected then
  pull(page,'sectionProfile',caption('Kiválasztott sablon','Selected profile'),{'selected','new','copy','delete','restore','name','status','save','reload','empty'},1)
 end
 if path=='/sharing/export'then
  pull(page,'sectionSelection',caption('Export beállításai','Export settings'),{'note','links','status'},1)
  pull(page,'sectionCode',caption('Exportkód','Export code'),{'generate','code','count'},10)
 elseif path=='/sharing/import'then
  pull(page,'sectionInput',caption('Import előkészítése','Prepare import'),{'status','code','preview','note','source'},1)
  pull(page,'sectionApply',caption('Ellenőrzés és import','Review and import'),{'validation','apply','cancel','undo'},10)
 elseif path=='/help/reader'or path=='/help/bidder'then
  pull(page,'sectionSearch',caption('Nyelv és keresés','Language and search'),{'language','search','chapter'},1)
  pull(page,'sectionReader',caption('Súgó','Help'),{'title','body'},4)
 elseif path=='/help/display'then
  pull(page,'sectionLanguages',caption('Nyelvek','Languages'),{'language','announcements'},1)
  pull(page,'sectionDisplay',caption('Minimap és ablakhelyzetek','Minimap and window positions'),{'minimap','move','reset'},3)
 elseif path=='/bidder/bar'then
  pull(page,'sectionPosition',caption('Licitcsík elhelyezése','Bid bar placement'),{'anchor','x','y','width','lock','move','center','reset'},1)
  pull(page,'sectionTest',caption('Licitcsík próbája','Bid bar preview'),{'show','hide','help'},2)
 elseif path=='/tools'then
  pull(page,'sectionHistory',caption('Naplók','History'),{'loot','dkp','guild'},1)
  pull(page,'sectionSimulation',caption('Próba és ablakhelyzetek','Simulation and window positions'),{'positions','simulation','stop','roll','reserved','reconnect'},3)
 elseif path=='/raid/consumables/POTION'or path=='/raid/consumables/FLASK_ELIXIR'then
  local entries={}
  for key,o in pairs(page.args)do if key:match('^header')or key:match('^item')then entries[#entries+1]={key=key,option=o}end end
  table.sort(entries,function(a,b)return a.option.order<b.option.order end)
  local current
  for _,entry in ipairs(entries)do
   local o=entry.option;page.args[entry.key]=nil
   if o.type=='header'then current=section(o.name,o.order,{});page.args['section'..entry.key]=current
   elseif current then current.args[entry.key]=o end
  end
 end
 -- Preserve existing named boxes and anonymous full-width matrix rows.
 -- Remaining controls belong to one explicit topic box on this page.
 local loose={};local first=math.huge
 for key,o in pairs(page.args)do
  if o.type~='group'or o.inline and not namedInline(o)then
   loose[key]=o;first=math.min(first,o.order or 0);page.args[key]=nil
  end
 end
 if next(loose)then page.args.sectionSettings=section(page.name,first,loose)end
 for _,o in pairs(page.args)do if o.type=='group'and o.inline then decorateInline(o)end end
end
function A.FrameConfiguration(root)
 A.RegisterLMSections();decoratePage(root,'');return root
end
