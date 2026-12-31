function FixtureCloseNotice() as Dynamic
    return m.closed
end function

function CloseNotice(dialog as Object, closed as Boolean) as Object
    return {sender:dialog, closed:closed, GetRoSGNode:EventNode, GetData:FixtureCloseNotice}
end function

sub Main()
    m.failures = 0
    ResetSettings()
    dlg = FixtureNode("current-confirmation")
    dlg.wasClosed = false
    m.confirmDlg = dlg
    m.top.scene.dialog = dlg
    m.confirmAction = "history"
    m.confirmScope = CurrentWatchScope()
    OnConfirmClosed(CloseNotice(dlg,false))
    check_value("Nonterminal confirmation notice preserves dialog",true,m.confirmDlg <> invalid and not dlg.close)
    check_value("Nonterminal confirmation notice preserves focus",0,m.top.focusCount)

    ResetSettings()
    dlg = FixtureNode("closed-confirmation")
    dlg.wasClosed = true
    m.confirmDlg = dlg
    m.top.scene.dialog = dlg
    m.confirmAction = "history"
    m.confirmScope = CurrentWatchScope()
    OnConfirmChoice(FixtureEvent(dlg,1))
    check_value("Already closed confirmation cannot delete history",0,m.historyClears)
    check_value("Already closed confirmation is retired",true,m.confirmDlg = invalid)

    ResetSettings()
    dlg = FixtureNode("current-pin")
    dlg.wasClosed = false
    m.pinDlg = dlg
    m.top.scene.dialog = dlg
    m.pinStage = "create2"
    m.firstPin = dlg.pin
    OnSettingsPinClosed(CloseNotice(dlg,false))
    check_value("Nonterminal PIN notice preserves dialog",true,m.pinDlg <> invalid and not dlg.close)
    check_value("Nonterminal PIN notice preserves pending digits","2468",m.firstPin)

    ResetSettings()
    dlg = FixtureNode("closed-pin")
    dlg.wasClosed = true
    m.pinDlg = dlg
    m.top.scene.dialog = dlg
    m.pinStage = "create2"
    m.firstPin = dlg.pin
    OnSettingsPinButton(FixtureEvent(dlg,0))
    check_value("Already closed PIN cannot persist",0,m.pinWrites)
    check_value("Already closed PIN is retired",true,m.pinDlg = invalid and m.firstPin = "")

    ResetSettings()
    dlg = FixtureNode("terminal-pin-timer")
    dlg.wasClosed = true
    timer = FixtureNode("terminal-timer")
    m.pinDlg = dlg
    m.top.scene.dialog = dlg
    m.pinResetDlg = dlg
    m.pinResetTimer = timer
    OnSettingsPinResetFire(FixtureEvent(timer))
    check_value("Closed PIN timer cannot clear input","2468",dlg.pin)
    check_value("Closed PIN timer cannot restore input focus",0,dlg.pinPad.focusCount)
    check_value("Current timer still retires",true,m.pinResetTimer = invalid and timer.releases = 1)
    OnSettingsPinClosed(CloseNotice(dlg,true))
    check_value("Terminal close still retires PIN",true,m.pinDlg = invalid and dlg.close)
    print "FAILURES=";m.failures
end sub
