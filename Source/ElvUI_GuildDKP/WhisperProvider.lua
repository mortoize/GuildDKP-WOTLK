local _,A=...
local W=type(LibStub)=="table" and LibStub.GetLibrary and LibStub:GetLibrary("LibMortoizeWhisper-1.0",true)
if not W then return end
A.whisper=W
local p={apiVersion=1,id="dkp",module="DKP",version=A.version,roots={"?dkp"},
    title={enUS="DKP balance and bank",huHU="DKP-egyenleg és bank"}}
p.status=function() return A.settings and not A.sim and "ready" or "unavailable" end
p.help=function(ctx,topic)
    if topic and topic~="link" then return {W:T("Topic not found. Use ?help dkp.","Nincs ilyen téma. Használd: ?help dkp.",ctx.language)} end
    local request=W:T("?dkp link MainName - bank link request; officer approval required.","?dkp link Mainnév - DKP-bankkérelem; officer jóváhagyása szükséges.",ctx.language)
    if topic=="link" then return {request} end
    return {W:T("?dkp - your net/gross balance and DKP bank.","?dkp - saját nettó/bruttó egyenleg és DKP-bank.",ctx.language),
        W:T("?dkp CharacterName - another character's balance.","?dkp Karakternév - másik karakter egyenlege.",ctx.language),request}
end
p.execute=function(ctx,root,arg)
    if not ctx.character then return W:Notice(ctx.sender,W:T("Only local-realm characters are supported.","Csak azonos realmű karakter támogatott.",ctx.language)) end
    local command
    local verb,target=arg:match("^(%S+)%s+(%S+)$")
    if verb and verb:lower()=="link" then
        if not A.CharacterName(target) then return W:Notice(ctx.sender,W:T("Use ?dkp link MainName.","Használat: ?dkp link Mainnév.",ctx.language)) end
        command="?main "..target
    elseif arg=="" or not arg:find("%s") then command="?dkp"..(arg~="" and " "..arg or "")
    else return W:Notice(ctx.sender,W:T("Use ?dkp [CharacterName] or ?dkp link MainName.","Használat: ?dkp [Karakternév] vagy ?dkp link Mainnév.",ctx.language)) end
    local _,reason=A.HandleQuery("CHAT_MSG_WHISPER",command,ctx.character,true)
    if reason=="COOLDOWN" then W:Notice(ctx.sender,W:T("Please wait five seconds before another DKP request.","A következő DKP-kérés előtt várj öt másodpercet.",ctx.language)) end
end
W:RegisterProvider(p);A.whisperProvider=true
function A.WhisperMainOutcome(req,approved)
    if not req.whisperNotify or req.whisperNotified then return end
    local text=approved and W:T("Your DKP-bank link request was approved.","A DKP-bankkapcsolási kérelmedet jóváhagyták.") or
        W:T("Your DKP-bank link request was rejected. Contact the DKP operator.","A DKP-bankkapcsolási kérelmedet elutasították. Keresd a DKP-kezelőt.")
    if W:Outcome(req.whisperNotify,text) then req.whisperNotified=true end
end
