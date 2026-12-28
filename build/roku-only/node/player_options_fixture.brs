function BuildPlayerMenuRows() as Object
    return m.rows
end function
function GetSubListForMode(mode as String) as Object
    return [{id:"track",active:true}]
end function
function AudioMenuKey(rows as Object) as String
    return "fixture"
end function
sub RenderPlayerMenu()
end sub
sub QuickCycleRow(id as String, delta as Integer)
end sub
sub ApplySubItemChoice(mode as String, chosen as Object)
end sub
sub Main()
    m.failures = 0
    m.top = {menuOpen:true}
    m.menuOpen = true
    m.menuSubMode = "audio"
    m.menuSubCursor = 0
    m.menuCursor = 0
    m.rows = [{id:"audio",hasSub:true}]
    handled = HandleMenuKey("options")
    check_value("Options closes audio submenu and parent", false, m.top.menuOpen)
    m.menuOpen = true
    m.top.menuOpen = true
    m.menuSubMode = ""
    m.rows = []
    handled = HandleMenuKey("options")
    check_value("Options closes a menu even if rows have disappeared", false, m.top.menuOpen)
    m.menuOpen = true
    m.top.menuOpen = true
    m.menuSubMode = "audio"
    m.rows = [{id:"audio",hasSub:true}]
    handled = HandleMenuKey("back")
    check_value("Back returns to the menu parent", "", m.menuSubMode)
    check_value("Back keeps the parent menu open", true, m.top.menuOpen)
    if CheckMenuPauseOwner() then CheckMenuPauseAdmission()
    print "FAILURES="; m.failures.ToStr()
end sub

sub CheckMenuPauseAdmission()
    m.menuSubMode = ""
    m.rows = [{id:"playpause"}]
    m.osdMode = "vod"
    m.vodIgnoreTerminal = true
    m.vodSourceInstalled = false
    m.video = {state:"playing", control:"stop", content:{kind:"retired"}}
    handled = HandleMenuKey("play")
    check_value("Menu Play consumes the key without pausing a retired renderer", true, handled and m.video.control = "stop")
    m.vodSourceInstalled = true
    m.video.state = "finished"
    m.video.control = "stop"
    handled = HandleMenuKey("OK")
    check_value("Menu pause row does not command finished content", true, handled and m.video.control = "stop")
    m.video.state = "paused"
    handled = HandleMenuKey("OK")
    check_value("Menu pause row resumes an owned paused renderer", true, handled and m.video.control = "resume")
end sub
