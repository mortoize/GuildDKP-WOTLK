-- Deterministic rectangular hit ordering for these unprotected addon frames.
-- This models strata/level/visibility/mouse/anchors, not the native WoW renderer.
local ranks={BACKGROUND=0,LOW=1,MEDIUM=2,HIGH=3,DIALOG=4,FULLSCREEN=5,FULLSCREEN_DIALOG=6,TOOLTIP=7}
local anchors={TOPLEFT={0,1},TOP={.5,1},TOPRIGHT={1,1},LEFT={0,.5},CENTER={.5,.5},RIGHT={1,.5},BOTTOMLEFT={0,0},BOTTOM={.5,0},BOTTOMRIGHT={1,0}}
function NativeHitRect(f,seen)
 if f==UIParent then return 0,0,1920,1080 end
 seen=seen or {};assert(not seen[f],'cyclic hit-test anchor');seen[f]=true
 local p,anchor,relative,x,y=f:GetPoint();if not p then return end
 local left,bottom,width,height=NativeHitRect(anchor,seen);if not left then return end
 local own,other=assert(anchors[p],p),assert(anchors[relative],relative)
 local w,h=f:GetSize();return left+other[1]*width+(x or 0)-own[1]*w,bottom+other[2]*height+(y or 0)-own[2]*h,w,h
end
function NativeLayerHit(x,y)
 local best,layer,level,order
 for i,f in ipairs(Frames)do
  if (f.kind=='Button'or f.kind=='CheckButton'or f.kind=='Frame'or f.kind=='EditBox')and f:IsVisible()and (f.mouseEnabled==true or f.mouseEnabled~=false and (f.kind=='Button'or f.kind=='CheckButton'or f.kind=='EditBox'))then
   local left,bottom,w,h=NativeHitRect(f)
   if left and x>=left and x<=left+w and y>=bottom and y<=bottom+h then
    local s,l=ranks[f:GetFrameStrata()],f:GetFrameLevel()
    if not best or s>layer or s==layer and (l>level or l==level and i>order)then best,layer,level,order=f,s,l,i end
   end
  end
 end
 return best
end
function HitPoint(f,fx,fy)local x,y,w,h=NativeHitRect(f);return x+w*(fx or .5),y+h*(fy or .5)end
