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
sub ApplyScreenFormat()
    m.formats = m.formats + 1
end sub
sub Main()
    m.failures = 0
    m.menuCloses = 0
    m.formats = 0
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
    check_value("Current fullscreen notice restores geometry and format", true, m.playerBg.width = 1920 and m.formats = 1)
    print "FAILURES="; m.failures.ToStr()
end sub
