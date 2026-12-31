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
    m.livePreviewOwner = {item:m.items[idx],scope:CurrentWatchScope(),generation:m.recoveryGeneration,protected:IsLocked(m.items[idx])}
end sub
sub LoadItemsForCurrentCategory()
    m.categoryLoads += 1
end sub
sub PinDispatch()
    m.pinRequests++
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
    return item.isLock=true
end function
function IsCatAdult(item as Object) as Boolean
    return item.adult=true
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
    return category.id.ToStr()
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
    if IncludeGuideFocusCases() then CheckLivePinOwnership()
    if IncludeGuideFocusCases() then CheckCategoryPinOwnership()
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
    if m.pinTestScope <> invalid then return m.pinTestScope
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

sub SeedLivePinSelection()
    m.top.visible=true
    m.categories=[{id:10}]
    m.items=[{id:"playing",channelCode:"playing"},{id:"locked",channelCode:"locked",isLock:true},{id:"other",channelCode:"other",isLock:true}]
    m.navIdx=0 : m.catIdx=0 : m.adultUnlocked=false
    m.pinContext="" : m.adultPendingIdx=-1 : m.adultPendingCat=-1
    m.liveChannelPinOwner=invalid : m.liveChannelPinGrant=invalid
    m.pinRequests=0 : m.pinTestScope=invalid
    m.pinCatalogContext="provider-config-A"
    m.player.visible=true : m.player.channelCode="playing"
    m.player.requestGeneration=m.recoveryGeneration
    m.livePreviewOwner={item:m.items[0],generation:m.recoveryGeneration,scope:CurrentWatchScope(),protected:false}
    m.liveFullscreen=true : m.gridState="ready" : m.requested=invalid
end sub
sub CheckLivePinOwnership()
    SeedLivePinSelection()
    before=m.cancelCount
    RequestFullLiveChannel(1)
    check_value("PIN request does not retire the current Live renderer",true,m.pinRequests=1 and m.requested=invalid and m.cancelCount=before)
    row=m.items[1] : m.items[1]=m.items[2] : m.items[2]=row
    UnlockAndOpenPending()
    check_value("PIN confirms exact protected channel after reorder",true,m.requested=2 and m.player.channelCode="locked")
    check_value("Individual PIN must not grant unrestricted access",true,m.adultUnlocked<>true)
    check_value("Current protected playback retains its exact recovery and preview rights",true,RecoveryOwnerRow()=2 and CanExpandLivePreview(2) and not LiveChannelPinGrantMatches(m.items[1]))
    m.requested=invalid : m.pinRequests=0
    RequestFullLiveChannel(1)
    check_value("Next unrelated protected channel still requires its own PIN",true,m.requested=invalid and m.pinRequests=1)
    SeedLivePinSelection()
    RequestFullLiveChannel(1)
    m.items.Delete(1)
    UnlockAndOpenPending()
    check_value("Disappeared target cannot authorize replacement",true,m.requested=invalid and m.adultUnlocked<>true)
    SeedLivePinSelection()
    RequestFullLiveChannel(1)
    m.items[2]={id:"duplicate",channelCode:"locked",isLock:true}
    UnlockAndOpenPending()
    check_value("Duplicated channel code cannot authorize either row",true,m.requested=invalid and m.adultUnlocked<>true)
    SeedLivePinSelection()
    RequestFullLiveChannel(1)
    m.pinTestScope="v1:bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb"
    UnlockAndOpenPending()
    check_value("Retired provider context cannot authorize playback",true,m.requested=invalid and m.adultUnlocked<>true)
    SeedLivePinSelection()
    RequestFullLiveChannel(1)
    m.categories[0]={id:11}
    UnlockAndOpenPending()
    check_value("Replaced category identity cannot authorize playback",true,m.requested=invalid and m.adultUnlocked<>true)
    SeedLivePinSelection()
    RequestFullLiveChannel(1)
    m.player.requestGeneration++
    UnlockAndOpenPending()
    check_value("PIN from retired fullscreen generation cannot tune successor",true,m.requested=invalid and m.adultUnlocked<>true)
    SeedLivePinSelection()
    RequestFullLiveChannel(1)
    m.recoveryGeneration++
    UnlockAndOpenPending()
    check_value("Retired recovery owner cannot confirm an old generation",true,m.requested=invalid and m.adultUnlocked<>true)
    SeedLivePinSelection()
    RequestFullLiveChannel(1)
    m.top.visible=false
    UnlockAndOpenPending()
    check_value("Hidden Home cannot confirm pending Live PIN",true,m.requested=invalid and m.adultUnlocked<>true)
    SeedLivePinSelection()
    RequestFullLiveChannel(1)
    PinCancel()
    UnlockAndOpenPending()
    check_value("Canceled Live PIN cannot revive authorization",true,m.requested=invalid and m.adultUnlocked<>true)
    SeedLivePinSelection()
    m.liveFullscreen=false
    OpenItem(1)
    check_value("Embedded locked channel requests the existing PIN",true,m.pinRequests=1 and m.requested=invalid)
    row=m.items[1] : m.items[1]=m.items[2] : m.items[2]=row
    UnlockAndOpenPending()
    check_value("Embedded confirmation tunes exact reordered channel only",true,m.requested=2 and m.player.channelCode="locked" and m.adultUnlocked<>true)
    SeedLivePinSelection()
    m.liveFullscreen=false
    OpenItem(1)
    m.items[1]._historyScope="v1:bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb"
    UnlockAndOpenPending()
    check_value("Contradictory local row ownership rejects embedded confirmation",true,m.requested=invalid and m.adultUnlocked<>true)
    SeedLivePinSelection()
    RequestFullLiveChannel(1)
    priorScope=CurrentWatchScope()
    m.pinCatalogContext="provider-config-B"
    UnlockAndOpenPending()
    check_value("Same watch scope with changed technical config retires pending approval",true,CurrentWatchScope()=priorScope and m.requested=invalid and m.adultUnlocked<>true)
    SeedLivePinSelection()
    RequestFullLiveChannel(1)
    UnlockAndOpenPending()
    check_value("Unchanged technical config preserves exact current channel grant",true,m.requested=1 and RecoveryOwnerRow()=1 and LiveChannelPinGrantMatches(m.items[1]))
    m.pinCatalogContext="provider-config-B"
    check_value("Active grant cannot recover or expand a successor technical config",true,RecoveryOwnerRow()=-1 and not CanExpandLivePreview(1))
    m.pinCatalogContext="provider-config-A"
    check_value("Observed technical retirement cannot revive on reverting config",true,not LiveChannelPinGrantMatches(m.items[1]) and m.liveChannelPinGrant=invalid)
    SeedLivePinSelection()
    m.pinCatalogContext=invalid
    RequestFullLiveChannel(1)
    check_value("Unavailable technical context cannot issue a Live PIN owner",true,m.pinRequests=0 and m.requested=invalid)
end sub
sub DoOpenItem(idx as Integer)
    PlayLiveItem(idx,false)
end sub
sub RenderCategories()
end sub
function IsLiveSection(id as String) as Boolean
    return id="vivo" or id="favs"
end function

function IsVodSection(id as String) as Boolean
    return false
end function
function v4a10() as Boolean
    return true
end function
sub PinShowVerify()
    m.pinRequests++
end sub
sub PinShowCreate()
    m.pinRequests++
end sub

function CurrentPortalCatalogContext() as Dynamic
    return m.pinCatalogContext
end function

sub SeedCategoryPinSelection()
    SeedLivePinSelection()
    m.categories=[{id:10},{id:20,adult:true},{id:30,adult:true}]
    m.fullPanelMode="categories" : m.fullPanelCursor=1
    m.categoryLoads=0 : m.fullPanelWaiting=false
    m.liveCategoryPinOwner=invalid
end sub
sub CheckCategoryPinOwnership()
    SeedCategoryPinSelection()
    before=m.cancelCount
    SelectFullLiveCategory()
    check_value("Category PIN does not cancel the playing renderer before confirmation",true,m.pinRequests=1 and m.cancelCount=before and m.categoryLoads=0)
    row=m.categories[1] : m.categories[1]=m.categories[2] : m.categories[2]=row
    UnlockAndOpenPending()
    check_value("Category PIN opens exactly its reordered target",true,m.adultUnlocked and m.catIdx=2 and m.savedLiveCatIdx=2 and m.categoryLoads=1 and m.fullPanelMode="loading")
    SeedCategoryPinSelection()
    SelectFullLiveCategory()
    m.categories.Delete(1)
    UnlockAndOpenPending()
    check_value("Removed category cannot authorize a replacement",true,m.catIdx=0 and m.categoryLoads=0 and not m.adultUnlocked)
    SeedCategoryPinSelection()
    SelectFullLiveCategory()
    m.categories[2]={id:20,adult:true}
    UnlockAndOpenPending()
    check_value("Duplicate category identity cannot authorize access",true,m.catIdx=0 and m.categoryLoads=0 and not m.adultUnlocked)
    SeedCategoryPinSelection()
    SelectFullLiveCategory()
    m.pinCatalogContext="provider-config-B"
    UnlockAndOpenPending()
    check_value("Category PIN cannot cross same-scope technical replacement",true,m.catIdx=0 and m.categoryLoads=0 and not m.adultUnlocked)
    SeedCategoryPinSelection()
    SelectFullLiveCategory()
    m.recoveryGeneration++
    UnlockAndOpenPending()
    check_value("Retired fullscreen renderer cannot authorize a category",true,m.catIdx=0 and m.categoryLoads=0 and not m.adultUnlocked)
    SeedCategoryPinSelection()
    before=m.cancelCount
    SelectFullLiveCategory()
    PinCancel()
    UnlockAndOpenPending()
    check_value("Cancel keeps the prior playback and denies category grant",true,m.catIdx=0 and m.categoryLoads=0 and not m.adultUnlocked and m.cancelCount=before)
    SeedCategoryPinSelection()
    SelectFullLiveCategory()
    m.top.visible=false
    UnlockAndOpenPending()
    check_value("Hidden Home cannot authorize a category",true,m.catIdx=0 and m.categoryLoads=0 and not m.adultUnlocked)
end sub
