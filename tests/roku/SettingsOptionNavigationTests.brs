sub HighlightSettings()
    m.highlights += 1
end sub
sub ActivateSetting()
    m.activated = m.idx
end sub
sub RetireBridgePing()
    m.retired += 1
end sub
sub Main()
    m.failures = 0
    m.highlights = 0
    m.retired = 0
    m.top = {action:""}
    m.labels = [{visible:true},{visible:true},{visible:true},{visible:false},{visible:true}]
    m.idx = 2
    handled = onKeyEvent("down",false)
    check_value("Release is neither handled nor changes highlight",true,not handled and m.idx = 2 and m.highlights = 0)
    handled = onKeyEvent("down",true)
    check_value("Down skips hidden option",true,handled and m.idx = 4 and m.highlights = 1)
    handled = onKeyEvent("down",true)
    check_value("Last option does not wrap or redraw",true,handled and m.idx = 4 and m.highlights = 1)
    handled = onKeyEvent("up",true)
    check_value("Up skips hidden option",true,handled and m.idx = 2 and m.highlights = 2)
    m.labels[3].visible = true
    handled = onKeyEvent("down",true)
    check_value("Visible option is selectable again",true,handled and m.idx = 3 and m.highlights = 3)
    handled = onKeyEvent("OK",true)
    check_value("OK activates selected index unchanged",true,handled and m.activated = 3)
    released = onKeyEvent("back",false)
    check_value("Releasing Back does not close Settings",true,not released and m.top.action = "")
    handled = onKeyEvent("back",true)
    check_value("Back closes autonomous Settings without Bridge work",true,handled and m.retired = 0 and m.top.action = "close")
    m.top.action = ""
    handled = onKeyEvent("back",true)
    check_value("A reopened Settings can emit its close action again",true,handled and m.retired = 0 and m.top.action = "close")
    m.labels[1].visible = false
    m.labels[2].visible = false
    handled = onKeyEvent("up",true)
    check_value("Consecutive hidden options are skipped",true,handled and m.idx = 0 and m.highlights = 4)
    print "FAILURES="; m.failures
end sub
