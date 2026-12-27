function ModeNotice() as String
    return m.mode
end function
function SafeStr(value as Dynamic) as String
    if value = invalid then return ""
    return value.ToStr()
end function
sub ClosePlayerMenu()
    m.menuCloses = m.menuCloses + 1
end sub
sub Main()
    m.failures = 0
    m.menuCloses = 0
    m.screenModeIdx = 1
    m.videoFrame = {}
    m.top = {displayMode:"fullscreen"}
    m.playerBg = {width:1920}
    m.video = {}
    m.osd = {}
    m.liveOsd = {}
    m.liveStatus = {}
    m.spinner = {}
    m.playbackStatus = {}
    OnDisplayMode({GetData:ModeNotice,mode:"embedded"})
    check_value("Superseded embedded notice does not close fullscreen menu", 0, m.menuCloses)
    check_value("Superseded embedded notice does not shrink fullscreen player", 1920, m.playerBg.width)
    m.menuCloses = 0
    m.top.displayMode = "embedded"
    OnDisplayMode({GetData:ModeNotice,mode:"embedded"})
    check_value("Current embedded notice closes the obsolete fullscreen menu", 1, m.menuCloses)
    m.top.displayMode = "fullscreen"
    OnDisplayMode({GetData:ModeNotice,mode:"fullscreen"})
    check_value("Current fullscreen notice restores geometry and format", true, m.playerBg.width = 1920 and m.video.width = 2208 and m.video.height = 1242)
    check_value("Fullscreen clips zoomed video to the 1080p viewport", true, m.videoFrame.clippingRect[2] = 1920 and m.videoFrame.clippingRect[3] = 1080 and m.video.translation[0] = -144)
    m.top.displayMode = "embedded"
    OnDisplayMode({GetData:ModeNotice, mode:"embedded"})
    check_value("Embedding resets geometry without losing user zoom selection", true, m.video.width = 1044 and m.videoFrame.clippingRect[2] = 1044 and m.screenModeIdx = 1)
    ApplyScreenFormat()
    check_value("Fullscreen zoom does not override the embedded layout", 1044, m.video.width)
    m.top.displayMode = "fullscreen"
    m.screenModeIdx = 99
    OnDisplayMode({GetData:ModeNotice, mode:"fullscreen"})
    check_value("Invalid stored zoom uses the original fullscreen format", true, m.screenModeIdx = 0 and m.video.width = 1920 and m.video.height = 1080)
    print "FAILURES="; m.failures.ToStr()
end sub
