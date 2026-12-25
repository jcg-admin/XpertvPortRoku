function SafeStr(value as Dynamic) as String
    if value = invalid then return ""
    return value.ToStr()
end function
function BuildPlayerMenuRows() as Object
    return [{id: "audio", hasSub: true}]
end function
function GetSubListForMode(mode as String) as Object
    return [{kind: "native", trackId: m.inputId, idx: 0, varIdx: 0, mediaCode: "", label: "Spanish"}]
end function
sub RenderPlayerMenu()
    m.renders = m.renders + 1
    m.menuAudioKey = AudioMenuKey(GetSubListForMode("audio"))
end sub
sub ApplySubItemChoice(mode as String, item as Object)
    m.applied.Push(item.trackId)
end sub
sub Main()
    m.failures = 0
    m.renders = 0
    m.applied = []
    m.menuOpen = true
    m.menuCursor = 0
    m.menuSubCursor = 0
    m.menuSubMode = "audio"
    m.menuAudioDirty = false
    m.osdMode = "vod"
    m.vodGen = 7
    m.liveGen = 3
    m.audioMenuPlaybackSerial = 2
    m.vodVariantIdx = 0
    m.vodUrlIdx = 0
    m.tsAudioTracks = invalid
    m.video = {content: {}}
    m.inputId = "producer-a"
    RenderPlayerMenu()
    m.inputId = "producer-b"
    check_value("First stale confirmation consumed", true, HandleMenuKey("OK"))
    check_value("First producer replacement does not commit", 0, m.applied.Count())
    m.inputId = "producer-c"
    check_value("Second stale confirmation consumed", true, HandleMenuKey("OK"))
    check_value("Second producer replacement does not commit", 0, m.applied.Count())
    check_value("Each change redraws once", 3, m.renders)
    m.video.content = invalid
    check_value("Unloaded content confirmation consumed", true, HandleMenuKey("OK"))
    check_value("Stable intent cannot apply to missing content", 0, m.applied.Count())
    m.video.content = {}
    check_value("Stable confirmation is handled", true, HandleMenuKey("OK"))
    check_value("Only one stable choice is applied", 1, m.applied.Count())
    if m.applied.Count() = 1 then check_value("Latest exact identity applied", "producer-c", m.applied[0])
    print "FAILURES="; m.failures
end sub
