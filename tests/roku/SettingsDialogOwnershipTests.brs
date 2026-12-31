function HiddenSettingsEvent() as Boolean
    return false
end function
function v4a13() as Integer
    return 0
end function
function FixtureObserve(field as String, callback as String) as Boolean
    m.observes++
    return field <> m.failField
end function
function FixtureMessageDialog() as Dynamic
    if m.allocateDialog = false then return invalid
    m.dialogAllocations++
    dlg = FixtureNode(m.dialogAllocations.ToStr())
    dlg.ObserveField = FixtureObserve
    dlg.observes = 0
    dlg.failField = m.failField
    return dlg
end function
function GetFixtureScene() as Object
    return m.scene
end function
sub ResetDialogOwnership()
    ResetSettings()
    m.pinDlg = invalid
    m.top.scene = {dialog:invalid}
    m.top.GetScene = GetFixtureScene
    m.categoryIdx = 5
    m.idx = 0
    m.allocateDialog = true
    m.dialogAllocations = 0
    m.failField = ""
end sub
sub Main()
    m.failures = 0
    ResetDialogOwnership()
    dlg = FixtureNode("old-history")
    m.confirmDlg = dlg
    m.confirmAction = "history"
    m.confirmScope = CurrentWatchScope()
    m.top.visible = false
    OnSettingsShown({GetData:HiddenSettingsEvent})
    check_value("Hiding settings retires outstanding history confirmation", true, m.confirmDlg=invalid and dlg.releases=2 and dlg.close=true)
    m.top.visible = true
    OnConfirmChoice(FixtureEvent(dlg,1))
    check_value("Reopened screen rejects queued destructive confirmation", 0, m.historyClears)

    ResetDialogOwnership()
    dlg = FixtureNode("old-pin")
    timer = FixtureNode("old-timer")
    m.pinDlg = dlg
    m.pinStage = "create2"
    m.firstPin = dlg.pin
    m.pinResetTimer = timer
    m.pinResetDlg = dlg
    m.top.visible = false
    OnSettingsShown({GetData:HiddenSettingsEvent})
    check_value("Hiding settings retires PIN and timer ownership", true, m.pinDlg=invalid and m.pinResetTimer=invalid and dlg.close=true and timer.control="stop")
    check_value("Retired PIN clears provisional digits", "", m.firstPin)
    m.top.visible = true
    OnSettingsPinButton(FixtureEvent(dlg,0))
    check_value("Reopen rejects queued PIN confirmation", 0, m.pinWrites)

    ResetDialogOwnership()
    ActivateSetting()
    original = m.confirmDlg
    ActivateSetting()
    check_value("Repeated OK owns one confirmation dialog", true, m.dialogAllocations=1 and m.confirmDlg.IsSameNode(original))
    check_value("Destructive dialog defaults to Cancel", true, m.confirmDlg.buttons[0]="Cancelar" and m.confirmDlg.buttons[1]<>"Cancelar")
    check_value("Standard message uses documented array field", "roArray", Type(m.confirmDlg.message))
    OnConfirmChoice(FixtureEvent(m.confirmDlg,0))
    check_value("Cancel does not delete history", 0, m.historyClears)

    ResetDialogOwnership()
    m.idx = 1
    m.failField = "wasClosed"
    ActivateSetting()
    check_value("Observer refusal leaves no active confirmation", true, m.confirmDlg=invalid and m.top.scene.dialog=invalid)
    check_value("Observer refusal never clears favorites", 0, m.favoriteClears)

    ResetDialogOwnership()
    m.categoryIdx = 6
    m.idx = 2
    m.firstPin = "2468"
    m.failField = "wasClosed"
    OpenPin("create2","Confirmar","Repite el PIN")
    check_value("PIN observer refusal does not leave a live dialog", true, m.pinDlg=invalid and m.top.scene.dialog=invalid)
    check_value("PIN observer refusal clears provisional digits", "", m.firstPin)

    ResetDialogOwnership()
    OpenPin("create1","Crear","PIN nuevo")
    original = m.pinDlg
    OpenPin("create1","Crear","PIN nuevo")
    check_value("Repeated PIN open preserves single owner", true, m.dialogAllocations=1 and m.pinDlg.IsSameNode(original))

    ResetDialogOwnership()
    foreign = FixtureNode("other-modal")
    m.top.scene.dialog = foreign
    ActivateSetting()
    check_value("Foreign scene modal blocks confirmation allocation", true, m.dialogAllocations=0 and m.top.scene.dialog.IsSameNode(foreign))
    OpenPin("create1","Crear","PIN nuevo")
    check_value("Foreign scene modal blocks PIN allocation", true, m.dialogAllocations=0 and m.top.scene.dialog.IsSameNode(foreign))

    ResetDialogOwnership()
    ActivateSetting()
    dlg = m.confirmDlg
    m.top.scene.dialog = foreign
    OnConfirmChoice(FixtureEvent(dlg,1))
    check_value("Superseded modal cannot delete history", 0, m.historyClears)
    check_value("Superseded modal leaves foreign focus alone", 0, m.top.focusCount)

    ResetDialogOwnership()
    OpenPin("create2","Crear","PIN nuevo")
    dlg = m.pinDlg
    m.firstPin = dlg.pin
    m.top.scene.dialog = foreign
    OnSettingsPinButton(FixtureEvent(dlg,0))
    check_value("Superseded PIN cannot write", 0, m.pinWrites)
    check_value("Superseded PIN clears provisional digits", "", m.firstPin)
    check_value("Superseded PIN leaves foreign focus alone", 0, m.top.focusCount)
    ResetDialogOwnership()
    OpenPin("create1","Crear","PIN nuevo")
    dlg = m.pinDlg
    m.pinResetTimer = FixtureNode("pending-reset")
    m.pinResetDlg = dlg
    m.pinResetMessage = "Reintentar"
    timer = m.pinResetTimer
    m.top.scene.dialog = foreign
    OnSettingsPinResetFire(FixtureEvent(timer))
    check_value("Superseded PIN timer cannot change input", "2468", dlg.pin)
    check_value("Superseded PIN timer cannot request focus", 0, dlg.pinPad.focusCount)
    ResetDialogOwnership()
    ActivateSetting()
    dlg = m.confirmDlg
    OnSettingsShown({GetData:HiddenSettingsEvent})
    check_value("Queued old hide cannot retire newly visible dialog", true, m.confirmDlg <> invalid and m.confirmDlg.IsSameNode(dlg))
    check_value("Queued old hide cannot close current dialog", false, dlg.close)
    check_value("Queued old hide cannot release current observers", 0, dlg.releases)
    print "FAILURES=";m.failures
end sub
