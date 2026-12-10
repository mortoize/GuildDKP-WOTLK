"""Read unchanged 3.3.5 FrameXML; provide only its C scroll-range primitive."""
from pathlib import Path
REFERENCE=Path(__file__).parent/'IntegrationFixtures/UIPanelTemplates335.lua'
text=REFERENCE.read_text(encoding='utf-8-sig')
NATIVE=text[text.index('function ScrollFrame_OnLoad'):text.index('function EditBox_HandleTabbing')]
def load_scrolling(lua):
    lua.execute('''floor=math.floor
local m=getmetatable(UIParent).__index
function m:GetVerticalScrollRange()return math.max(0,(self.scrollChild and self.scrollChild:GetHeight()or 0)-self:GetHeight())end
''')
    lua.execute(NATIVE)
