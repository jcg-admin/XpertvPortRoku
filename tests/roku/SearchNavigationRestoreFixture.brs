function CurrentWatchScope() as Dynamic
    return m.scope
end function
function SafeStr(value as Dynamic) as String
    if value = invalid then return ""
    return value.ToStr()
end function
function Tern(value as Boolean,yes as Dynamic,no as Dynamic) as Dynamic
    if value then return yes
    return no
end function
function Api_OpTask(op as String,args as Object) as Dynamic
    m.requests.Push({op:op,args:args})
    return invalid
end function
sub RetireCatalogItemTask()
end sub
sub RenderHeader()
end sub
sub RenderRail()
end sub
sub RenderCategories()
end sub
sub RenderGrid()
end sub
sub MaybeEnterPending()
end sub
sub EnsureRowVisible()
end sub
function IsVodFilterContext() as Boolean
    return true
end function
function VodCodecForItem(item as Object) as String
    return ""
end function
function IsFavCat(item as Object) as Boolean
    return false
end function
sub LoadItemsForCurrentCategory()
    m.items = [] : m.rawItems = [] : m.gridState = "empty"
end sub
sub SetGridError(scope as String,detail as Dynamic)
    m.gridState = "error"
end sub
sub ShowSearchDialog()
    m.keyboards++
end sub
sub Unobserve(field as String)
    m.detached++
end sub
function SameTask(other as Object) as Boolean
    return m.key = other.key
end function
function EventNode() as Object
    return m.node
end function
function EventData() as String
    return "fixture"
end function
function Api_ParseOp(value as String) as Dynamic
    m.parses++
    return {resourceResult:{resourceList:[]}}
end function
function WatchContextId(value as Dynamic) as Boolean
    return Type(value) = "String" and value <> ""
end function
function GRID_COLS() as Integer
    return 2
end function
sub PrepareSearch()
    m.scope = "v1:aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa"
    m.NAV = [{id:"search",label:"Buscar"},{id:"settings",label:"Ajustes"}]
    m.navIdx = 0 : m.navCursor = 0 : m.section = "search" : m.region = "grid"
    m.searchQuery = "owned query" : m.lastSearch = m.searchQuery
    m.searchViewScope = m.scope
    m.searchViewScopeBound = true
    m.parses = 0
    m.searchPage = 2 : m.searchPendingPage = 3 : m.searchExhausted = false : m.searchPageFailed = false
    m.searchTask = {key:"owned",IsSameNode:SameTask,control:"RUN",UnobserveField:Unobserve,detached:0}
    m.rawItems = [{contentId:"movie",_searchResultKind:"resourceList"},{contentId:"same",_searchResultKind:"resourceList"},{contentId:"same",_searchResultKind:"seriesList"}]
    m.items = m.rawItems
    m.gridIdx = 2 : m.rowOffset = 1 : m.vodFilter = "all" : m.gridState = "ready"
    m.player = {visible:false} : m.categories = [] : m.catCache = {}
    m.sectionTitle = {text:""} : m.requests = [] : m.keyboards = 0
    m.searchSnapshot = invalid
    m.pendingEnter = false
end sub
sub Main()
    m.failures = 0
    PrepareSearch()
    task = m.searchTask
    SetSection(1)
    check_value("Leaving search retires active page owner", true,task.control = "STOP" and task.detached = 2)
    m.navCursor = 0
    EnterContent()
    check_value("Returning restores query without opening a new keyboard", true,m.navIdx = 0 and m.searchQuery = "owned query" and m.keyboards = 0)
    check_value("Returning restores admitted rows and exact result kind", true,m.items.Count() = 3 and m.gridIdx = 2 and m.items[m.gridIdx]._searchResultKind = "seriesList")
    check_value("Cancelled later page remains an explicit retry", true,m.searchPage = 2 and m.searchPageFailed = true and m.searchTask = invalid)
    check_value("Restoration does not issue provider requests", 0,m.requests.Count())
    if m.navIdx = 0 then RequestMoreSearchResults()
    check_value("Only explicit retry requests the cancelled page", true,m.requests.Count() = 1 and m.requests[0].op = "search" and m.requests[0].args.page = 3)
    PrepareSearch()
    SetSection(1)
    m.scope = "v1:bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb"
    m.navCursor = 0
    EnterContent()
    check_value("Changed technical namespace does not restore prior query/results", true,m.navIdx = 1 and m.keyboards = 1)
    PrepareSearch()
    SetSection(1)
    m.navCursor = 0
    EnterContent()
    if m.navIdx = 0
        m.region = "nav" : m.navCursor = 0
        EnterContent()
    end if
    check_value("Explicit search edit remains accessible", 1,m.keyboards)
    check_value("Search edit does not discard the restored row", true,m.items.Count() = 3 and m.gridIdx = 2)
    PrepareSearch()
    task = m.searchTask
    m.scope = "v1:bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb"
    OnSearchResp({node:task,GetRoSGNode:EventNode,GetData:EventData})
    check_value("Namespace changes retire current task before parsing", true,m.parses = 0 and m.searchTask = invalid and task.control = "STOP" and m.items.Count() = 0)
    PrepareSearch()
    m.rawItems = [] : m.items = [] : m.searchPage = 0 : m.searchPendingPage = 1 : m.gridState = "loading"
    SetSection(1)
    m.navCursor = 0
    EnterContent()
    check_value("Cancelled first page restores explicit retry rather than loading forever", true,m.navIdx = 0 and m.gridState = "error" and m.searchPage = 0 and m.requests.Count() = 0)
    PrepareSearch()
    for i = 1 to 130
        m.rawItems.Push({contentId:"extra" + i.ToStr(),_searchResultKind:"resourceList"})
    end for
    SetSection(1)
    m.navCursor = 0
    EnterContent()
    check_value("Oversized snapshot keeps query but never pretends partial rows are complete", true,m.navIdx = 0 and m.gridState = "error" and m.rawItems.Count() = 0 and m.searchQuery = "owned query" and m.searchExhausted = false)

end sub
