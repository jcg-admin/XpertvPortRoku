function CurrentWatchScope() as Dynamic
    return "v1:aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa"
end function

function SameFixtureNode(other as Object) as Boolean
    return m.id = other.id
end function
sub ReleaseField(field as String)
    m.releases++
end sub
sub FocusFixture(active as Boolean)
    if active then m.focusCount++
end sub
function FixtureNode(id as String) as Object
    return {id:id, message:"original", releases:0, close:false, UnobserveField:ReleaseField,
        IsSameNode:SameFixtureNode, pin:"2468", pinPad:{focusCount:0, SetFocus:FocusFixture}}
end function
function EventNode() as Object
    return m.sender
end function
function EventChoice() as Integer
    return m.choice
end function
function FixtureEvent(sender as Object, choice=0 as Integer) as Object
    return {sender:sender, choice:choice, GetRoSGNode:EventNode, GetData:EventChoice}
end function
sub ClearLocalHistory()
    m.historyClears++
end sub
sub ClearLocalFavorites()
    m.favoriteClears++
end sub
function v4a12(pin as String) as Boolean
    return false
end function
function v4a11(pin as String) as Boolean
    m.pinWrites++
    return true
end function
function v4a15() as Boolean
    return true
end function
function v4a14() as Integer
    return 0
end function
sub OpenPin(stage as String, title as String, message as String)
    m.opens++
end sub
sub SettingsPinScheduleReset(dlg as Object, message as String)
end sub
sub RefreshParentalOptions()
end sub
function FixtureSettingsScene() as Object
    return m.scene
end function
sub ResetSettings()
    m.top = {visible:true, focusCount:0, SetFocus:FocusFixture,scene:{dialog:invalid},GetScene:FixtureSettingsScene}
    m.historyClears = 0
    m.favoriteClears = 0
    m.pinWrites = 0
    m.opens = 0
    m.pinResetTimer = invalid
    m.pinResetDlg = invalid
    m.pinResetMessage = "nuevo aviso"
    m.status = {}
    m.confirmDlg = invalid
    m.confirmAction = ""
    m.pinStage = ""
    m.firstPin = ""
end sub
sub Main()
    m.failures = 0
    ResetSettings()
    oldTimer = FixtureNode("old")
    activeTimer = FixtureNode("active")
    dlg = FixtureNode("pin")
    m.pinDlg = dlg
    m.top.scene.dialog = dlg
    m.pinResetDlg = dlg
    m.pinResetTimer = activeTimer
    OnSettingsPinResetFire(FixtureEvent(oldTimer))
    check_value("Retired timer does not consume the active settings timer", true, m.pinResetTimer <> invalid)
    check_value("Retired timer leaves the pending settings dialog owned", true, m.pinResetDlg <> invalid)
    check_value("Retired timer cannot reset the current PIN", "2468", dlg.pin)
    check_value("Retired timer cannot move focus", 0, dlg.pinPad.focusCount)
    OnSettingsPinResetFire(FixtureEvent(activeTimer))
    check_value("Current timer clears the PIN", "", dlg.pin)
    check_value("Current timer restores PIN focus exactly once", 1, dlg.pinPad.focusCount)
    check_value("Current timer retires its observer", 1, activeTimer.releases)
    OnSettingsPinResetFire(FixtureEvent(activeTimer))
    check_value("Duplicate callback cannot release the observer again", 1, activeTimer.releases)

    ResetSettings()
    dlg = FixtureNode("confirmation")
    m.confirmDlg = dlg
    m.top.scene.dialog = dlg
    m.confirmAction = "history"
    m.confirmScope = CurrentWatchScope()
    m.top.visible = false
    OnConfirmChoice(FixtureEvent(dlg, 1))
    check_value("Hidden confirmation cannot delete preferences", 0, m.historyClears)
    check_value("Hidden confirmation cannot take focus", 0, m.top.focusCount)
    check_value("Hidden confirmation is retired", true, m.confirmDlg = invalid and dlg.releases = 2)
    m.top.visible = true
    dlg = FixtureNode("new")
    m.confirmDlg = dlg
    m.top.scene.dialog = dlg
    m.confirmAction = "unknown"
    m.confirmScope = CurrentWatchScope()
    OnConfirmChoice(FixtureEvent(dlg, 1))
    check_value("Unknown confirmation cannot default to deleting history", 0, m.historyClears)
    dlg = FixtureNode("favorites")
    m.confirmDlg = dlg
    m.top.scene.dialog = dlg
    m.confirmAction = "favorites"
    m.confirmScope = CurrentWatchScope()
    OnConfirmChoice(FixtureEvent(dlg, 1))
    OnConfirmChoice(FixtureEvent(dlg, 1))
    check_value("Current favorites confirmation executes exactly once", 1, m.favoriteClears)

    ResetSettings()
    dlg = FixtureNode("confirmed-pin")
    m.pinDlg = dlg
    m.top.scene.dialog = dlg
    m.pinStage = "create2"
    m.firstPin = dlg.pin
    m.top.visible = false
    OnSettingsPinButton(FixtureEvent(dlg))
    check_value("Hidden PIN confirmation cannot write the registry", 0, m.pinWrites)
    check_value("Hidden PIN confirmation does not restore hidden focus", 0, m.top.focusCount)
    check_value("Hidden PIN confirmation clears provisional PIN", "", m.firstPin)
    ResetSettings()
    dlg = FixtureNode("cancel-pin")
    m.pinDlg = dlg
    m.top.scene.dialog = dlg
    m.pinStage = "new2"
    m.firstPin = dlg.pin
    OnSettingsPinButton(FixtureEvent(dlg, 1))
    check_value("Canceled PIN clears provisional PIN", "", m.firstPin)
    check_value("Cancel cannot persist changes", 0, m.pinWrites)
    print "FAILURES="; m.failures
end sub
