function OwnFixtureNode(other as Dynamic) as Boolean
    if other = invalid then return false
    return m.token = other.token
end function
function ObserveFixture(name as String, callback as String) as Boolean
    if name = m.reject then return false
    m.observers[name] = callback
    return true
end function
sub UnobserveFixture(name as String)
    m.observers.Delete(name)
end sub
function Api_OpTask(op as String, args as Object) as Dynamic
    return m.offered
end function
function GetCatId(cat as Object) as Integer
    return cat.id
end function
function IsFavCat(cat as Object) as Boolean
    return false
end function
function IsVodSection(section as String) as Boolean
    return false
end function
function Api_LicenseGone(payload as Dynamic) as Boolean
    return false
end function
function TryNextStartupCategory() as Boolean
    m.startupRetries = m.startupRetries + 1
    return true
end function
sub SetGridError(scope as String, detail as Dynamic)
    m.errorScope = scope
    m.errorDetail = detail
end sub
sub RenderGrid()
end sub
sub RenderFullLivePanel()
    m.panelRenders = m.panelRenders + 1
end sub
function FixtureSource() as Dynamic
    return m.sender
end function
function FixtureError() as Dynamic
    return "unexpected_retired_error"
end function
sub ResetLiveItems(reject as String, startup as Boolean, panel as Boolean)
    m.NAV = [{id:"vivo"}]
    m.navIdx = 0
    m.catIdx = 0
    m.categories = [{id:4}]
    m.itemCache = {}
    m.itemTask = invalid
    m.activeItemCacheKey = invalid
    m.startupActive = startup
    m.fullPanelWaiting = panel
    m.fullPanelMode = "waiting"
    m.startupRetries = 0
    m.panelRenders = 0
    m.errorScope = ""
    m.errorDetail = ""
    m.offered = {token:"offered", control:"", reject:reject, observers:{}, ObserveField:ObserveFixture, UnobserveField:UnobserveFixture, IsSameNode:OwnFixtureNode}
end sub
sub Main()
    m.failures = 0
    ResetLiveItems("rawResp", false, true)
    LoadItemsForCurrentCategory()
    check_value("Rejected response observer does not admit a running owner", true, m.itemTask = invalid and m.activeItemCacheKey = invalid and m.offered.control = "STOP")
    check_value("Rejected response removes both registrations", 0, m.offered.observers.Count())
    check_value("Rejected panel request restores category fallback", true, not m.fullPanelWaiting and m.panelRenders = 1 and m.errorScope = "channelList" and m.errorDetail = "operation_unavailable")
    ResetLiveItems("error", true, false)
    LoadItemsForCurrentCategory()
    check_value("Rejected error observer does not admit a running owner", true, m.itemTask = invalid and m.activeItemCacheKey = invalid and m.offered.control = "STOP")
    check_value("Rejected error removes both registrations", 0, m.offered.observers.Count())
    check_value("Rejected startup request delegates to next category", true, m.startupRetries = 1 and m.errorScope = "")
    ResetLiveItems("", false, false)
    LoadItemsForCurrentCategory()
    check_value("Two registered terminal callbacks admit the request", true, m.itemTask.token = m.offered.token and m.activeItemCacheKey = "vivo:4" and m.offered.control = "RUN" and m.offered.observers.Count() = 2)
    OnItemsError({sender:{token:"retired"}, GetRoSGNode:FixtureSource, GetData:FixtureError})
    check_value("Retired task cannot clear the enrolled successor", true, m.itemTask.token = m.offered.token and m.errorScope = "")
    for each mode in ["fresh","expired","foreign","reversed","explicit"]
        ResetLiveItems("",false,false)
        m.itemCache = {"vivo:4":[{channelCode:"cached-channel",name:"Cached"}]}
        now = CreateObject("roDateTime").AsSeconds()
        scope = "v1:" + String(64,"a")
        stamp = {scope:scope,catalogContext:CurrentPortalCatalogContext(),at:now}
        if mode = "expired" then stamp.at = now - 120
        if mode = "reversed" then stamp.at = now + 60
        if mode = "foreign" then stamp.scope = "v1:" + String(64,"b")
        m.fixtureLiveScope = scope
        m.liveCatalogCacheStamps = {"items:vivo:4":stamp}
        LoadItemsForCurrentCategory(mode <> "explicit")
        if mode = "fresh"
            check_value("Fresh Live scope restores exact channel identity", true, m.itemTask = invalid and m.items[0].channelCode = "cached-channel")
        else
            check_value("Live " + mode + " requires fresh owner", true, m.itemTask <> invalid and m.offered.control = "RUN")
        end if
    end for
    if m.testContextGuard = true
        ResetLiveItems("",false,false)
        m.fixturePortalContextInvalid = true
        LoadItemsForCurrentCategory()
        check_value("Missing provider context releases observers without starting", true, m.itemTask = invalid and m.offered.control = "STOP" and m.offered.observers.Count() = 0 and m.errorScope = "channelList")
        m.fixturePortalContextInvalid = false
    end if
    print "FAILURES="; m.failures.ToStr()
end sub

sub RenderHeader()
end sub
sub MaybeEnterPending()
end sub
sub FullCategoryLoaded()
end sub
sub ContinueLiveStartup()
end sub
sub ContinueLiveResume()
end sub
function Tern(value as Boolean,yes as Dynamic,no as Dynamic) as Dynamic
    if value then return yes
    return no
end function
