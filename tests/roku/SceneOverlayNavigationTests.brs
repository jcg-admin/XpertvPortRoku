function OverlayEvent() as Dynamic
    return m.value
end function
function OverlaySender() as Object
    return m.sender
end function
function SameOverlay(other as Object) as Boolean
    return m.serial = other.serial
end function
function OverlayAction(sender as Object, value as String) as Object
    return {sender:sender, GetRoSGNode:OverlaySender, GetData:OverlayEvent, value:value}
end function
sub RecordFocus(value as Boolean)
    if value and m.visible then m.focusCount++
end sub
sub RecordHomeAction(action as String, refresh = false as Boolean)
    if action = "RefreshHistoryScope" or action = "ResumeHistoryArtwork" then return
    m.lastAction = action
end sub
sub ShowHome()
    m.homeShows++
end sub
sub ShowSetup()
    m.setupShows++
end sub
function v4a24() as Boolean
    m.wipes++
    return not m.rejectWipe
end function
sub FixtureDebugCall(action as String)
    m.notice=action
end sub
sub RenewFixture()
    m.top = {showSettings:true, showDebug:true, sessionStale:false}
    m.homeShows = 0
    m.setupShows = 0
    m.wipes = 0
    m.rejectWipe = false
    m.homeScreen = {settingsOverlayVisible:false, halt:false, visible:true, focusCount:0, lastAction:"", SetFocus:RecordFocus, CallFunc:RecordHomeAction}
    m.settingsScreen = {serial:1, visible:false, focusCount:0, SetFocus:RecordFocus, IsSameNode:SameOverlay}
    m.debugScreen = {serial:2, visible:false, focusCount:0, notice:"", SetFocus:RecordFocus, IsSameNode:SameOverlay, CallFunc:FixtureDebugCall}
end sub
sub Main()
    m.failures = 0
    if CheckSettingsOverlayRail()
        RenewFixture()
        OnShowSettings({GetData:OverlayEvent,value:false})
        check_value("False open keeps rail selection unchanged",false,m.homeScreen.settingsOverlayVisible)
        OnShowSettings({GetData:OverlayEvent,value:true})
        check_value("Owned open exposes Settings selection",true,m.homeScreen.settingsOverlayVisible and m.settingsScreen.visible)
        OnSettingsAction(OverlayAction(m.debugScreen,"close"))
        check_value("Foreign close retains Settings selection",true,m.homeScreen.settingsOverlayVisible and m.settingsScreen.visible)
        OnSettingsAction(OverlayAction(m.settingsScreen,"close"))
        check_value("Owned close clears Settings selection",true,not m.homeScreen.settingsOverlayVisible and not m.settingsScreen.visible)
        RenewFixture()
        OnShowDebug({GetData:OverlayEvent,value:true})
        OnShowSettings({GetData:OverlayEvent,value:true})
        check_value("Competing Debug prevents Settings selection",false,m.homeScreen.settingsOverlayVisible)
        print "FAILURES=";m.failures
        return
    end if
    RenewFixture()
    OnShowSettings({GetData:OverlayEvent, value:false})
    check_value("False Settings signal has no navigation effects", true, not m.homeScreen.halt and not m.settingsScreen.visible)
    OnShowSettings({GetData:OverlayEvent, value:true})
    check_value("Open Settings consumes only its signal", true, not m.top.showSettings and m.top.showDebug)
    check_value("Open Settings halts Home and focuses the visible overlay", true, m.homeScreen.halt and m.homeScreen.visible and m.settingsScreen.visible and m.settingsScreen.focusCount = 1)
    OnSettingsAction(OverlayAction(m.settingsScreen, "historyCleared"))
    check_value("History action is still delivered to Home", "ClearHistoryMemory", m.homeScreen.lastAction)
    OnSettingsAction(OverlayAction(m.settingsScreen, "favoritesCleared"))
    check_value("Favorites action is still delivered to Home", "ClearFavoritesMemory", m.homeScreen.lastAction)
    check_value("Clearing content leaves Settings focused", true, m.settingsScreen.visible and m.homeScreen.focusCount = 0)
    m.homeScreen.visible = false
    OnSettingsAction(OverlayAction(m.settingsScreen, "close"))
    check_value("Closing Settings reveals Home before focusing it", true, not m.settingsScreen.visible and m.homeScreen.visible and m.homeScreen.focusCount = 1)
    RenewFixture()
    OnShowDebug({GetData:OverlayEvent, value:false})
    check_value("False Debug signal has no navigation effects", true, not m.homeScreen.halt and not m.debugScreen.visible)
    OnShowDebug({GetData:OverlayEvent, value:true})
    check_value("Open Debug consumes its signal and focuses only Debug", true, not m.top.showDebug and m.top.showSettings and m.homeScreen.halt and m.debugScreen.focusCount = 1 and not m.settingsScreen.visible)
    RenewFixture()
    OnShowSettings({GetData:OverlayEvent, value:true})
    OnShowDebug({GetData:OverlayEvent, value:true})
    check_value("Settings owns overlay while competing Debug signal is consumed", true, m.settingsScreen.visible and not m.debugScreen.visible and not m.top.showDebug)
    OnShowSettings({GetData:OverlayEvent, value:true})
    check_value("Duplicate open does not refocus Settings", 1, m.settingsScreen.focusCount)
    OnSettingsAction(OverlayAction(m.debugScreen, "historyCleared"))
    check_value("Foreign action cannot clear Home history", "", m.homeScreen.lastAction)
    OnSettingsAction(OverlayAction(m.debugScreen, "close"))
    check_value("Foreign action cannot close Settings", true, m.settingsScreen.visible and m.homeScreen.focusCount = 0)
    OnSettingsAction(OverlayAction(m.settingsScreen, "close"))
    m.homeScreen.visible = false
    OnSettingsAction(OverlayAction(m.settingsScreen, "close"))
    check_value("Retired Settings close cannot revive hidden Home", true, not m.homeScreen.visible and m.homeScreen.focusCount = 1)
    OnSettingsAction(OverlayAction(m.settingsScreen, "favoritesCleared"))
    check_value("Retired Settings action cannot touch Home favorites", "", m.homeScreen.lastAction)
    OnShowSettings({GetData:OverlayEvent, value:true})
    check_value("Setup-owned navigation suppresses Settings", true, not m.settingsScreen.visible and not m.top.showSettings)
    RenewFixture()
    OnShowDebug({GetData:OverlayEvent, value:true})
    OnShowSettings({GetData:OverlayEvent, value:true})
    check_value("Debug owns overlay while competing Settings signal is consumed", true, m.debugScreen.visible and not m.settingsScreen.visible and not m.top.showSettings)
    OnDebugAction(OverlayAction(m.settingsScreen, "renew"))
    check_value("Foreign Debug renew cannot retire Debug or renew session", true, m.debugScreen.visible and not m.top.sessionStale)
    OnDebugAction(OverlayAction(m.debugScreen, "close"))
    check_value("Owned Debug close is delivered exactly once", true, not m.debugScreen.visible and m.homeShows = 1)
    OnDebugAction(OverlayAction(m.debugScreen, "wipe"))
    check_value("Retired Debug wipe cannot reset account", true, m.wipes = 0 and m.setupShows = 0)
    OnDebugAction(OverlayAction(m.debugScreen, "close"))
    check_value("Retired Debug close cannot reenter Home", 1, m.homeShows)
    if CheckTechnicalResetFailure()
        RenewFixture()
        OnShowDebug({GetData:OverlayEvent,value:true})
        m.rejectWipe=true
        OnDebugAction(OverlayAction(m.debugScreen,"wipe"))
        check_value("Rejected technical reset keeps the owning Debug visible",true,m.debugScreen.visible and m.debugScreen.focusCount=1)
        check_value("Rejected technical reset does not start Setup",0,m.setupShows)
        check_value("Rejected technical reset requests a fixed local notice","ShowTechnicalResetFailure",m.debugScreen.notice)
        check_value("Rejected technical reset cannot request renewal",false,m.top.sessionStale)
        m.rejectWipe=false
        OnDebugAction(OverlayAction(m.debugScreen,"wipe"))
        check_value("Another explicitly confirmed successful reset may enter Setup",true,m.wipes=2 and m.setupShows=1 and not m.debugScreen.visible)
    end if
    print "FAILURES=";m.failures
end sub
