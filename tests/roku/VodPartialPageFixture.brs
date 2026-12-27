function Owner() as Object
    return m.task
end function
function Payload() as Dynamic
    return m.payload
end function
function SameTask(other as Object) as Boolean
    return m.identifier = other.identifier
end function
sub Observe(field as String, callback as String)
end sub
function Api_OpTask(operation as String, args as Object) as Object
    m.requests.Push(args.page)
    return {identifier:m.requests.Count(), IsSameNode:SameTask, ObserveField:Observe}
end function
function Api_ParseOp(data as Dynamic) as Dynamic
    return data
end function
function Api_LicenseGone(data as Dynamic) as Boolean
    return false
end function
function ItemCode(item as Object) as String
    return item.contentId
end function
function SafeStr(value as Dynamic) as String
    if value = invalid then return ""
    return value
end function
function IsVodSection(id as String) as Boolean
    return id = "movies"
end function
function IsVodFilterContext() as Boolean
    return true
end function
function VodCodecForItem(item as Object) as String
    return "H.264/AVC"
end function
function CatalogViewportOffset(row as Integer, offset as Integer, visible as Integer) as Integer
    return offset
end function
function GRID_COLS() as Integer
    return 2
end function
function VisRows() as Integer
    return 2
end function
sub RenderHeader()
end sub
sub RenderGrid()
end sub
sub SetGridError(scope as String, detail as Dynamic)
    m.gridState = "error"
end sub
sub MaybeEnterPending()
end sub
function EventFor(task as Object, value as Dynamic) as Object
    return {task:task, payload:value, GetData:Payload, GetRoSGNode:Owner}
end function
sub PreparePage()
    m.navIdx = 0
    m.catIdx = 0
    m.NAV = [{id:"movies", vodCol:1}]
    m.categories = [{tag:"sample"}]
    m.vodFilter = "all"
    m.seriesMode = false
    m.rawItems = [{contentId:"A"}, {contentId:"B"}]
    m.items = m.rawItems
    m.gridIdx = 1
    m.rowOffset = 3
    m.gridState = "ready"
    m.region = "grid"
    m.vodTotal = 10
    m.vodPage = 1
    m.vodLoadingMore = false
    m.vodAutoFetchCount = 0
    m.vodFailedPage = invalid
    m.vodRetryInFlight = false
    m.itemTask = invalid
    m.requests = []
    LoadVodPage(2)
end sub
sub Main()
    m.failures = 0
    PreparePage()
    retired = m.itemTask
    OnVodPageError(EventFor(retired, "timeout_20s"))
    check_value("Timeout preserves ordered tiles, selection, viewport and cursor", true, m.items.Count() = 2 and m.items[0].contentId = "A" and m.items[1].contentId = "B" and m.gridIdx = 1 and m.rowOffset = 3 and m.vodPage = 1 and m.gridState = "ready")
    check_value("Partial notice offers one explicit action", true, Instr(1, VodPartialPageNotice(), "Reintentar") > 0)
    EnsureRowVisible()
    EnsureRowVisible()
    check_value("Viewport cannot silently retry a failed page", 1, m.requests.Count())
    retryStarted = RetryFailedVodPage()
    check_value("User retries the same page once", true, retryStarted and FormatJson(m.requests) = "[2,2]")
    RetryFailedVodPage()
    check_value("Repeated retry press does not launch a duplicate", true, m.requests.Count() <= 2)
    OnVodPageResp(EventFor(retired, {assetList:[{contentId:"stale"}],totalSize:3}))
    check_value("Old task callback does not move cursor or change tiles", true, m.rawItems.Count() = 2 and m.vodPage = 1)
    OnVodPageResp(EventFor(m.itemTask, {assetList:[{contentId:"C"}],totalSize:3}))
    check_value("Retry success appends once and preserves focused item", true, m.rawItems.Count() = 3 and m.rawItems[2].contentId = "C" and m.items[m.gridIdx].contentId = "B" and m.vodPage = 2 and VodPartialPageNotice() = "")
    PreparePage()
    OnVodPageResp(EventFor(m.itemTask, {assetList:[{contentId:"A"}],totalSize:10}))
    check_value("Duplicate-only page cannot auto-fetch through viewport refresh", 1, m.requests.Count())
    check_value("Duplicate-only page advances once without losing loop state", true, m.vodPage = 2 and m.rawItems.Count() = 2)
    PreparePage()
    m.rawItems = []
    OnVodPageError(EventFor(m.itemTask, "timeout_11s"))
    check_value("Initial timeout remains a full catalog error", "error", m.gridState)
    for each filter in ["all", "only_h264"]
        PreparePage()
        m.vodFilter = filter
        OnVodPageError(EventFor(m.itemTask, "timeout_20s"))
        RetryFailedVodPage()
        if not m.vodLoadingMore then LoadVodPage(2)
        OnVodPageResp(EventFor(m.itemTask, {assetList:[{contentId:"C"}],totalSize:10}))
        check_value("Explicit retry waits for navigation: " + filter, true, FormatJson(m.requests) = "[2,2]" and m.rawItems.Count() = 3 and m.vodPage = 2 and not m.vodLoadingMore)
    end for
    print "FAILURES="; m.failures.ToStr()
end sub
