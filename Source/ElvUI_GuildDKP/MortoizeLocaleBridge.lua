-- Original 3.3.5a locale and EC adapter. No collector locale mutation.
local ADDON,NS=...
local L=_G["ElvUI_GuildDKP_DocumentationLocale"]
local A=NS
if not A then return end
L.legacySelection=function()return nil end
L.rootKey="mortoizeGuildDKP";L.helpKey="documentation"
L.standalone=false
L.title="|cff76b8e7Mortoize's|r |cffd7b56dGuildDKP|r"
A.DocumentationLocale=L
local function text(en,hu,language)return L:Text(en,hu,language)end
local function branch()return L:Language()=="huHU"and"hu"or"en"end
local function open(first,second)return L:OpenHelp(first==A and second or first)end
local oldLanguage=A.Language
local legacyCharacters={}
L.prepareLegacy=function()
 local db=ElvUI_MortoizeGuildDKPDB
 for key,record in pairs(db and db.characters or{})do
  if type(record)=="table"and type(record.settings)=="table"then legacyCharacters[key]=record.settings.uiLanguage end
 end
end
L.legacySelection=function()
 local key=(GetRealmName()or"").."/"..(UnitName("player")or"")
 return legacyCharacters[key]
end
L.legacyReady=function()return UnitName("player")~=nil end
A.Language=function(announcement)
 if announcement and A.settings and A.settings.announcementLanguage then return L:Resolve(A.settings.announcementLanguage)=="huHU"and"HU"or"EN"end
 return branch()=="hu"and"HU"or"EN"
end
A.Text=function(hu,en,announcement)
 local language=announcement and A.settings and A.settings.announcementLanguage
 return text(en,hu,language)
end
local prior=A.LocalizeText
A.LocalizeText=function(value,announcement)
 local language=announcement and A.settings and A.settings.announcementLanguage
 return L:Source(prior and prior(value,announcement)or value,language)
end
A.OpenDocumentation=open
L.changed=function()if A.RefreshLocaleFonts then A.RefreshLocaleFonts()end end
L.announcementOption=function(order)
 local option=L:LanguageOption(order)
 option.name=function()return L:Source("Announcements / Üzenetek nyelve")end
 option.get=function()return L:Normalize(A.settings and A.settings.announcementLanguage,true)or L:Selection()end
 option.set=function(_,v)if L:Normalize(v,true)then A.Prefs().announcementLanguage=v;L:Notify()end end
 return option
end
local function wrap(object,name)
 local old=object and object[name]
 if type(old)~="function"then return end
 object[name]=function(...)
  local function pack(...)return{n=select("#",...),...}end
  local result=pack(old(...));L:InstallOptions();return unpack(result,1,result.n)
 end
end
for _,name in ipairs({"InstallOptions","BuildOptions","InsertOptions","RebuildOptions","RegisterOptions"})do wrap(A,name)end
L:Start()
