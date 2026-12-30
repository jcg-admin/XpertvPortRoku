function FixtureOverlaySender() as Object
    return m.sender
end function
function FixtureOverlayValue() as Dynamic
    return m.value
end function
function FixtureOverlayEvent(sender as Object, value as Dynamic) as Object
    return {sender:sender, value:value, GetRoSGNode:FixtureOverlaySender, GetData:FixtureOverlayValue}
end function
function FixtureSameOverlay(node as Object) as Boolean
    return m.serial = node.serial
end function
sub FixtureFocus(active as Boolean)
    if active and m.visible then m.focusCount++
end sub
sub FixtureHomeAction(action as String)
end sub
sub ShowSetup()
end sub
function v4a24() as Boolean
    return true
end function
sub ResetScene(owner as String)
    m.top = {sessionStale:false}
    m.setupScreen = {busy:false, visible:false}
    m.homeScreen = {visible:true,focusCount:0,start:false,sessionRenewed:true,SetFocus:FixtureFocus,CallFunc:FixtureHomeAction}
    m.settingsScreen = {visible:owner = "settings",serial:1,focusCount:0,SetFocus:FixtureFocus,IsSameNode:FixtureSameOverlay}
    m.debugScreen = {visible:owner = "debug",serial:2,focusCount:0,SetFocus:FixtureFocus,IsSameNode:FixtureSameOverlay}
    m.homeResumePending = false
    m.enteredHome = true
end sub
sub Main()
    m.failures = 0
    ResetScene("settings")
    ShowHome()
    check_value("Renewal does not move focus out of Settings", 0, m.homeScreen.focusCount)
    check_value("Renewal cannot restart catalog behind Settings", false, m.homeScreen.start)
    check_value("Renewal preserves the pending Home resume", true, m.homeResumePending and m.homeScreen.sessionRenewed)
    ' Consume any premature start in RED; the close must generate its own signal.
    m.homeScreen.start = false
    ShowHome()
    m.homeScreen.start = false
    OnSettingsAction(FixtureOverlayEvent(m.settingsScreen,"close"))
    check_value("Closing Settings consumes deferred Home resume", true, m.homeScreen.start and not m.homeResumePending)
    check_value("Closing Settings restores Home focus once", 1, m.homeScreen.focusCount)
    m.homeScreen.start = false
    OnSettingsAction(FixtureOverlayEvent(m.settingsScreen,"close"))
    check_value("Late Settings close cannot restart Home", false, m.homeScreen.start)

    ResetScene("debug")
    ShowHome()
    check_value("Renewal leaves Debug focus unchanged", 0, m.homeScreen.focusCount)
    check_value("Renewal cannot restart catalog behind Debug", false, m.homeScreen.start)
    m.homeScreen.start = false
    OnDebugAction(FixtureOverlayEvent(m.debugScreen,"close"))
    check_value("Closing Debug consumes the resume once", true, m.homeScreen.start and m.homeScreen.focusCount = 1 and not m.homeResumePending)

    ResetScene("debug")
    OnDebugAction(FixtureOverlayEvent(m.debugScreen,"renew"))
    check_value("Explicit Debug renew restores Home focus before network response", true, not m.debugScreen.visible and m.homeScreen.focusCount = 1 and m.top.sessionStale)
    check_value("Explicit Debug renew does not request Home start before response", false, m.homeScreen.start)

    ResetScene("none")
    ShowHome()
    check_value("Ordinary startup still shows and starts Home", true, m.homeScreen.visible and m.homeScreen.start and m.homeScreen.focusCount = 1)
    print "FAILURES="; m.failures
end sub
