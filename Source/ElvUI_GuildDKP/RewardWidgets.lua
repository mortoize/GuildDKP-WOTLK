local function __m(value) local L=_G["ElvUI_GuildDKP_DocumentationLocale"];return L and L:Source(value)or value end
local _,A=...
local T=A.Text
local function label(parent,value)
 local f=parent:CreateFontString(nil,'OVERLAY','GameFontNormalSmall');A.StyleFont(f);f:SetJustifyH('LEFT');f:SetText(value or '');return f
end
local function button(parent,caption,callback)
 local b=CreateFrame('Button',nil,parent);b:SetSize(90,24);A.StyleControl(b,'button');b.caption=label(b,caption);b.caption:SetPoint('CENTER');b:SetScript('OnClick',callback);return b
end
local function number(parent,callback)
 local b=CreateFrame('EditBox',nil,parent);b:SetSize(100,24);b:SetAutoFocus(false);b:SetMaxLetters(10);A.StyleControl(b,'edit')
 b:SetScript('OnEscapePressed',function(self)self:ClearFocus()end)
 b:SetScript('OnEnterPressed',function(self)self:ClearFocus()end)
 b:SetScript('OnEditFocusLost',function(self)if not self.filling then callback(self:GetText(),self)end end)
 return b
end
local function value(field,text)field.filling=true;field:SetText(text);field.filling=nil end
local function widgetLevels(root)
 local parent=root.GetParent and root:GetParent()
 if parent and parent.GetFrameLevel then root:SetFrameLevel(parent:GetFrameLevel()+1)end
 local function visit(frame)
  if not frame.GetChildren then return end
  for _,child in ipairs({frame:GetChildren()})do
   if child~=frame.backdrop then child:SetFrameLevel(frame:GetFrameLevel()+1);if child.kind=='EditBox'or child.GetObjectType and child:GetObjectType()=='EditBox'then A.SyncEditBackdrop(child)end;visit(child)end
  end
 end
 visit(root)
end
local function changed()if A.NotifyBidderConfiguration then A.NotifyBidderConfiguration(true)end end
local gridDrafts=setmetatable({},{__mode='k'})
A.activeConsumableGrids=setmetatable({},{__mode='k'})
function A.ConsumableStageDraft(item,mode)
 local scoped=item~=nil;local state=A.AdminForm;local policy=A.RaidTemplateEditor().modes[mode or state.mode];item=item or state.consumable
 if scoped then
  gridDrafts[policy]=gridDrafts[policy]or {};local d=gridDrafts[policy][item]
  if not d then local rule=policy.consumables and policy.consumables[item];d={policy=policy,item=item,stages=A.Copy(rule and rule.stages or {{count=0,dkp=0},{count=11,dkp=10},{count=21,dkp=20}})};gridDrafts[policy][item]=d end
  return d
 end
 local d=A.consumableStageDraft
 if not d or d.policy~=policy or d.item~=item then
  local rule=policy.consumables and policy.consumables[item]
  d={policy=policy,item=item,stages=A.Copy(rule and rule.stages or {{count=0,dkp=0},{count=11,dkp=10},{count=21,dkp=20}})};A.consumableStageDraft=d
 end
 return d
end
function A.SaveStructuredConsumable()
 local d=A.ConsumableStageDraft();local widget=A.activeConsumableWidget
 if widget and widget.frame:IsVisible()then local ok,err=widget:Commit();if not ok then return nil,err end;d=widget:Draft()end
 local rule,err=A.ValidateConsumableRule(d.item,d.stages)
 if not rule then return nil,err end
 d.policy.consumables=d.policy.consumables or {};d.policy.consumables[d.item]=rule;d.stages=A.Copy(rule.stages);changed();return rule
end
function A.CommitConsumableGrids()
 local staged={}
 for widget in pairs(A.activeConsumableGrids)do if widget.frame:IsVisible()then
  local ok,err=widget:Commit();if not ok then return nil,err end
  local d=widget:Draft();local rule,why=A.ValidateConsumableRule(d.item,d.stages);if not rule then return nil,why end
  local old=d.policy.consumables and d.policy.consumables[d.item];rule.enabled=not old or old.enabled~=false
  staged[#staged+1]={draft=d,rule=rule}
 end end
 for _,entry in ipairs(staged)do entry.draft.policy.consumables=entry.draft.policy.consumables or {};entry.draft.policy.consumables[entry.draft.item]=entry.rule end
 return true
end
function A.RegisterRewardWidgets()
 local gui=LibStub and LibStub('AceGUI-3.0',true);if not gui then return end
 if not gui:GetWidgetVersion('MortoizeGuildDKPRewardMatrix')then
  gui:RegisterWidgetType('MortoizeGuildDKPRewardMatrix',function()
   local root=CreateFrame('Frame',nil,UIParent);root:Hide();local w={type='MortoizeGuildDKPRewardMatrix',frame=root,rows={},headers={}}
   w.headers[1]=label(root,T('Boss / jutalom','Boss / reward'));w.headers[2]=label(root,__m('Normal'));w.headers[3]=label(root,__m('Heroic'))
   w.enabled={};local update,layout
   for _,kind in ipairs({'NM','HC'})do local key=kind;local c=CreateFrame('CheckButton',nil,root);c:SetSize(22,22);A.StyleControl(c,'check');w.enabled[key]=c
    c:SetScript('OnClick',function(self)local ok,err=w:Commit();if not ok then return A.Message(A.FinanceError(err))end;local t=A.RaidTemplateEditor();if key=='HC'and not A.EncounterDefs[t.raid].heroic then self:SetChecked(false);return end;t.modes[key].enabled=not not self:GetChecked();t.common.enabled=t.modes.NM.enabled or t.modes.HC.enabled;changed()end)
   end
   layout=function(self,width)
    width=math.max(300,width or root:GetWidth()or 650);local split=width*.54;local column=(width-split)/2
    self.headers[1]:SetPoint('TOPLEFT',root,'TOPLEFT',2,-4);self.headers[1]:SetWidth(split-8)
    for i,key in ipairs({'NM','HC'})do local x=split+(i-1)*column
     self.headers[i+1]:SetPoint('TOPLEFT',root,'TOPLEFT',x+26,-4);self.headers[i+1]:SetWidth(column-28);self.enabled[key]:SetPoint('TOPLEFT',root,'TOPLEFT',x,0)
    end
    local count=0;for i,row in ipairs(self.rows)do if row.active then count=count+1;row.caption:SetPoint('TOPLEFT',root,'TOPLEFT',2,-31-(i-1)*30);row.caption:SetWidth(split-12)
     for j,key in ipairs({'NM','HC'})do row[key]:SetPoint('TOPLEFT',root,'TOPLEFT',split+(j-1)*column+4,-25-(i-1)*30);row[key]:SetWidth(math.max(60,column-12))end
    end end;self:SetHeight(32+count*30)
   end
   update=function(self)
    local t=A.RaidTemplateEditor();self.context=t;if not t.common.enabled then t.modes.NM.enabled=false;t.modes.HC.enabled=false end;local defs={{key='boss',name=T('Alap bossjutalom','Default boss reward')},{key='finish',name=T('Raid záróbónusz','Completion bonus')}}
    for _,boss in ipairs(A.EncounterDefs[t.raid].bosses)do defs[#defs+1]={boss=boss,name=boss}end
    local allowHC=A.EncounterDefs[t.raid].heroic;if allowHC then self.enabled.HC:Enable();self.enabled.HC:SetAlpha(1)else self.enabled.HC:Disable();self.enabled.HC:SetAlpha(.35)end
    self.headers[3]:SetText(A.EncounterDefs[t.raid].heroic and __m('Heroic')or T('Nincs Heroic','No Heroic'))
    for _,key in ipairs({'NM','HC'})do self.enabled[key]:SetChecked(t.common.enabled and t.modes[key].enabled==true or false)end
    for i,def in ipairs(defs)do
     local row=self.rows[i]
     if not row then
      row={caption=label(root)};self.rows[i]=row
      for _,kind in ipairs({'NM','HC'})do local key=kind;row[key]=number(root,function(text,field)
       local current=A.RaidTemplateEditor();local policy=current.modes[key];local d=row.definition
       if key=='HC'and not A.EncounterDefs[current.raid].heroic then value(field,d.boss and (policy.bossValues[d.boss]or '')or policy[d.key]or 0);return end
       if d.boss and A.Trim(text)==''then policy.bossValues[d.boss]=nil
       else local n=A.Number(text,0,1000000000);if not n then value(field,d.boss and (policy.bossValues[d.boss]or '')or policy[d.key]or 0);return A.Message(A.FinanceError('INVALID_AMOUNT'))end
        if d.boss then policy.bossValues[d.boss]=n else policy[d.key]=n end
       end;changed()
      end)end
     end
     row.definition=def;row.active=true;row.caption.mgdkpNoTranslation=def.boss~=nil;row.caption:SetText(def.name);row.caption:Show()
     for _,key in ipairs({'NM','HC'})do local policy=t.modes[key];policy.bossValues=policy.bossValues or {};value(row[key],tostring(def.boss and (policy.bossValues[def.boss]or '')or policy[def.key]or 0));row[key]:Show();if key=='HC'then row[key]:EnableMouse(allowHC);row[key]:SetAlpha(allowHC and 1 or .35)end end
    end
    for i=#defs+1,#self.rows do local row=self.rows[i];row.active=nil;row.caption:Hide();row.NM:Hide();row.HC:Hide()end
    layout(self)
   end
   w.Commit=function(self)
    local t=A.RaidTemplateEditor();if t~=self.context then return nil,'CONFLICT'end
    local edits={}
    for _,row in ipairs(self.rows)do if row.active then for _,key in ipairs({'NM','HC'})do
     if key~='HC'or A.EncounterDefs[t.raid].heroic then
      local raw=A.Trim(row[key]:GetText());local n=raw~=''and A.Number(raw,0,1000000000)or nil
      if (raw~=''and not n)or (raw==''and not row.definition.boss)then return nil,'INVALID_AMOUNT'end
      edits[#edits+1]={mode=key,definition=row.definition,value=n}
     end
    end end end
    for _,edit in ipairs(edits)do local policy=t.modes[edit.mode];if edit.definition.boss then policy.bossValues[edit.definition.boss]=edit.value else policy[edit.definition.key]=edit.value end end
    return true
   end
   w.OnAcquire=function(self)A.activeRewardMatrix=self;update(self)end
   w.OnRelease=function(self)if A.activeRewardMatrix==self then A.activeRewardMatrix=nil end;for _,row in ipairs(self.rows)do for _,key in ipairs({'NM','HC'})do row[key].filling=true;row[key]:ClearFocus();row[key].filling=nil end end end
   w.SetText=function(self)A.activeRewardMatrix=self;update(self)end;w.OnWidthSet=layout;w.SetFont=function()end;w.SetFontObject=function()end
   root:SetScript('OnShow',function()widgetLevels(root)end)
   return gui:RegisterAsWidget(w)
  end,1)
 end
 if not gui:GetWidgetVersion('MortoizeGuildDKPConsumableStages')then
  gui:RegisterWidgetType('MortoizeGuildDKPConsumableStages',function()
   local root=CreateFrame('Frame',nil,UIParent);root:Hide();local w={type='MortoizeGuildDKPConsumableStages',frame=root,rows={}}
   w.Draft=function(self)return A.ConsumableStageDraft(self.item,self.mode)end
   w.headers={label(root,T('Minimum darab','Minimum count')),label(root,T('Maximum darab','Maximum count')),label(root,'DKP')};local update,layout
   w.add=button(root,T('Új lépcső','Add stage'),function()
    local ok,err=w:Commit();if not ok then return A.Message(A.FinanceError(err))end;local d=w:Draft();if #d.stages>=30 then return end
    local last=d.stages[#d.stages]or {count=-10,dkp=0};d.stages[#d.stages+1]={count=last.count+10,dkp=last.dkp};update(w)
   end)
   layout=function(self,width)
    width=math.max(300,width or root:GetWidth()or 650);local col=(width-90)/3
    for i,h in ipairs(self.headers)do h:SetPoint('TOPLEFT',root,'TOPLEFT',4+(i-1)*col,-3);h:SetWidth(col-10)end
    local n=#w:Draft().stages
    for i,row in ipairs(self.rows)do if i<=n then
     row.count:SetPoint('TOPLEFT',root,'TOPLEFT',4,-25-(i-1)*30);row.count:SetWidth(col-12)
     row.maximum:SetPoint('TOPLEFT',root,'TOPLEFT',4+col,-31-(i-1)*30);row.maximum:SetWidth(col-12)
     row.dkp:SetPoint('TOPLEFT',root,'TOPLEFT',4+col*2,-25-(i-1)*30);row.dkp:SetWidth(col-12)
     row.remove:SetPoint('TOPLEFT',root,'TOPLEFT',col*3+4,-25-(i-1)*30);row.remove:SetWidth(82)
    end end
    self.add:SetPoint('TOPLEFT',root,'TOPLEFT',4,-27-n*30);self:SetHeight(58+n*30)
   end
   update=function(self)
    local d=w:Draft();self.context=d;table.sort(d.stages,function(a,b)return a.count<b.count end)
    for i,stage in ipairs(d.stages)do local row=self.rows[i]
     if not row then
      local index=i;row={maximum=label(root)};self.rows[i]=row
      for _,kind in ipairs({'count','dkp'})do local key=kind;row[key]=number(root,function(text,field)
       local current=w:Draft();local n=A.Number(text,0,1000000000)
       if not n then value(field,tostring(current.stages[index][key]));return A.Message(A.FinanceError('INVALID_STAGES'))end
       if key=='count'then for j,v in ipairs(current.stages)do if j~=index and v.count==n then value(field,tostring(current.stages[index][key]));return A.Message(A.FinanceError('INVALID_STAGES'))end end end
       current.stages[index][key]=n;update(self)
      end)end
      row.remove=button(root,T('Törlés','Remove'),function()local ok,err=w:Commit();if not ok then return A.Message(A.FinanceError(err))end;local current=w:Draft();if #current.stages>1 then table.remove(current.stages,index);update(self)end end)
     end
     value(row.count,tostring(stage.count));value(row.dkp,tostring(stage.dkp));row.maximum:SetText(d.stages[i+1]and tostring(d.stages[i+1].count-1)or T('Korlátlan','Unlimited'))
     row.count:Show();row.dkp:Show();row.maximum:Show();row.remove:Show()
    end
    for i=#d.stages+1,#self.rows do local row=self.rows[i];row.count:Hide();row.dkp:Hide();row.maximum:Hide();row.remove:Hide()end
    layout(self)
   end
   w.Commit=function(self)
    local d=w:Draft();if d~=self.context then return nil,'CONFLICT'end
    local stages={};for i=1,#d.stages do local row=self.rows[i];local count=A.Number(row.count:GetText(),0,1000000000);local dkp=A.Number(row.dkp:GetText(),0,1000000000);if not count or not dkp then return nil,'INVALID_STAGES'end;stages[#stages+1]={count=count,dkp=dkp}end
    local rule,err=A.ValidateConsumableRule(d.item,stages);if not rule then return nil,err end;d.stages=A.Copy(rule.stages);return true
   end
   w.OnAcquire=function(self)self.item=nil;self.mode=nil;A.activeConsumableWidget=self;A.activeConsumableGrids[self]=true;update(self)end
   w.OnRelease=function(self)A.activeConsumableGrids[self]=nil;if A.activeConsumableWidget==self then A.activeConsumableWidget=nil end;for _,row in ipairs(self.rows)do for _,key in ipairs({'count','dkp'})do row[key].filling=true;row[key]:ClearFocus();row[key].filling=nil end end end
   w.SetText=function(self,text)local item,mode=tostring(text):match('^(%d+)/(%u+)$');if item and (mode=='NM'or mode=='HC')then self.item=tonumber(item);self.mode=mode end;A.activeConsumableWidget=self;self.headers[3]:SetText(__m('DKP · ')..(self.mode=='HC'and __m('Heroic')or __m('Normal')));update(self)end;w.OnWidthSet=layout;w.SetFont=function()end;w.SetFontObject=function()end
   root:SetScript('OnShow',function()widgetLevels(root)end)
   return gui:RegisterAsWidget(w)
  end,1)
 end
end

function A.CommitRewardMatrix()local widget=A.activeRewardMatrix;if widget and widget.frame:IsVisible()then return widget:Commit()end;return true end
