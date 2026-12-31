function v4a21() as Dynamic
    return {}
end function
function v4a21_activeKv() as String
    return m.catalogVersion
end function
function v4a25() as Dynamic
    return {portalCode:"fixture-provider"}
end function

function EventNode() as Object
    return m.owner
end function

function EventData() as Dynamic
    return m.value
end function

function SameNode(other as Dynamic) as Boolean
    return other <> invalid and m.id = other.id
end function

function Api_ParseOp(value as Dynamic) as Dynamic
    m.parseCount = m.parseCount + 1
    return value
end function

function Tern(value as Boolean, yes as String, no as String) as String
    if value then return yes
    return no
end function

sub SetGridError(scope as String, reason as String)
    m.errorCount = m.errorCount + 1
end sub

sub RenderHeader()
end sub
sub RenderGrid()
end sub
sub MaybeEnterPending()
    m.focusEffects = m.focusEffects + 1
end sub
sub FullCategoryLoaded()
end sub
sub ContinueLiveStartup()
end sub
sub ContinueLiveResume()
end sub

function IsFavCat(cat as Object) as Boolean
    return cat.favorite
end function
function FavItems() as Object
    return [{id:"favorite"}]
end function
function IsVodSection(section as String) as Boolean
    return false
end function
function GetCatId(cat as Object) as Integer
    return cat.id
end function
function Api_OpTask(operation as String, args as Object) as Dynamic
    m.networkCalls = m.networkCalls + 1
    return m.futureTask
end function
sub LoadVodPage(page as Integer)
end sub
sub ClosePlayer()
end sub

sub CheckLocalCategory(favorite as Boolean, expected as String)
    m.NAV = [{id:"live"}]
    m.navIdx = 0
    m.categories = [{id:23, favorite:favorite}]
    m.catIdx = 0
    m.itemCache = {"live:23":[{id:"cached"}]}
    m.liveCatalogCacheStamps = {"items:live:23":{scope:"v1:"+String(64,"a"),catalogContext:CurrentPortalCatalogContext(),at:CreateObject("roDateTime").AsSeconds()}}
    m.activeItemCacheKey = "old_category"
    m.parseCount = 0
    m.focusEffects = 0
    m.networkCalls = 0
    old = {id:"inflight", IsSameNode:SameNode, UnobserveField:UnobserveFixtureTask, control:"RUN"}
    m.itemTask = old
    LoadItemsForCurrentCategory()
    check_value("Local category renders immediately", expected, m.items[0].id)
    check_value("Local category starts no HTTP task", 0, m.networkCalls)
    check_value("Local category stops the outgoing task", "STOP", old.control)
    check_value("Local category clears outgoing ownership", true, m.itemTask = invalid and m.activeItemCacheKey = invalid)
    OnItemsResp({owner:old, value:{channelList:["late"]}, GetRoSGNode:EventNode, GetData:EventData})
    check_value("Late response leaves local rows and focus", true, m.items[0].id = expected and m.focusEffects = 1)
    check_value("Late response is not parsed or cached", true, m.parseCount = 0 and m.itemCache.old_category = invalid)
end sub

sub RenderFullLivePanel()
    m.fullPanelRendered += 1
end sub
sub VerifyMalformedReplyRecovery()
    m.fullPanelWaiting = true
    m.fullPanelMode = "loading"
    m.fullPanelRendered = 0
    m.errorCount = 0
    m.itemTask = {id:"current", IsSameNode:SameNode}
    m.activeItemCacheKey = "malformed"
    m.activeItemCatalogContext = CurrentPortalCatalogContext()
    m.items = [{id:"previous"}]
    owner = m.itemTask
    OnItemsResp({owner:owner, value:{channelList:[false]}, GetRoSGNode:EventNode, GetData:EventData})
    check_value("Malformed owned reply returns fullscreen panel to categories", true, not m.fullPanelWaiting and m.fullPanelMode = "categories" and m.fullPanelRendered = 1)
    check_value("Malformed reply retains previous channels without caching", true, m.errorCount = 1 and m.items[0].id = "previous" and m.itemCache.malformed = invalid and m.itemTask = invalid)
end sub
sub Main()
    m.failures = 0
    m.catalogVersion="config-a"
    m.player = {visible:false}
    m.NAV = [{id:"live"}]
    m.navIdx = 0
    m.categories = [{id:23, favorite:false}]
    m.catIdx = 0
    m.parseCount = 0
    m.errorCount = 0
    m.focusEffects = 0
    m.gridIdx = 3
    m.rowOffset = 2
    m.gridState = "ready"
    m.items = ["existing"]
    m.activeItemCacheKey = "new_category"
    m.itemCache = {}
    retired = {id:"old", IsSameNode:SameNode}
    active = {id:"new", IsSameNode:SameNode}
    m.itemTask = active
    m.activeItemCatalogContext = CurrentPortalCatalogContext()
    OnItemsResp({owner:retired, value:{channelList:["old_category"]}, GetRoSGNode:EventNode, GetData:EventData})
    check_value("Retired payload is not parsed", 0, m.parseCount)
    check_value("Visible rows remain in current category", "existing", m.items[0])
    check_value("Current category cache is not poisoned", true, m.itemCache.new_category = invalid)
    check_value("Current selection is not reset", 3, m.gridIdx)
    check_value("Retired response does not enter pending focus", 0, m.focusEffects)

    m.parseCount = 0
    m.focusEffects = 0
    OnItemsResp({owner:active, value:{channelList:[{id:"new_item"}]}, GetRoSGNode:EventNode, GetData:EventData})
    check_value("Active category is rendered and cached", "new_item", m.itemCache.new_category[0].id)
    check_value("Active response drives pending focus once", 1, m.focusEffects)
    CheckLocalCategory(false, "cached")
    CheckLocalCategory(true, "favorite")
    if CheckMalformedRecovery() then VerifyMalformedReplyRecovery()
    if CheckUnavailableStart() then VerifyUnavailableStart()
    if IncludeStartupMalformedCase() then VerifyStartupMalformedReply()
    if IncludeEmptyEnvelopeCase() then VerifyEmptyEnvelope()
    if IncludeStartupTaskCase() then VerifyStartupTaskFailure()
    if IncludeEmptyCacheCase()
        VerifyRevisitAfterEmpty()
        VerifyTechnicalContextRetirement()
    end if
    print "FAILURES="; m.failures.ToStr()
end sub

function ObserveFixtureTask(field as String, observer as String) as Boolean
    return true
end function
sub UnobserveFixtureTask(field as String)
    if m.detached = invalid then m.detached = 0
    m.detached++
end sub

sub VerifyUnavailableStart()
    m.NAV = [{id:"live"}]
    m.navIdx = 0
    m.categories = [{id:23, favorite:false}]
    m.catIdx = 0
    m.itemCache = {}
    m.items = [{id:"previous"}]
    m.fullPanelWaiting = true
    m.fullPanelMode = "loading"
    m.fullPanelRendered = 0
    m.errorCount = 0
    m.futureTask = invalid
    LoadItemsForCurrentCategory()
    check_value("Unavailable request releases the waiting fullscreen panel", true, not m.fullPanelWaiting and m.fullPanelMode = "categories" and m.fullPanelRendered = 1)
    check_value("Unavailable request leaves no ownership or cache entry", true, m.itemTask = invalid and m.activeItemCacheKey = invalid and m.itemCache.Count() = 0 and m.errorCount = 1)
    m.futureTask = {id:"fresh", IsSameNode:SameNode, ObserveField:ObserveFixtureTask}
    LoadItemsForCurrentCategory()
    OnItemsResp({owner:m.futureTask, value:{channelList:[{id:"recovered"}]}, GetRoSGNode:EventNode, GetData:EventData})
    check_value("A new request can restore the current rows", true, m.gridState = "ready" and m.items[0].id = "recovered" and m.itemCache["live:23"][0].id = "recovered")
end sub

function TryNextStartupCategory() as Boolean
    m.startupAttempts += 1
    return m.noNextStartupCategory <> true
end function

sub VerifyStartupMalformedReply()
    m.startupActive = true
    m.startupAttempts = 0
    m.errorCount = 0
    owner = {id:"startup", IsSameNode:SameNode}
    m.itemTask = owner
    m.activeItemCacheKey = "first"
    m.activeItemCatalogContext = CurrentPortalCatalogContext()
    OnItemsResp({owner:owner, value:{channelList:[false]}, GetRoSGNode:EventNode, GetData:EventData})
    check_value("Malformed startup response tries the next category without publishing", true, m.startupAttempts = 1 and m.errorCount = 0 and m.itemTask = invalid and m.activeItemCacheKey = invalid)
end sub

sub VerifyEmptyEnvelope()
    m.startupActive = false
    m.fullPanelWaiting = false
    m.itemCache = {}
    m.items = [{id:"previous"}]
    m.errorCount = 0
    owner = {id:"current-envelope", IsSameNode:SameNode}
    m.itemTask = owner
    m.activeItemCacheKey = "current"
    m.activeItemCatalogContext = CurrentPortalCatalogContext()
    OnItemsResp({owner:owner, value:{}, GetRoSGNode:EventNode, GetData:EventData})
    check_value("Missing channel list cannot evict rows or write an empty cache", true, m.errorCount = 1 and m.items.Count() = 1 and m.itemCache.current = invalid)
    m.errorCount = 0
    m.itemTask = owner
    m.activeItemCacheKey = "current"
    m.activeItemCatalogContext = CurrentPortalCatalogContext()
    OnItemsResp({owner:owner, value:{channelList:[]}, GetRoSGNode:EventNode, GetData:EventData})
    check_value("Explicit empty channel list may be cached", true, m.errorCount = 0 and m.items.Count() = 0 and Type(m.itemCache.current) = "roArray")
end sub

sub VerifyStartupTaskFailure()
    m.NAV = [{id:"vivo"}]
    m.navIdx = 0
    m.catIdx = 0
    m.categories = [{id:23, favorite:false}]
    m.itemCache = {}
    m.futureTask = invalid
    m.startupActive = true
    m.startupAttempts = 0
    m.errorCount = 0
    m.noNextStartupCategory = false
    LoadItemsForCurrentCategory()
    check_value("Startup task allocation failure tries next category", true, m.startupAttempts = 1 and m.errorCount = 0 and m.activeItemCacheKey = invalid)
    m.noNextStartupCategory = true
    LoadItemsForCurrentCategory()
    check_value("Exhausted startup reports failure and releases startup state", true, not m.startupActive and m.startupAttempts = 2 and m.errorCount = 1)
end sub

sub VerifyRevisitAfterEmpty()
    m.NAV = [{id:"vivo"}]
    m.navIdx = 0
    m.catIdx = 0
    m.categories = [{id:23, favorite:false}]
    m.itemCache = {}
    m.networkCalls = 0
    m.startupActive = false
    m.futureTask = {id:"initial", IsSameNode:SameNode, ObserveField:ObserveFixtureTask}
    LoadItemsForCurrentCategory()
    OnItemsResp({owner:m.futureTask, value:{channelList:[]}, GetRoSGNode:EventNode, GetData:EventData})
    m.futureTask = {id:"revisit", IsSameNode:SameNode, ObserveField:ObserveFixtureTask}
    LoadItemsForCurrentCategory()
    check_value("Revisiting an empty Live category asks for current channels", true, m.networkCalls = 2 and m.itemTask <> invalid and m.gridState = "loading")
    OnItemsResp({owner:m.futureTask, value:{channelList:[{id:"now-available"}]}, GetRoSGNode:EventNode, GetData:EventData})
    check_value("Channels that appear later can replace the cached empty category", true, m.gridState = "ready" and m.items.Count() = 1 and m.items[0].id = "now-available")
end sub

sub VerifyTechnicalContextRetirement()
    m.NAV=[{id:"vivo"}] : m.navIdx=0 : m.catIdx=0
    m.categories=[{id:23,favorite:false}]
    m.itemCache={} : m.items=[{id:"retained"}]
    m.catalogVersion="config-a"
    m.startupActive=false
    m.futureTask={id:"provider-owner",IsSameNode:SameNode,ObserveField:ObserveFixtureTask,UnobserveField:UnobserveFixtureTask,detached:0}
    LoadItemsForCurrentCategory()
    owner=m.itemTask
    check_value("Real request captures category and technical context before RUN",true,owner<>invalid and owner.control="RUN" and m.activeItemCacheContext="vivo:23" and m.activeItemCatalogContext=CurrentPortalCatalogContext())
    m.catalogVersion="config-b"
    parses=m.parseCount : focus=m.focusEffects
    OnItemsResp({owner:owner,value:{channelList:[{id:"old-provider"}]},GetRoSGNode:EventNode,GetData:EventData})
    check_value("Provider change retires owned category response before data or focus",true,m.itemTask=invalid and owner.control="STOP" and owner.detached=2 and m.items[0].id="retained" and m.parseCount=parses and m.focusEffects=focus and m.itemCache.Count()=0)
end sub
