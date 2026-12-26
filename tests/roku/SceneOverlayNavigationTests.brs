function OverlayEvent() as Dynamic
    return m.value
end function
sub RecordFocus(value as Boolean)
    if value and m.visible then m.focusCount++
end sub
sub RecordHomeAction(action as String)
    m.lastAction = action
end sub
sub RenewFixture()
    m.top = {showSettings:true, showDebug:true}
    m.homeScreen = {halt:false, visible:true, focusCount:0, lastAction:"", SetFocus:RecordFocus, CallFunc:RecordHomeAction}
    m.settingsScreen = {visible:false, focusCount:0, SetFocus:RecordFocus}
    m.debugScreen = {visible:false, focusCount:0, SetFocus:RecordFocus}
end sub
sub Main()
    m.failures = 0
    RenewFixture()
    OnShowSettings({GetData:OverlayEvent, value:false})
    check_value("False Settings signal has no navigation effects", true, not m.homeScreen.halt and not m.settingsScreen.visible)
    OnShowSettings({GetData:OverlayEvent, value:true})
    check_value("Open Settings consumes only its signal", true, not m.top.showSettings and m.top.showDebug)
    check_value("Open Settings halts Home and focuses the visible overlay", true, m.homeScreen.halt and m.settingsScreen.visible and m.settingsScreen.focusCount = 1)
    OnSettingsAction({GetData:OverlayEvent, value:"historyCleared"})
    check_value("History action is still delivered to Home", "ClearHistoryMemory", m.homeScreen.lastAction)
    OnSettingsAction({GetData:OverlayEvent, value:"favoritesCleared"})
    check_value("Favorites action is still delivered to Home", "ClearFavoritesMemory", m.homeScreen.lastAction)
    check_value("Clearing content leaves Settings focused", true, m.settingsScreen.visible and m.homeScreen.focusCount = 0)
    m.homeScreen.visible = false
    OnSettingsAction({GetData:OverlayEvent, value:"close"})
    check_value("Closing Settings reveals Home before focusing it", true, not m.settingsScreen.visible and m.homeScreen.visible and m.homeScreen.focusCount = 1)
    RenewFixture()
    OnShowDebug({GetData:OverlayEvent, value:false})
    check_value("False Debug signal has no navigation effects", true, not m.homeScreen.halt and not m.debugScreen.visible)
    OnShowDebug({GetData:OverlayEvent, value:true})
    check_value("Open Debug consumes its signal and focuses only Debug", true, not m.top.showDebug and m.top.showSettings and m.homeScreen.halt and m.debugScreen.focusCount = 1 and not m.settingsScreen.visible)
    print "FAILURES=";m.failures
end sub
