sub SetFocus(focused as Boolean)
    m.focused = focused
end sub
function PlayerCall(name as String, value as String) as Boolean
    m.calls.Push(name + ":" + value)
    return false
end function
sub PlayLiveItem(idx as Integer, fullscreen as Boolean)
    m.requested = idx
    m.player.channelCode = m.items[idx].channelCode
    m.player.requestGeneration = m.recoveryGeneration
    m.livePreviewOwner = {item:m.items[idx],scope:CurrentWatchScope(),generation:m.recoveryGeneration,protected:false}
end sub
sub LoadItemsForCurrentCategory()
    m.categoryLoads += 1
end sub
sub PinDispatch()
end sub
sub CloseFullLivePanel()
    m.fullPanelMode = ""
    m.closeCount = m.closeCount + 1
end sub
sub RenderFullLivePanel()
    m.renderCount = m.renderCount + 1
end sub
sub CalculateFullPanelWidth(mode as String)
    m.sized = mode
end sub
sub RecoveryCancel()
    m.cancelCount = m.cancelCount + 1
    m.recoveryGeneration++
end sub
sub RenderRail()
end sub
sub RenderHeader()
end sub
sub RenderGrid()
end sub
sub ClosePlayer()
end sub
sub ShowFavToast(text as String)
end sub
function ToggleFavItem(item as Object) as Boolean
    m.toggled = item.channelCode
    return true
end function
function FavItems() as Object
    return []
end function
function IsFavCat(cat as Object) as Boolean
    return false
end function
function IsLocked(item as Object) as Boolean
    return false
end function
function IsCatAdult(item as Object) as Boolean
    return false
end function
function Tern(flag as Boolean, yes as String, no as String) as String
    if flag then return yes
    return no
end function
function SafeStr(value as Dynamic) as String
    if value = invalid then return ""
    return value.ToStr()
end function
function GetCatId(category as Object) as String
    return category.id
end function
sub Main()
    m.failures = 0
    m.NAV = [{id: "vivo"}, {id: "favs"}]
    m.navIdx = 0
    m.player = {menuOpen: true, CallFunc: PlayerCall, calls: [], displayMode: "fullscreen"}
    m.top = {SetFocus: SetFocus, focused: false}
    m.content = {visible: false}
    m.rail = {visible: false}
    m.cancelCount = 0
    m.recoveryGeneration = 7
    m.recoveryState = "PLAYING"
    m.watchTimer = {control:"start"}
    m.recoveryTimer = {control:"start"}
    m.closeCount = 0
    m.renderCount = 0
    m.gridIdx = 0
    m.catIdx = 0
    m.items = [{id:"one",channelCode: "one"}, {id:"two",channelCode: "two"}]
    m.player.visible = true
    m.player.channelCode = "one"
    m.player.requestGeneration = m.recoveryGeneration
    m.livePreviewOwner = {item:m.items[0],scope:CurrentWatchScope(),generation:m.recoveryGeneration,protected:false}
    m.categories = [{id: "synthetic"}]
    m.fullPanelMode = "channels"
    m.fullPanelCursor = 1
    m.fullPanelFavFocus = true
    m.fullPanelPositions = {}
    m.liveFullscreen = true
    handled = HandleFullLiveKey("back")
    check_value("Open player menu exclusively owns Back", true, not handled and m.player.calls.Count() = 1 and m.player.calls[0] = "HandleMenuKey:back" and m.fullPanelFavFocus)
    m.player.menuOpen = false
    handled = HandleFullLiveKey("back")
    check_value("First Back moves from favorite control to channel list", true, handled and not m.fullPanelFavFocus and m.fullPanelMode = "channels" and m.renderCount = 1)
    handled = HandleFullLiveKey("back")
    check_value("Next Back restores categories and remembers channel cursor", true, handled and m.fullPanelMode = "categories" and m.fullPanelCursor = 0 and m.fullPanelPositions.synthetic = 1 and m.sized = "categories")
    handled = HandleFullLiveKey("back")
    check_value("Back from categories closes guide without leaving fullscreen", true, handled and m.fullPanelMode = "" and m.liveFullscreen and m.closeCount = 1)
    handled = HandleFullLiveKey("back")
    check_value("Back from fullscreen restores embedded view and focus", true, handled and not m.liveFullscreen and m.player.displayMode = "embedded" and m.content.visible and m.rail.visible and m.top.focused and m.cancelCount = 0 and m.watchTimer = invalid and m.recoveryTimer = invalid and m.recoveryGeneration = 7)
    m.liveFullscreen = true
    m.navIdx = 1
    m.fullPanelMode = "channels"
    handled = HandleFullLiveKey("back")
    check_value("Favorites Back closes the panel directly", true, handled and m.fullPanelMode = "" and m.liveFullscreen)
    m.fullPanelMode = "loading"
    handled = HandleFullLiveKey("down")
    check_value("Loading guide consumes direction without changing cursor", true, handled and m.fullPanelMode = "loading" and m.fullPanelCursor = 0)
    m.fullPanelMode = "channels"
    m.fullPanelCursor = 1
    m.gridState = "ready"
    handled = HandleFullLiveKey("OK")
    check_value("Channel confirmation remembers cursor and requests selection", true, handled and m.fullPanelMode = "" and m.fullPanelPositions.synthetic = 1 and m.requested = 1)
    m.navIdx = 0
    m.fullPanelMode = "categories"
    m.fullPanelCursor = 0
    m.categoryLoads = 0
    m.gridState = "error"
    HandleFullLiveKey("OK")
    check_value("Retry the failed category instead of revealing previous channels", true, m.categoryLoads = 1 and m.fullPanelMode = "loading" and m.fullPanelWaiting)
    m.gridState = "ready"
    m.fullPanelMode = "categories"
    m.fullPanelCursor = 0
    m.categoryLoads = 0
    HandleFullLiveKey("OK")
    check_value("A current ready category opens its channels without a reload", true, m.categoryLoads = 0 and m.fullPanelMode = "channels" and not m.fullPanelWaiting)
    m.player.channelCode = "one"
    m.player.requestGeneration = m.recoveryGeneration
    m.livePreviewOwner = {item:m.items[0],scope:CurrentWatchScope(),generation:m.recoveryGeneration,protected:false}
    if IncludeOpenGuideCases()
        m.fullPanelMode = ""
        m.gridState = "error"
        HandleFullLiveKey("right")
        check_value("Failed grid opens the category guide without stale channel focus", true, m.fullPanelMode = "categories" and m.fullPanelCursor = m.catIdx and not m.fullPanelFavFocus)
        m.fullPanelMode = ""
        m.gridState = "ready"
        HandleFullLiveKey("right")
        check_value("Ready grid opens the focused channel favorite control", true, m.fullPanelMode = "channels" and m.fullPanelCursor = m.gridIdx and m.fullPanelFavFocus)
    end if
    if IncludeClosedGuideCases()
        m.fullPanelMode = "channels"
        m.fullPanelFavFocus = false
        m.gridState = "error"
        m.requested = invalid
        HandleFullLiveKey("back")
        HandleFullLiveKey("back")
        before = m.cancelCount
        HandleFullLiveKey("down")
        check_value("Closed guide cannot tune stale channels or cancel current recovery", true, m.fullPanelMode = "" and m.requested = invalid and m.cancelCount = before)
        m.gridState = "ready"
        HandleFullLiveKey("down")
        check_value("Ready catalog can still tune the next channel", 1, m.requested)
    end if
    if IncludeGuideFocusCases() then CheckGuideFocusCases()
    if IncludeGuideFocusCases() then CheckGuideOpeningOwnership()
    if IncludeGuideFocusCases() then CheckPlaybackIdentityNavigation()
    print "FAILURES="; m.failures.ToStr()
end sub

sub CheckGuideFocusCases()
    m.navIdx = 0 : m.player.menuOpen = false
    m.gridState = "ready" : m.gridIdx = 0 : m.catIdx = 0
    m.fullPanelMode = "categories" : m.fullPanelCursor = 0 : m.fullPanelFavFocus = false
    m.requested = invalid
    before = m.cancelCount
    HandleFullLiveKey("OK")
    check_value("Opening current ready category preserves ongoing playback recovery",true,m.cancelCount = before and m.fullPanelMode = "channels" and m.requested = invalid)
    HandleFullLiveKey("down")
    check_value("Directional channel focus is distinct from tuning",true,m.fullPanelCursor = 1 and m.gridIdx = 0 and m.requested = invalid)
    HandleFullLiveKey("right")
    HandleFullLiveKey("up")
    check_value("Directional favorite focus does not tune or cancel owner",true,m.fullPanelFavFocus and m.fullPanelCursor = 0 and m.requested = invalid and m.cancelCount = before)
    m.fullPanelMode = "categories"
    m.fullPanelCursor = -1
    before = m.cancelCount
    SelectFullLiveCategory()
    check_value("Invalid category selection cannot cancel playback recovery",true,m.cancelCount = before and m.requested = invalid and m.fullPanelMode = "categories")
end sub

sub CheckGuideOpeningOwnership()
    m.navIdx = 0
    m.liveFullscreen = true
    m.gridState = "ready"
    m.fullPanelMode = ""
    m.recoveryGeneration = 20
    m.recoveryState = "RECOVERING"
    m.watchTimer = {control:"start"}
    m.recoveryTimer = {control:"start"}
    watch = m.watchTimer
    transition = m.recoveryTimer
    m.player.statusMessage = "Reintentando"
    before = m.cancelCount
    m.requested = invalid
    HandleFullLiveKey("right")
    check_value("Opening guide keeps the current recovery generation", true, m.recoveryGeneration=20 and m.cancelCount=before and m.recoveryState="RECOVERING" and watch.control="start" and transition.control="start")
    check_value("Opening guide only changes focus and does not tune", true,m.fullPanelMode="channels" and m.requested=invalid)
    m.fullPanelMode = ""
    HandleFullLiveKey("back")
    check_value("Return to preview stops recovery timer without retiring playback", true,m.watchTimer=invalid and m.recoveryTimer=invalid and watch.control="stop" and transition.control="stop" and m.recoveryGeneration=20 and m.cancelCount=before)
    check_value("Return to preview preserves active renderer and clears recovery state", true,not m.liveFullscreen and m.player.displayMode="embedded" and m.recoveryState="IDLE" and m.player.statusMessage="")
end sub

function CurrentWatchScope() as Dynamic
    return "v1:aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa"
end function
sub SeedFullscreenOwner()
    m.player.visible = true
    m.player.channelCode = m.items[1].channelCode
    m.player.requestGeneration = m.recoveryGeneration
    m.livePreviewOwner = {item:m.items[1],scope:CurrentWatchScope(),generation:m.recoveryGeneration,protected:false}
    m.gridIdx = 0
    m.fullPanelMode = ""
    m.gridState = "ready"
    m.liveFullscreen = true
    m.requested = invalid
    m.toggled = invalid
end sub
sub CheckPlaybackIdentityNavigation()
    m.navIdx = 0 : m.catIdx = 0
    m.items = [{id:"other",channelCode:"other",name:"Otro"},{id:"playing",channelCode:"playing",name:"Actual"},{id:"next",channelCode:"next",name:"Siguiente"}]
    SeedFullscreenOwner()
    HandleFullLiveKey("down")
    check_value("Next channel follows playing identity instead of stale grid cursor", 2,m.requested)
    SeedFullscreenOwner()
    HandleFullLiveKey("options")
    check_value("Fullscreen favorite action targets the playing channel", "playing",m.toggled)
    SeedFullscreenOwner()
    HandleFullLiveKey("right")
    check_value("Guide focuses playing channel after row reorder", true,m.fullPanelCursor=1 and m.fullPanelFavFocus)
    SeedFullscreenOwner()
    m.items.Delete(1)
    HandleFullLiveKey("down")
    check_value("Absent playing row cannot tune an unrelated channel", invalid,m.requested)
    HandleFullLiveKey("options")
    check_value("Absent playing row cannot change unrelated favorites", invalid,m.toggled)
    HandleFullLiveKey("right")
    check_value("Absent playing row opens list without favorite focus", true,m.fullPanelMode="channels" and not m.fullPanelFavFocus)
end sub
