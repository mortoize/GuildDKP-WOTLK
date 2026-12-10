"""Logical matrix rows use actual AceGUI Flow and native SimpleGroup/input widgets."""
from pathlib import Path
import contextlib,io,json,os,re,tempfile,zipfile
from input_surface_fixture import client,ROOT,CORE
OUT=Path(os.environ.get('GUILDDKP_TEST_REPORT_DIR',ROOT/'Development/Live0110Beta3'))
LUA=r'''
local gui=LibStub('AceGUI-3.0');NativeSkin:HookAce3(gui,100);A.RegisterProfileWidgets();local held={};for i=1,20 do held[i]=gui:Create('EditBox')end
local heldProfile={};for i=1,20 do heldProfile[i]=gui:Create('MortoizeGuildDKPProfileInput')end
InputFrameStart=#Frames+1
local host=CreateFrame('Frame',nil,UIParent);host.content=host;host:SetSize(1100,1000);host:SetPoint('TOPLEFT',UIParent,'TOPLEFT',100,-20);host:SetFrameLevel(100);host:Show()
local root=gui:Create('SimpleGroup');root:SetParent(host);root:SetLayout('Flow');root:SetWidth(780);root.frame:SetPoint('TOPLEFT',host,'TOPLEFT',0,0);root.frame:Show()
local library=A.RLRoleOptions().args.templates.args;local opts=(library.body and library.body.args or library).boss.args
Controls={};Rows={};local function value(v)if type(v)=='function'then return v()end;return v end
local function feed(options,parent,path)
 local list={};for k,o in pairs(options)do list[#list+1]={key=k,o=o}end;table.sort(list,function(a,b)return a.o.order<b.o.order end)
 for _,entry in ipairs(list)do local o,key=entry.o,path..entry.key;local w
  if o.type=='group'then
   assert(o.inline and value(o.name)=='','these rows must select native SimpleGroup through AceConfigDialog')
   w=gui:Create('SimpleGroup');w.width='fill';w:SetLayout('Flow');parent:AddChild(w);Rows[key]=w;feed(o.args,w,key..'.')
  else
   if o.type=='input'then w=gui:Create(o.dialogControl);w:SetLabel(value(o.name));w:SetText(o.get());w.userdata.option=o;w:SetDisabled(value(o.disabled))
   else w=gui:Create('Label');w:SetText(value(o.name))end
   w:SetWidth(MatrixUnit*(type(o.width)=='number'and o.width or o.width=='half'and .5 or 1));Controls[key]=w;parent:AddChild(w)
  end
 end
end
local chosen={}
if opts.columns then chosen.switches=opts.switches;chosen.defaults=opts.defaults;chosen.columns=opts.columns;for i=1,3 do chosen['boss'..i]=opts['boss'..i]end
else for _,k in ipairs({'enabledNM','enabledHC','baseNM','baseHC','headerBoss','headerNM','headerHC','boss1','value1NM','value1HC','boss2','value2NM','value2HC','boss3','value3NM','value3HC'})do chosen[k]=opts[k]end end
feed(chosen,root,'');Root=root
function MatrixXY(w)local x,y,width,height=InputRect(w.frame);return x,y,width,height end
if not opts.columns then local _,headerY=MatrixXY(Controls.headerHC);local _,bossY=MatrixXY(Controls.boss1);return headerY,bossY end
'''
def setup(source=None):
 with contextlib.redirect_stdout(io.StringIO()):l=client(source)
 dialog=(CORE.parent/'ElvUI_OptionsUI/Libraries/Ace3/AceConfig-3.0/AceConfigDialog-3.0/AceConfigDialog-3.0.lua').read_text(encoding='utf-8-sig')
 l.globals().MatrixUnit=int(re.search(r'local width_multiplier = (\d+)',dialog).group(1))
 l.execute("ElvUI[1].media.backdropfadecolor={.05,.05,.05,.8}")
 l.execute((ROOT/'Development/tests/input_hit335.lua').read_text(encoding='utf-8-sig'))
 l.execute((CORE.parent/'ElvUI_OptionsUI/Libraries/Ace3/AceGUI-3.0/widgets/AceGUIContainer-SimpleGroup.lua').read_text(encoding='utf-8-sig'))
 return l

def main():
 with tempfile.TemporaryDirectory(prefix='guilddkp-layout-beta2-')as tmp:
  with zipfile.ZipFile(ROOT/'Development/IntegrationFixtures/Mortoizes_GuildDKP_v0.11.0_beta2.zip')as z:z.extractall(tmp)
  old=setup(Path(tmp)/'ElvUI_GuildDKP');before=old.execute(LUA);assert abs(before[0]-before[1])<1,before
 l=setup();l.execute(LUA)
 l.execute(r'''
checks=0;function check(v,m)checks=checks+1;assert(v,m)end
for _,width in ipairs({650,780,1000})do
 Root:SetWidth(width);Root:DoLayout()
 local _,headerY=MatrixXY(Controls['columns.boss']);local last=headerY
 for i=1,3 do
  local prefix='boss'..i..'.';local label=Controls[prefix..'boss'];local normal,heroic=Controls[prefix..'NM'],Controls[prefix..'HC']
  local _,y=MatrixXY(label);check(y<last,'logical row follows the header/preceding row at '..width);last=y
  local nx=MatrixXY(normal);local hx=MatrixXY(heroic);local nh=MatrixXY(Controls['columns.NM']);local hh=MatrixXY(Controls['columns.HC'])
  check(math.abs(nx-nh)<1 and math.abs(hx-hh)<1,'mode columns align with their header at '..width)
  local hit=InputClick(normal.editbox);check(hit==normal.editbox and normal.editbox:HasFocus(),'matrix input still receives pointer focus at '..width)
 end
end
local first=Controls['boss1.NM'];InputClick(first.editbox);first:HighlightText();InputType(first.editbox,'37');A.CommitProfileInputs();check(A.SaveProfile('raid')and A.SelectedProfile('raid').modes.NM.bossValues['Lord Marrowgar']==37,'row input stages and saves the correct English boss')
local second=Controls['boss2.NM'];InputClick(second.editbox);second:HighlightText();InputType(second.editbox,'0');A.CommitProfileInputs();check(A.SaveProfile('raid')and A.SelectedProfile('raid').modes.NM.bossValues['Lady Deathwhisper']==0,'explicit zero is retained in its own row')
check(Controls['boss3.NM']:GetText()=='','untouched blank override remains blank')
LibStub('AceGUI-3.0'):Release(Root);check(not A.ConfigurationHasFocus(),'row container release does not retain a focus owner')
''')
 report={'baseline':'unchanged complete 0.11.0-beta2 ZIP','before':{'heroic_header_y':before[0],'first_boss_y':before[1],'mixed_on_same_flow_row':True},'native_width_multiplier':l.eval('MatrixUnit'),'after':{'checks':l.eval('checks'),'widths':[650,780,1000],'native_simple_groups':True,'mode_columns_aligned':True,'typing_and_atomic_save_passed':True},'model':'native AceGUI Flow, Label, EditBox, SimpleGroup and installed ElvUI skin Lua with primitive frames/rectangular pointer routing','live_client_tested_by_this_script':False}
 OUT.mkdir(exist_ok=True,parents=True);(OUT/'MATRIX_LAYOUT_RESULTS.json').write_text(json.dumps(report,indent=2)+'\n',encoding='utf-8')
 print('PASS',l.eval('checks'),'native Flow matrix row, header, pointer, save and release checks; beta2 mixed-row failure reproduced')
if __name__=='__main__':main()
