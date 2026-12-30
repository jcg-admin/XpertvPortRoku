function CurrentWatchScope() as Dynamic
    return "v1:aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa"
end function
function SourceNode() as Object
    return m.owner
end function
function ResponseData() as Object
    return m.payload
end function
function SameRequest(other as Object) as Boolean
    return m.requestId = other.requestId
end function
function ObserveRequest(field as String, callback as String) as Boolean
    return true
end function
sub UnobserveRequest(field as String)
end sub
function Api_OpTask(operation as String, parameters as Object) as Object
    if operation <> "search" then stop
    m.requests.Push(parameters.value)
    if m.pages <> invalid then m.pages.Push(parameters.page)
    return {requestId:m.requests.Count(), ObserveField:ObserveRequest, UnobserveField:UnobserveRequest, IsSameNode:SameRequest}
end function
function Api_ParseOp(data as Dynamic) as Dynamic
    m.parses += 1
    return data
end function
function IsLocked(item as Object) as Boolean
    return false
end function
function ItemCode(item as Object) as String
    return item.contentId
end function
function SafeStr(value as Dynamic) as String
    if value = invalid then return ""
    return value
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
    return 4
end function
function VisRows() as Integer
    return 2
end function
sub RenderHeader()
end sub
sub RenderRail()
end sub
sub RenderGrid()
end sub
sub VodFilterPref_Save(value as String)
    m.savedFixtureFilter = value
end sub
sub ShowUiNotice(message as String)
end sub
function VodFilterLabel() as String
    return m.vodFilter
end function
function SearchEvent(task as Object, rows as Object) as Object
    return {owner:task, payload:{resourceResult:{resourceList:rows}}, GetRoSGNode:SourceNode, GetData:ResponseData}
end function
sub Main()
    m.failures = 0
    m.NAV = [{id:"search"}]
    m.navIdx = 0
    m.sectionTitle = {text:""}
    m.searchTask = invalid
    m.vodFilter = "all"
    m.requests = []
    m.parses = 0
    RunSearch("first query")
    former = m.searchTask
    OnSearchResp(SearchEvent(former, [{contentId:"previous-result"}]))
    RunSearch("second query")
    current = m.searchTask
    check_value("The new query retires the previous raw results", 0, m.rawItems.Count())
    CycleVodFilter()
    check_value("Filtering a pending query cannot display its predecessor", true, m.items.Count() = 0 and m.gridState = "loading")
    check_value("The same current request remains active and filter is saved", true, m.searchTask.IsSameNode(current) and m.requests.Count() = 2 and m.savedFixtureFilter = "hide_hevc")
    OnSearchResp(SearchEvent(former, [{contentId:"late-result"}]))
    check_value("Late former-query response is not parsed", 1, m.parses)
    OnSearchResp(SearchEvent(current, [{contentId:"current-result"}]))
    check_value("Only the current query publishes a visible row", true, m.items.Count() = 1 and m.items[0].contentId = "current-result" and m.gridState = "ready")
    RunSearch("empty query")
    OnSearchResp(SearchEvent(m.searchTask, []))
    check_value("A completed empty query still shows an empty catalog", true, m.items.Count() = 0 and m.gridState = "empty")
    CheckFilterKeepsSearchError()
    CheckFilterKeepsResultKind()
    CheckDemandSearchPaging()
    print "FAILURES="; m.failures.ToStr()
end sub

sub CheckFilterKeepsSearchError()
    RunSearch("failed query")
    task = m.searchTask
    bad = {owner:task, payload:{resourceResult:"malformed"}, GetRoSGNode:SourceNode, GetData:ResponseData}
    OnSearchResp(bad)
    previousDetail = m.errorDetail
    requestCount = m.requests.Count()
    check_value("The failed search exposes an error before changing its filter", true, m.gridState = "error" and m.gridErrorScope = "search")
    CycleVodFilter()
    check_value("Changing the filter keeps the same query retryable", true, m.gridState = "error" and m.errorDetail = previousDetail and m.lastSearch = "failed query" and m.region = "grid" and m.requests.Count() = requestCount and m.savedFixtureFilter = "only_h264")
end sub

sub CheckFilterKeepsResultKind()
    m.vodFilter = "all"
    RunSearch("colliding titles")
    mixed = {resourceResult:{resourceList:[{contentId:"shared",title:"Movie"}]}, seriesResult:{seriesList:[{contentId:"shared",title:"Series"}]}}
    OnSearchResp({owner:m.searchTask,payload:mixed,GetRoSGNode:SourceNode,GetData:ResponseData})
    m.gridIdx = 1
    CycleVodFilter()
    check_value("Filtering keeps the selected series when a movie has the same ID", true, m.items.Count() = 2 and m.items[m.gridIdx].title = "Series")
end sub

function Api_LicenseGone(value as Dynamic) as Boolean
    return false
end function
sub CheckDemandSearchPaging()
    m.pages = []
    m.vodFilter = "all"
    RunSearch("synthetic query")
    first = m.searchTask
    mixed = {resourceResult:{resourceList:[{contentId:"shared",title:"Movie"}]}, seriesResult:{seriesList:[{contentId:"shared",title:"Series"}]}}
    OnSearchResp({owner:first,payload:mixed,GetRoSGNode:SourceNode,GetData:ResponseData})
    m.gridIdx = 1
    m.rowOffset = 1
    check_value("First search page does not automatically request another", "[1]", FormatJson(m.pages))
    m.lastSearch = invalid
    Move("down")
    Move("down")
    check_value("Down at the grid edge starts page two only once", "[1,2]", FormatJson(m.pages))
    check_value("Later pages retain the active term after clearing keyboard history", "synthetic query", m.requests.Peek())
    second = m.searchTask
    OnSearchResp(SearchEvent(first, [{contentId:"late"}]))
    check_value("The old page cannot consume or alter the active second request", true, second <> invalid and m.searchTask <> invalid and m.searchTask.IsSameNode(second) and m.rawItems.Count() = 2)
    if second <> invalid then OnSearchResp(SearchEvent(second, [{contentId:"shared",title:"Duplicate"}, {contentId:"new",title:"New movie"}]))
    check_value("Page two appends new rows by group without stealing focus", true, m.rawItems.Count() = 3 and m.items[m.gridIdx].title = "Series" and m.rowOffset = 1)

    RequestMoreSearchResults()
    failed = m.searchTask
    if failed <> invalid then OnSearchErr(SearchEvent(failed, []))
    check_value("A failed continuation keeps all visible rows", true, m.gridState = "ready" and m.items.Count() = 3)
    RequestMoreSearchResults()
    retried = m.searchTask
    check_value("Continuation requests the same failed page on next demand", "[1,2,3,3]", FormatJson(m.pages))
    if retried <> invalid then OnSearchResp(SearchEvent(retried, [{contentId:"new",title:"Repeated movie"}]))
    ended = RequestMoreSearchResults()
    check_value("A duplicate-only page terminates continuation", true, not ended and m.items.Count() = 3)

    RunSearch("next query")
    active = m.searchTask
    if retried <> invalid then OnSearchResp(SearchEvent(retried, [{contentId:"obsolete"}]))
    OnSearchResp(SearchEvent(active, []))
    ended = RequestMoreSearchResults()
    check_value("A new empty query cannot inherit old rows or pagination", true, not ended and m.items.Count() = 0 and m.gridState = "empty" and FormatJson(m.pages) = "[1,2,3,3,1]")
end sub

sub RenderCategories()
end sub
