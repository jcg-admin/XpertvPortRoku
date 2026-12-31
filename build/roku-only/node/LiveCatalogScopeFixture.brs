function v4a21() as Dynamic
    return m.portalConfig
end function
function v4a21_activeKv() as String
    if m.portalConfig = invalid then return ""
    return m.portalConfig.kv
end function
function v4a25() as Dynamic
    return m.portalSession
end function
function SameNode(other as Object) as Boolean
    return m.id = other.id
end function
function ObserveField(field as String, callback as String) as Boolean
    return true
end function
function SafeStr(value as Dynamic) as String
    if value = invalid then return ""
    return value.ToStr()
end function
function FirstImageUrl(item as Object) as String
    return ""
end function
function Api_OpTask(operation as String, args as Object) as Dynamic
    return m.offeredTask
end function
sub UnobserveField(field as String)
    m.unobserved = true
end sub
function EventNode() as Object
    return m.sender
end function
function EventData() as Dynamic
    return m.data
end function
function Api_ParseOp(raw as Dynamic) as Dynamic
    m.parses += 1
    return raw
end function
function AdmitLiveCatalogRows(value as Dynamic) as Dynamic
    return value
end function
function RememberLiveCatalogCacheEntry(cache as Object, order as Dynamic, key as String, rows as Object, limit as Integer, kind as String, now as Integer) as Dynamic
    cache[key] = rows
    return order
end function
function GetCatId(cat as Object) as Integer
    return cat.id
end function
function Tern(value as Boolean, yes as Dynamic, no as Dynamic) as Dynamic
    if value then return yes
    return no
end function
function Api_LicenseGone(value as Dynamic) as Boolean
    m.licenseChecks += 1
    return false
end function
sub SetGridError(scope as String, reason as Dynamic)
    m.errors += 1
    m.errorScope = scope
end sub
sub RenderHeader()
end sub
sub RenderGrid()
end sub
sub MaybeEnterPending()
end sub
sub FullCategoryLoaded()
end sub
sub ContinueLiveStartup()
end sub
sub ContinueLiveResume()
end sub
sub MarkVodCacheRetry(key as Dynamic, page as Dynamic)
end sub
sub StartRequest(scope as Dynamic)
    m.scope = scope
    m.portalSession = {portalCode:scope}
    m.portalConfig = {kv:"configuration"}
    m.NAV = [{id:"vivo"}]
    m.navIdx = 0
    m.categories = [{id:7}]
    m.catIdx = 0
    m.activeItemCacheKey = "vivo:7"
    m.activeItemCacheContext = "vivo:7"
    m.activeItemCatalogContext = CurrentPortalCatalogContext()
    m.itemTask = {id:"owned",IsSameNode:SameNode,UnobserveField:UnobserveField}
end sub
function Response(sender as String) as Object
    return {sender:{id:sender,IsSameNode:SameNode},data:{channelList:[{id:7}]},GetRoSGNode:EventNode,GetData:EventData}
end function
sub Main()
    m.failures = 0
    m.parses = 0
    m.errors = 0
    m.licenseChecks = 0
    m.itemCache = {}
    StartRequest("scope-a")
    OnItemsResp(Response("owned"))
    check_value("Current scope accepts owned response", true, m.parses = 1 and m.items[0].id = 7 and m.itemCache["vivo:7"] <> invalid)
    m.itemCache = {}
    m.items = [{id:99}]
    StartRequest("scope-a")
    task = m.itemTask
    m.scope = "scope-b"
    m.portalSession = {portalCode:"scope-b",kv:"configuration"}
    OnItemsResp(Response("owned"))
    check_value("Changed scope cannot display or cache old response", true, m.parses = 1 and m.items[0].id = 99 and m.itemCache["vivo:7"] = invalid)
    check_value("Changed scope retires request and observers", true, m.itemTask = invalid and task.control = "STOP" and task.unobserved = true)
    StartRequest("scope-a")
    task = m.itemTask
    m.scope = invalid
    m.portalSession = invalid
    OnItemsError(Response("owned"))
    check_value("Missing scope cannot trigger provider error handling", true, m.errors = 0 and m.licenseChecks = 0 and m.itemTask = invalid and task.control = "STOP")
    StartRequest("scope-a")
    task = m.itemTask
    OnItemsResp(Response("retired"))
    check_value("Foreign node cannot retire current request", true, m.itemTask <> invalid and task.control <> "STOP" and m.parses = 1)
    OnItemsError(Response("owned"))
    check_value("Current scope still handles owned errors", true, m.errors = 1 and m.licenseChecks = 1 and m.itemTask = invalid)
    StartRequest("scope-a")
    m.scope = invalid
    previousParses = m.parses
    OnItemsResp(Response("owned"))
    check_value("Live works without a local persistence scope", true, m.parses = previousParses + 1 and m.items[0].id = 7)
    StartRequest("scope-a")
    task = m.itemTask
    m.portalSession = {portalCode:"scope-a",token:"private-marker"}
    m.portalConfig = {kv:"new-configuration"}
    previousParses = m.parses
    OnItemsResp(Response("owned"))
    check_value("Changed configuration rejects old response", true, m.parses = previousParses and task.control = "STOP")
    check_value("Context contains no session credentials", true, Instr(1,CurrentPortalCatalogContext(),"private-marker") = 0)
    m.portalConfig = invalid
    check_value("Missing technical configuration is unavailable", true, CurrentPortalCatalogContext() = invalid)
    m.portalConfig = {kv:"configuration"}
    m.portalSession = invalid
    m.activeItemCatalogContext = CurrentPortalCatalogContext()
    check_value("Direct catalog needs no user or session", true, m.activeItemCatalogContext <> invalid)
    StartRequest("scope-a")
    m.itemTask = invalid
    m.sectionTitle = {text:"Catálogo"}
    m.items = []
    m.rawItems = []
    m.offeredTask = {id:"owned",IsSameNode:SameNode,ObserveField:ObserveField,UnobserveField:UnobserveField}
    OpenSeries({contentId:"series-a",name:"Serie"})
    oldErrors = m.errors
    OnItemsError(Response("owned"))
    check_value("Owned episode error remains actionable", true, m.errors = oldErrors + 1 and m.errorScope = "itemData" and m.itemTask = invalid)
    m.offeredTask = {id:"owned",IsSameNode:SameNode,ObserveField:ObserveField,UnobserveField:UnobserveField}
    OpenSeries({contentId:"series-a",name:"Serie"})
    m.seriesContentId = "series-b"
    oldErrors = m.errors
    task = m.itemTask
    OnItemsError(Response("owned"))
    check_value("Retired episode error cannot affect a different series", true, m.errors = oldErrors and m.itemTask = invalid and task.control = "STOP")
    print "FAILURES="; m.failures
end sub
