-- Rectangular pointer routing; primitive geometry, not a native C renderer.
local m=getmetatable(UIParent).__index
-- Native HookScript survives a later SetScript, including AceGUI ClearFocus.
local function install(f,event)
 local base=f.scriptBases and f.scriptBases[event];local hooks=f.scriptHooks and f.scriptHooks[event]
 f.scripts[event]=(base or hooks)and function(...)if base then base(...)end;for _,hook in ipairs(hooks or {})do hook(...)end end or nil
end
function m:SetScript(event,fn)
 self.scriptBases=self.scriptBases or {};self.scriptBases[event]=fn;install(self,event)
end
function m:HookScript(event,fn)
 self.scriptBases=self.scriptBases or {};self.scriptHooks=self.scriptHooks or {}
 if not self.scriptHooks[event]then self.scriptBases[event]=self.scripts[event];self.scriptHooks[event]={}end
 table.insert(self.scriptHooks[event],fn);install(self,event)
end
local anchors={TOPLEFT={0,1},TOP={.5,1},TOPRIGHT={1,1},LEFT={0,.5},CENTER={.5,.5},RIGHT={1,.5},BOTTOMLEFT={0,0},BOTTOM={.5,0},BOTTOMRIGHT={1,0}}
function m:SetPoint(point,anchor,relative,x,y)
 if type(anchor)=='number'then y=relative;x=anchor;anchor=self.parent;relative=point
 elseif type(relative)=='number'then y=x;x=relative;relative=point end
 if type(anchor)=='string'then anchor=_G[anchor]end
 anchor=anchor or self.parent or UIParent;relative=relative or point
 self.points=self.points or {};self.points[point]={point,anchor,relative,x or 0,y or 0}
end
function m:ClearAllPoints()self.points={}end
local function axis(constraints,size)
 if #constraints==0 then return end
 local a=constraints[1]
 for i=2,#constraints do local b=constraints[i];if a[1]~=b[1]then size=(b[2]-a[2])/(b[1]-a[1]);break end end
 return a[2]-a[1]*size,size
end
function InputRect(f,seen)
 if f==UIParent then return 0,0,1920,1080 end
 seen=seen or {};assert(not seen[f],'cyclic input anchors');seen[f]=true
 local xs,ys={},{}
 for _,p in pairs(f.points or {})do
  local chain={};for k,v in pairs(seen)do chain[k]=v end
  local x,y,w,h=InputRect(p[2],chain);if x then local a,b=anchors[p[1]],anchors[p[3]];xs[#xs+1]={a[1],x+b[1]*w+p[4]};ys[#ys+1]={a[2],y+b[2]*h+p[5]}end
 end
 local x,w=axis(xs,f:GetWidth());local y,h=axis(ys,f:GetHeight());return x,y,w,h
end
local ranks={BACKGROUND=0,LOW=1,MEDIUM=2,HIGH=3,DIALOG=4,FULLSCREEN=5,FULLSCREEN_DIALOG=6,TOOLTIP=7}
function InputHit(x,y)
 local best,rank,level,order
 for i=InputFrameStart,#Frames do local f=Frames[i]
  if f:IsVisible()and(f.mouseEnabled==true or f.mouseEnabled~=false and(f.kind=='Button'or f.kind=='EditBox'))then
   local left,bottom,w,h=InputRect(f)
   if left and x>=left and x<=left+w and y>=bottom and y<=bottom+h then
    local r,l=ranks[f:GetFrameStrata()],f:GetFrameLevel()
    if not best or r>rank or r==rank and(l>level or l==level and i>order)then best,rank,level,order=f,r,l,i end
   end
  end
 end
 return best
end
function InputClick(edit,fx)
 local x,y,w,h=InputRect(edit);assert(w>0 and h>0,'nonempty editable rectangle')
 local target=InputHit(x+w*(fx or .5),y+h*.5)
 if target and target:GetScript('OnMouseDown')then target:GetScript('OnMouseDown')(target,'LeftButton')end
 -- Default native EditBox pointer behavior; selection is tested separately.
 if target and target.kind=='EditBox'then target:SetFocus()end
 return target
end
function m:HighlightText(first,last)self.selection={first or 0,last or #(self:GetText())}end
function InputType(edit,text)
 if not edit:HasFocus()then return false end
 local value=edit:GetText();local range=edit.selection
 if range then value=value:sub(1,range[1])..text..value:sub(range[2]+1);edit.selection=nil else value=value..text end
 edit:SetText(value);return true
end
