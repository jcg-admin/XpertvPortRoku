function LangName(value as String) as String
    return value
end function
function GetSubListForMode(mode as String) as Object
    if mode = "subs" then return GetSubChoices()
    return [{kind:"none",label:"Por defecto",active:true}]
end function
function AudioMenuKey(items as Object) as String
    return "audio"
end function
sub RememberSubtitleMenu()
end sub
sub RenderPlayerMenu()
end sub
function CreateCaptionBadgeNode(kind as String) as Object
    child = {kind:kind}
    m.children.Push(child)
    return child
end function
function FormatMenuText(text as String, size as Integer, bold as Boolean) as Object
    return {}
end function
function Tern(flag as Boolean, yes as Dynamic, no as Dynamic) as Dynamic
    if flag then return yes
    return no
end function
function THEME_ACCENT() as String
    return "0x39BBFFFF"
end function
function THEME_ACCENT_LT() as String
    return "0xA4DEFFFF"
end function
function THEME_MUTED() as String
    return "0x94A3B8FF"
end function
function CaptionBadgeField(field as String) as Boolean
    return m.DoesExist(field)
end function
sub SubOff()
end sub
sub FlashAV(message as String)
end sub
sub LoadSub(url as String)
end sub
function HasCaptionBadge(text as String) as Boolean
    m.playerMenu.children = []
    RenderTrackPanel()
    for each child in m.playerMenu.children
        if child.text = text then return true
    end for
    return false
end function
sub Main()
    m.failures = 0
    m.osdMode = "vod"
    m.menuMode = "vod"
    m.top = {}
    m.screenModeIdx = 0
    m.subSizeIdx = 0
    m.subOffset = 0
    m.menuSubMode = "subs"
    m.menuSubCursor = 0
    m.subLangIdx = -1
    m.nativeSubTrack = ""
    m.vodSourceInstalled = true
    m.vodSubs = []
    m.playerMenu = {children:[],CreateChild:CreateCaptionBadgeNode}
    m.video = {HasField:CaptionBadgeField,availableSubtitleTracks:[]}
    check_value("Missing native mode cannot produce confirmed Off badge", true, not HasCaptionBadge("APAGADOS") and BuildPlayerMenuRows()[3].val = "Sin selección confirmada")
    ApplySubChoice({kind:"off",label:"Apagar"})
    check_value("Explicit local Off with unknown native mode is requested not confirmed", true, HasCaptionBadge("SOLICITADO") and not HasCaptionBadge("APAGADOS") and BuildPlayerMenuRows()[3].val = "Apagado solicitado")
    m.video.globalCaptionMode = "Off"
    check_value("Explicit native Off is confirmed in the panel", true, HasCaptionBadge("APAGADOS"))
    m.vodSubs = [{url:"fixture.srt",lang:"es"}]
    ApplySubChoice({kind:"srt",idx:0,url:"fixture.srt",label:"Español"})
    check_value("Selected local caption is distinct from native Off", true, HasCaptionBadge("ELEGIDA") and not HasCaptionBadge("APAGADOS"))
    m.srtTask = {}
    check_value("Pending local caption is loading rather than selected", true, HasCaptionBadge("CARGANDO") and not HasCaptionBadge("ELEGIDA"))
    print "FAILURES=";m.failures
end sub

function GetAudioChoices() as Object
    return [{kind:"none",label:"Por defecto",active:true}]
end function
function GetQualityChoices() as Object
    return []
end function
function ScreenFormats() as Object
    return [{name:"Original"}]
end function
function SubSizeConfigs() as Object
    return [{name:"Normal"}]
end function
