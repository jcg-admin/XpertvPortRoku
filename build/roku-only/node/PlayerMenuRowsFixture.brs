function GetAudioChoices() as Object
    return m.audio
end function
function GetSubChoices() as Object
    return [{label:"Off",active:true},{label:"SRT"}]
end function
function GetQualityChoices() as Object
    return [{label:"720p"},{label:"1080p HDMI",shortLabel:"1080p",active:true}]
end function
function ScreenFormats() as Object
    return [{name:"Original"}]
end function
function SubSizeConfigs() as Object
    return [{name:"Normal"}]
end function
function SafeStr(value as Dynamic) as String
    if value = invalid then return ""
    return value.ToStr()
end function
function Tern(flag as Boolean, yes as String, no as String) as String
    if flag then return yes
    return no
end function
sub Main()
    m.failures = 0
    m.audio = [{label:"English"},{label:"Español",active:true}]
    m.menuMode = "live"
    m.top = {isFavorite:true}
    m.screenModeIdx = 0
    m.subLangIdx = -1
    m.nativeSubTrack = ""
    rows = BuildPlayerMenuRows()
    check_value("Live keeps guide, favorites and exit without quality", true, rows.Count() = 6 and rows[0].id = "guide" and rows[4].id = "fav" and rows[5].id = "exit")
    check_value("Live rows summarize chosen audio and available captions", true, rows[1].val = "Español (2)" and rows[2].val = "Apagados (1 disp.)")
    check_value("Favorite state does not depend on a star glyph", "En Favoritos", rows[4].val)
    m.menuMode = "vod"
    m.video = {state:"paused"}
    m.subSizeIdx = 0
    m.subOffset = 0.5
    rows = BuildPlayerMenuRows()
    check_value("VOD begins with resume and quality while paused", true, rows.Count() = 7 and rows[0].id = "playpause" and rows[0].val = "Reanudar" and rows[1].id = "quality")
    check_value("Quality summary uses active short label and candidate count", "1080p (2 disp.)", rows[1].val)
    check_value("VOD exposes subtitle settings, screen layout and exit", true, rows[4].id = "subcfg" and rows[5].val = "Original" and rows[6].id = "exit")
    m.video.state = "playing"
    m.audio = []
    rows = BuildPlayerMenuRows()
    check_value("Playing exposes pause and default audio if no row is active", true, rows[0].val = "Pausar" and rows[2].val = "Por defecto")
    print "FAILURES="; m.failures.ToStr()
end sub
