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
function Api_OpTask(operation as String, parameters as Object) as Object
    if operation <> "search" then stop
    m.requests.Push(parameters.value)
    return {requestId:m.requests.Count(), ObserveField:ObserveRequest, IsSameNode:SameRequest}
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
