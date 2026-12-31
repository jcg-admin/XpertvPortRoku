function SameNode(other as Object) as Boolean
    return m.id = other.id
end function
function Datum() as String
    return m.payload
end function
function Sender() as Object
    return m.task
end function
function Api_ParseOp(raw as String) as Dynamic
    m.parseCount = m.parseCount + 1
    if raw = "bad" then return invalid
    return {channelList:[{id:1}]}
end function
function Tern(value as Boolean, yes as Dynamic, no as Dynamic) as Dynamic
    if value then return yes
    return no
end function
function Api_LicenseGone(raw as Dynamic) as Boolean
    m.recoveryChecks = m.recoveryChecks + 1
    return false
end function
sub SetGridError(op as String, raw as Dynamic)
    m.gridState = "error"
end sub
function TryNextStartupCategory() as Boolean
    return false
end function
sub RenderFullLivePanel()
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
    m.resumeCount = m.resumeCount + 1
end sub
sub Main()
    m.failures = 0
    m.parseCount = 0
    m.resumeCount = 0
    m.recoveryChecks = 0
    m.itemCache = {}
    m.activeItemCacheKey = "current"
    task = {id:1, IsSameNode:SameNode}
    stale = {id:2, IsSameNode:SameNode}
    accepted = {task:task, payload:"good", GetRoSGNode:Sender, GetData:Datum}
    retired = {task:stale, payload:"bad", GetRoSGNode:Sender, GetData:Datum}
    m.itemTask = task
    m.activeItemCatalogContext = "fixture"
    OnItemsResp(retired)
    check_value("Other category may not parse or consume current request", true, m.parseCount = 0 and m.itemTask <> invalid)
    OnItemsResp(accepted)
    check_value("Current rows publish once to cache and retire", true, m.itemTask = invalid and m.itemCache.current.Count() = 1 and m.resumeCount = 1)
    OnItemsResp(accepted)
    check_value("Duplicate current response cannot re-run continuation", 1, m.resumeCount)
    OnItemsError(accepted)
    check_value("Queued current error cannot erase ready rows", "ready", m.gridState)
    m.itemTask = task
    m.activeItemCatalogContext = "fixture"
    m.recoveryChecks = 0
    OnItemsError(accepted)
    OnItemsError(accepted)
    check_value("Owned failure is terminal once", true, m.itemTask = invalid and m.recoveryChecks = 1 and m.gridState = "error")
    print "FAILURES=";m.failures
end sub
