function v4a21() as Dynamic
    return {}
end function
function v4a21_activeKv() as String
    return m.catalogVersion
end function
function v4a25() as Dynamic
    return {portalCode:"provider"}
end function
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
    if m.allocateSearchTasks = true then return {key:"task-" + m.requests.Count().ToStr(),IsSameNode:SameTask,UnobserveField:Unobserve,ObserveField:ObserveInflightTask,detached:0}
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
    if m.response <> invalid then return m.response
    return {resourceResult:{resourceList:[]}}
end function
function GRID_COLS() as Integer
    return 2
end function
sub PrepareSearch()
    m.catalogVersion = "config-a"
    m.licenseChecks = 0
    m.response = invalid
    m.allocateSearchTasks = false
    m.scope = "v1:aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa"
    m.NAV = [{id:"search",label:"Buscar"},{id:"settings",label:"Ajustes"}]
    m.navIdx = 0 : m.navCursor = 0 : m.section = "search" : m.region = "grid"
    m.searchQuery = "owned query" : m.lastSearch = m.searchQuery
    m.searchAlternateQuery = invalid
    m.searchViewCatalogContext = CurrentPortalCatalogContext()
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
    m.searchTypeFilter = "all" : m.searchTypeCursor = 0
    m.vodDetailMode = "" : m.vodRetainedDetail = invalid
    m.pendingEnter = false
end sub
sub Main()
    m.failures = 0
    if IncludeInflightSearch()
        CheckInflightSearch()
        if IncludeExplicitKeyboard()
            CheckExplicitKeyboard()
            if IncludeTechnicalDialogBinding() then CheckSearchDialogProviderBinding()
            if IncludeDirectSearchContract() then CheckDirectSearchPresentation()
        end if
        return
    end if
    PrepareSearch()
    m.searchQuery = "Owned query" : m.lastSearch = m.searchQuery
    m.searchAlternateQuery = "owned query"
    task = m.searchTask
    SetSection(1)
    m.searchAlternateQuery = invalid
    check_value("Leaving search retires active page owner", true,task.control = "STOP" and task.detached = 2)
    legacyRows=ParseJson(m.searchSnapshot.rowsJson)
    legacyRows.Push({contentId:"bad-scalar",_searchResultKind:"resourceList",restricted:"unknown"})
    legacyRows.Push({contentId:"bad-lock",_searchResultKind:"seriesList",isLock:"false"})
    m.searchSnapshot.rowsJson=FormatJson(legacyRows)
    m.navCursor = 0
    EnterContent()
    check_value("Returning restores query without opening a new keyboard", true,m.navIdx = 0 and m.searchQuery = "Owned query" and m.searchAlternateQuery = "owned query" and m.keyboards = 0)
    check_value("Returning restores admitted rows and exact result kind", true,m.items.Count() = 3 and m.gridIdx = 2 and m.items[m.gridIdx]._searchResultKind = "seriesList")
    check_value("Cancelled later page remains an explicit retry", true,m.searchPage = 2 and m.searchPageFailed = true and m.searchTask = invalid)
    check_value("Restoration does not issue provider requests", 0,m.requests.Count())
    if m.navIdx = 0 then RequestMoreSearchResults()
    check_value("Only explicit retry requests the cancelled page", true,m.requests.Count() = 1 and m.requests[0].op = "search" and m.requests[0].args.page = 3 and m.requests[0].args.value = "owned query")
    PrepareSearch()
    SetSection(1)
    m.scope = "v1:bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb"
    m.navCursor = 0
    EnterContent()
    check_value("Changed technical namespace does not restore prior query/results", true,m.navIdx = 0 and m.keyboards = 1)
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
    PrepareSearch()
    m.rawItems[2].playUrl = "https://private.invalid/video?token=secret"
    m.rawItems[2].licenseKey = "private-license"
    m.rawItems[2].title = "Series visible"
    SetSection(1)
    cachedRows = ParseJson(m.searchSnapshot.rowsJson)
    check_value("Retained search keeps authorized identity and kind without routes", true,cachedRows[2].contentId = "same" and cachedRows[2]._searchResultKind = "seriesList" and cachedRows[2].title = "Series visible" and cachedRows[2].playUrl = invalid and cachedRows[2].licenseKey = invalid)
    m.searchSnapshot.at = CreateObject("roDateTime").AsSeconds() - 120
    m.navCursor = 0
    EnterContent()
    check_value("Expired search results keep query but require explicit refresh", true,m.navIdx = 0 and m.searchQuery = "owned query" and m.items.Count() = 0 and m.searchPage = 0 and m.gridState = "error" and m.searchExhausted <> true and m.requests.Count() = 0)
    PrepareSearch()
    SetSection(1)
    firstAt = CreateObject("roDateTime").AsSeconds() - 60
    m.searchSnapshot.at = firstAt
    m.navCursor = 0
    EnterContent()
    SetSection(1)
    check_value("Repeated restoration cannot extend the retained snapshot age", firstAt,m.searchSnapshot.at)
    m.searchSnapshot.at = CreateObject("roDateTime").AsSeconds() + 5
    m.navCursor = 0
    EnterContent()
    check_value("Clock reversal never makes a retained search fresh", true,m.items.Count() = 0 and m.searchPage = 0 and m.searchQuery = "owned query")
    RunSearch(m.searchQuery,true)
    check_value("Explicit refresh of stale results restarts at first page", true,m.searchSnapshot = invalid and m.requests.Count() = 1 and m.requests[0].args.value = "owned query" and m.requests[0].args.page = 1)
    CheckSearchTypeNavigation()
    if IncludeDirectSearchReturn() then CheckDirectSearchReturn()
    if IncludeProviderContext() then CheckSearchProviderContext()

end sub

sub CheckDirectSearchReturn()
    PrepareSearch()
    m.scope=invalid : m.searchViewScope=invalid
    SetSection(1)
    check_value("Direct search does not retain an unscoped snapshot",true,m.searchSnapshot=invalid)
    m.navCursor=0
    EnterContent()
    check_value("Direct search returns to a fresh visible entry without login",true,m.navIdx=0 and m.items.Count()=0 and m.region="search_entry" and m.searchQuery="" and m.keyboards=1)
    PrepareSearch()
    m.scope=invalid : m.searchViewScope=invalid
    SetSection(1)
    m.catalogVersion="config-other"
    m.navCursor=0
    EnterContent()
    check_value("Changed direct provider rejects retained results",true,m.items.Count()=0 and m.searchQuery="" and m.region="search_entry")
    PrepareSearch()
    m.scope=invalid : m.searchViewScope=invalid
    SetSection(1)
    m.scope="v1:"+String(64,"b")
    m.navCursor=0
    EnterContent()
    check_value("Verified scope cannot adopt a previous direct search",true,m.items.Count()=0 and m.searchQuery="" and m.region="search_entry")
end sub

sub Move(direction as String)
end sub
sub Select_()
end sub
function MoveBack() as Boolean
    return true
end function
sub CheckSearchTypeNavigation()
    PrepareSearch()
    m.gridIdx = 1 : m.rowOffset = 0
    HandleRemoteKey("up")
    check_value("Up from first result row enters search type controls", "search_filters", m.region)
    HandleRemoteKey("right")
    check_value("Moving filter focus alone does not change the result set", true, m.searchTypeFilter = "all" and m.items.Count() = 3)
    HandleRemoteKey("OK")
    check_value("Movies filter preserves exact focused movie and original order", true, m.searchTypeFilter = "movies" and m.items.Count() = 2 and m.gridIdx = 1 and m.items[1].contentId = "same")
    check_value("Type filtering leaves raw rows, pending page and query unchanged", true, m.rawItems.Count() = 3 and m.searchPendingPage = 3 and m.searchQuery = "owned query" and m.requests.Count() = 0)
    m.rowOffset = 0
    HandleRemoteKey("up")
    HandleRemoteKey("right")
    HandleRemoteKey("OK")
    check_value("Series filter never restores the same movie ID as a series", true, m.searchTypeFilter = "series" and m.items.Count() = 1 and m.gridIdx = 0 and m.items[0]._searchResultKind = "seriesList")
    SetSection(1)
    m.navCursor = 0
    EnterContent()
    check_value("Exact search restore retains selected type and original ordered raw rows", true, m.searchTypeFilter = "series" and m.items.Count() = 1 and m.rawItems.Count() = 3 and m.items[0]._searchResultKind = "seriesList" and m.gridIdx = 0)
    PrepareSearch()
    m.rawItems = [{contentId:"movie",_searchResultKind:"resourceList"}]
    m.items = m.rawItems : m.gridIdx = 0 : m.rowOffset = 0
    m.searchTask = invalid : m.searchPendingPage = invalid
    HandleRemoteKey("up")
    HandleRemoteKey("right")
    HandleRemoteKey("right")
    HandleRemoteKey("OK")
    check_value("No matching loaded type does not invent exhaustion", true, m.gridState = "empty" and m.rawItems.Count() = 1 and m.searchExhausted = false and m.searchPage = 2)
    check_value("Filtered empty gives an explicit continuation affordance", true, Instr(1, SearchPageNotice(), "filtro") > 0 and Instr(1, SearchPageNotice(), "cargar más") > 0)
    check_value("Explicit page demand still uses original query and next page", true, RequestMoreSearchResults() and m.requests.Count() = 1 and m.requests[0].args.value = "owned query" and m.requests[0].args.page = 3)
    PrepareSearch()
    m.gridIdx = 0 : m.rowOffset = 0
    HandleRemoteKey("up")
    m.scope = "v1:bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb"
    HandleRemoteKey("right")
    check_value("Scope change clears filter and results before another action", true, m.searchTypeFilter = "all" and m.items.Count() = 0 and m.searchQuery = "" and m.region = "search_entry" and m.requests.Count() = 0)
    PrepareSearch()
    m.searchTypeFilter = "series"
    RunSearch(m.searchQuery, true)
    check_value("Retry of the same owned query preserves the selected type", true, m.searchTypeFilter = "series" and m.searchTypeCursor = 2 and m.requests.Count() = 1)
    RunSearch("new query")
    check_value("A new query does not inherit a stale type filter", true, m.searchTypeFilter = "all" and m.searchTypeCursor = 0 and m.searchQuery = "new query")
    CheckSearchTypeTabProjection()
end sub

function NewSearchNode(kind as String) as Object
    node = {kind:kind,children:[],CreateChild:NewSearchNode}
    m.children.Push(node)
    return node
end function
function THEME_ACCENT() as String
    return "selected"
end function
function THEME_SURFACE() as String
    return "surface"
end function
function THEME_TEXT() as String
    return "text"
end function
function THEME_MUTED() as String
    return "muted"
end function
function ThemeFont(size as Integer, bold as Boolean) as String
    return ""
end function
function FixtureSearchPresentation(name as String, model as Object) as Dynamic
    m.model = model
    return invalid
end function
sub CheckSearchTypeTabProjection()
    m.searchScreen = {CallFunc:FixtureSearchPresentation}
    m.region = "search_filters" : m.searchTypeFilter = "movies" : m.searchTypeCursor = 2
    RenderSearchTypeTabs()
    model = m.searchScreen.model
    check_value("Actual search view receives visibility and control state", true, model.hasQuery=true and model.region="search_filters" and model.cursor=2)
    check_value("Selected movie and focused series remain distinct", true,model.selected=1 and model.cursor=2)
end sub

function ObserveInflightTask(field as String,callback as String) as Boolean
    return true
end function
function MakeInflightKeyboard() as Object
    m.keyboards++
    return {key:"keyboard-" + m.keyboards.ToStr(),text:"",IsSameNode:SameTask,ObserveField:ObserveInflightTask,UnobserveField:Unobserve,detached:0}
end function
function InflightScene() as Object
    return m.scene
end function
sub InflightFocus(value as Boolean)
    m.focused = value
end sub
sub ShowUiNotice(message as String)
    m.searchNotice=message
end sub
function HasRetainedLiveCategoryStatus() as Boolean
    return false
end function
function Api_LicenseGone(value as Dynamic) as Boolean
    m.licenseChecks++
    return false
end function
sub SubmitInflightKeyboard(term as String)
    dialog = m.searchDlg
    dialog.text = term
    OnSearchButton({node:dialog,GetRoSGNode:EventNode,GetData:InflightButton})
    OnSearchClosed({node:dialog,GetRoSGNode:EventNode,GetField:SuggestionField,field:"wasClosed",GetData:KeyboardClosedValue,closed:true})
end sub
function InflightButton() as Integer
    return 0
end function
sub CheckInflightSearch()
    PrepareSearch()
    RetireSearchTask()
    m.allocateSearchTasks = true
    m.requests = [] : m.keyboards = 0 : m.lastSearch = invalid
    m.region = "nav" : m.navCursor = 0
    m.scene = {}
    m.top = {visible:true,scene:m.scene,GetScene:InflightScene,SetFocus:InflightFocus}
    HandleRemoteKey("OK")
    SubmitInflightKeyboard("synthetic query")
    first = m.searchTask
    check_value("Real keyboard submission starts one first-page search Task", true, first <> invalid and m.requests.Count() = 1 and m.requests[0].args.page = 1 and m.gridState = "loading")
    HandleRemoteKey("up")
    HandleRemoteKey("right")
    HandleRemoteKey("right")
    HandleRemoteKey("OK")
    HandleRemoteKey("back")
    HandleRemoteKey("OK")
    check_value("Back and reentry reopen keyboard with the pending exact query", true, m.searchDlg <> invalid and m.searchDlg.text = "synthetic query" and m.keyboards = 2)
    SubmitInflightKeyboard("synthetic query")
    check_value("Identical pending query retains the first Task without STOP or new request", true, m.searchTask.IsSameNode(first) and first.control = "RUN" and first.detached = 0 and m.requests.Count() = 1)
    check_value("Repeated query reenters grid retaining selected type and loading owner", true, m.region = "grid" and m.searchTypeFilter = "series" and m.searchTypeCursor = 2 and m.gridState = "loading" and m.searchPendingPage = 1)
    m.response = {resourceResult:{resourceList:[{contentId:"movie",title:"Movie"}]},seriesResult:{seriesList:[{contentId:"series",title:"Series"}]}}
    OnSearchResp({node:first,GetRoSGNode:EventNode,GetData:EventData})
    check_value("Original retained Task publishes once with selected result type", true, m.parses = 1 and m.searchTask = invalid and m.searchPage = 1 and m.rawItems.Count() = 2 and m.items.Count() = 1 and m.items[0].contentId = "series")
    OnSearchResp({node:first,GetRoSGNode:EventNode,GetData:EventData})
    check_value("Duplicate terminal callback cannot republish or parse", 1, m.parses)
    RequestMoreSearchResults()
    later = m.searchTask
    count = m.requests.Count()
    HandleRemoteKey("back")
    HandleRemoteKey("OK")
    SubmitInflightKeyboard("synthetic query")
    nextTask = m.searchTask
    check_value("Same term resubmission while page two is pending starts a new first page", true, not nextTask.IsSameNode(later) and later.control = "STOP" and m.requests.Count() = count + 1 and m.requests.Peek().args.page = 1)
    HandleRemoteKey("back")
    HandleRemoteKey("OK")
    SubmitInflightKeyboard("Synthetic query")
    changed = m.searchTask
    check_value("Case-distinct query is not mistaken for an identical pending request", true, not changed.IsSameNode(nextTask) and nextTask.control = "STOP" and m.searchQuery = "Synthetic query")
    beforeParses = m.parses
    OnSearchResp({node:nextTask,GetRoSGNode:EventNode,GetData:EventData})
    check_value("A replaced term cannot consume the current query or parse late data", true, m.searchTask.IsSameNode(changed) and m.parses = beforeParses)
    count = m.requests.Count()
    RunSearch(m.searchQuery,true)
    explicit = m.searchTask
    check_value("Explicit retry flag bypasses dedup even with an identical pending page", true, not explicit.IsSameNode(changed) and changed.control = "STOP" and m.requests.Count() = count + 1)
    OnSearchErr({node:explicit,GetRoSGNode:EventNode,GetData:EventData})
    count = m.requests.Count()
    HandleRemoteKey("OK")
    recovered = m.searchTask
    check_value("Actual OK after terminal error requests a fresh Task", true, recovered <> invalid and not recovered.IsSameNode(explicit) and m.requests.Count() = count + 1 and m.gridState = "loading")
    m.scope = "v1:bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb"
    count = m.requests.Count()
    RunSearch(m.searchQuery)
    newScope = m.searchTask
    check_value("Changed verified context must replace even an identical pending query", true, not newScope.IsSameNode(recovered) and recovered.control = "STOP" and m.searchViewScope = m.scope and m.requests.Count() = count + 1)
    m.response = {resourceResult:"malformed",seriesResult:{seriesList:[{contentId:"retained",title:"Retained series"}]}}
    OnSearchResp({node:newScope,GetRoSGNode:EventNode,GetData:EventData})
    check_value("A partial first-page response retains the valid group and explicit retry", true, m.searchPartialPageAdvanced = true and m.searchPage = 0 and m.searchPageFailed = true and m.items.Count() = 1)
    RequestMoreSearchResults()
    partial = m.searchTask
    count = m.requests.Count()
    HandleRemoteKey("back")
    HandleRemoteKey("OK")
    SubmitInflightKeyboard(m.searchQuery)
    check_value("Same pending partial-page retry retains valid rows instead of discarding them", true, m.searchTask.IsSameNode(partial) and m.requests.Count() = count and m.rawItems.Count() = 1 and m.items[0].contentId = "retained" and m.searchPartialPageAdvanced = true and m.searchPendingPage = 1)
    m.scope = invalid
    count = m.requests.Count()
    RunSearch(m.searchQuery)
    unknownScope = m.searchTask
    check_value("An unverified context never reuses another scope's request", true, not unknownScope.IsSameNode(partial) and partial.control = "STOP" and m.requests.Count() = count + 1)
    count = m.requests.Count()
    RunSearch(m.searchQuery)
    if DirectSearchOwnershipEnabled()
        check_value("Same direct technical context retains its own identical request",true,m.requests.Count()=count and unknownScope.control="RUN" and m.searchTask.IsSameNode(unknownScope))
    else
        check_value("No verified context never claims an identical pending owner", true, m.requests.Count() = count + 1 and unknownScope.control = "STOP")
    end if
    CheckHistorySearchSuggestions()
end sub

function HistoryItems() as Object
    if m.suggestionHistory = invalid then return []
    return m.suggestionHistory
end function
sub CheckHistorySearchSuggestions()
    PrepareSearch()
    RetireSearchTask()
    m.allocateSearchTasks = true
    m.scene = {}
    m.top = {visible:true,scene:m.scene,GetScene:InflightScene,SetFocus:InflightFocus}
    m.region = "nav" : m.navCursor = 0
    m.suggestionHistory = [{_historyScope:m.scope,_historyKind:"vod",contentId:"m1",name:"A real film"}]
    HandleRemoteKey("OK")
    check_value("Eligible scoped VOD history exposes an explicit search suggestion action", true,m.searchDlg.buttons.Count() = 3 and m.searchDlg.buttons[2] = "Desde tu historial")
    m.suggestionHistory.Push({_historyScope:m.scope,_historyKind:"vod",contentId:"duplicate",name:"a real film"})
    m.suggestionHistory.Push({_historyScope:m.scope,_historyKind:"vod",contentId:"locked",name:"Hidden",restricted:true})
    m.suggestionHistory.Push({_historyScope:"v1:bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb",_historyKind:"vod",contentId:"foreign",name:"Foreign"})
    m.suggestionHistory.Push({_historyScope:m.scope,_historyKind:"live",channelCode:"c1",name:"Live"})
    m.suggestionHistory.Push({_historyScope:m.scope,_historyKind:"vod",contentId:"url",name:"https://private.invalid/"})
    m.suggestionHistory.Push({_historyScope:m.scope,_historyKind:"vod",contentId:"episode",name:"Series_1_2",_historySeriesMode:true})
    m.suggestionHistory.Push({_historyScope:m.scope,_historyKind:"vod",contentId:"m2",title:"Another real title"})
    m.searchQuery = "A real film" : m.searchPage = 2 : m.searchTypeFilter = "movies"
    OpenFixtureHistorySuggestions()
    owner = m.historySearchDialog
    labels = owner.dialog.buttons
    check_value("Suggestion dialog shows only distinct authorized local titles", true,labels.Count() = 3 and labels[0] = "A real film" and labels[1] = "Another real title" and labels[2] = "Cancelar")
    check_value("Opening suggestions does not search, autoplay or reset results", true,m.requests.Count() = 0 and m.searchTypeFilter = "movies" and m.items.Count() = 3)
    OnHistorySearchSuggestionEvent({node:owner.dialog,GetRoSGNode:EventNode,GetData:SuggestionButton,button:0,GetField:SuggestionField,field:"buttonSelected"})
    check_value("Explicit title choice submits only search page one and retains same-query filter", true,m.requests.Count() = 1 and m.requests[0].op = "search" and m.requests[0].args.value = "A real film" and m.requests[0].args.page = 1 and m.searchTypeFilter = "movies" and m.historySearchDialog = invalid)
    check_value("Chosen dialog detaches observers and restores Home focus", true,owner.dialog.detached = 2 and owner.dialog.close and m.top.focused)
    m.region = "nav"
    HandleRemoteKey("OK")
    OpenFixtureHistorySuggestions()
    owner = m.historySearchDialog
    m.suggestionHistory = []
    OnHistorySearchSuggestionEvent({node:owner.dialog,GetRoSGNode:EventNode,GetData:SuggestionButton,button:0,GetField:SuggestionField,field:"buttonSelected"})
    check_value("A deleted history title cannot trigger a stale suggestion search", true,m.requests.Count() = 1 and m.historySearchDialog = invalid)
    m.region = "nav"
    HandleRemoteKey("OK")
    check_value("Empty history offers keyboard only", 2,m.searchDlg.buttons.Count())
    keyboard = m.searchDlg
    if IncludeWriteOnlyKeyboard()
        keyboard.buttons = invalid
        OnSearchButton({node:keyboard,GetRoSGNode:EventNode,GetData:SuggestionButton,button:2})
        check_value("Unadvertised history action cannot close the keyboard",true,keyboard.close<>true and m.searchDecision="")
    end if

    OnSearchButton({node:keyboard,GetRoSGNode:EventNode,GetData:SuggestionButton,button:1})
    OnSearchClosed({node:keyboard,GetRoSGNode:EventNode,GetField:SuggestionField,field:"wasClosed",GetData:KeyboardClosedValue,closed:true})
    oldScope = m.scope
    m.suggestionHistory = [{_historyScope:oldScope,_historyKind:"vod",contentId:"m3",name:"Old scope title"}]
    m.region = "nav"
    HandleRemoteKey("OK")
    OpenFixtureHistorySuggestions()
    owner = m.historySearchDialog
    m.scope = "v1:bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb"
    OnHistorySearchSuggestionEvent({node:owner.dialog,GetRoSGNode:EventNode,GetData:SuggestionButton,button:0,GetField:SuggestionField,field:"buttonSelected"})
    check_value("Changed scope rejects old suggestion callback before search", true,m.requests.Count() = 1 and m.historySearchDialog = invalid)
    check_value("Old scope titles are absent under the replacement context", 0,HistorySearchSuggestions().Count())
end sub
sub OpenFixtureHistorySuggestions()
    dialog = m.searchDlg
    ' KeyboardDialog.buttons es WRITE_ONLY en Roku: el doble no lo expone.
    if IncludeWriteOnlyKeyboard() then dialog.buttons = invalid
    OnSearchButton({node:dialog,GetRoSGNode:EventNode,GetData:SuggestionButton,button:2})
    OnSearchClosed({node:dialog,GetRoSGNode:EventNode,GetField:SuggestionField,field:"wasClosed",GetData:KeyboardClosedValue,closed:true})
end sub
function SuggestionButton() as Integer
    return m.button
end function
function SuggestionField() as String
    return m.field
end function

function KeyboardClosedValue() as Boolean
    return m.closed
end function

sub CheckExplicitKeyboard()
    PrepareSearch()
    m.allocateSearchTasks = true
    m.scene = {}
    m.top = {visible:true,scene:m.scene,GetScene:InflightScene,SetFocus:InflightFocus}
    m.region = "nav" : m.navCursor = 0
    previous = m.searchTask
    oldQuery = m.searchQuery
    HandleRemoteKey("OK")
    dialog = m.searchDlg
    dialog.text = "not submitted"
    OnSearchClosed({node:dialog,GetRoSGNode:EventNode,GetField:SuggestionField,field:"wasClosed",GetData:KeyboardClosedValue,closed:true})
    check_value("Keyboard Back alone cancels without creating a new search",true,m.searchTask.IsSameNode(previous) and previous.control = "RUN" and m.requests.Count() = 0 and m.searchQuery = oldQuery and m.gridIdx = 2)
    m.region = "nav"
    HandleRemoteKey("OK")
    dialog = m.searchDlg
    dialog.text = "typing"
    m.top.focused = false
    OnSearchClosed({node:dialog,GetRoSGNode:EventNode,GetField:SuggestionField,field:"text",GetData:KeyboardClosedValue,closed:true})
    check_value("Foreign field notification preserves keyboard and observers",true,m.searchDlg <> invalid and dialog.detached = 0 and not m.top.focused)
    if m.searchDlg = invalid
        m.region = "nav"
        HandleRemoteKey("OK")
        dialog = m.searchDlg
    end if
    dialog.text = "confirmed but replaced"
    OnSearchButton({node:dialog,GetRoSGNode:EventNode,GetData:InflightButton})
    replacement = MakeInflightKeyboard()
    m.top.scene.dialog = replacement
    m.top.focused = false
    before = m.requests.Count()
    OnSearchClosed({node:dialog,GetRoSGNode:EventNode,GetField:SuggestionField,field:"wasClosed",GetData:KeyboardClosedValue,closed:true})
    check_value("Another dialog owns scene so stale confirmation cannot submit or steal focus",true,m.searchDlg = invalid and m.requests.Count() = before and not m.top.focused and m.top.scene.dialog.IsSameNode(replacement))
    m.top.scene.dialog = invalid
    m.region = "nav"
    HandleRemoteKey("OK")
    dialog = m.searchDlg
    dialog.text = "explicit selection"
    if IncludeWriteOnlyKeyboard() then dialog.buttons = invalid
    OnSearchButton({node:dialog,GetRoSGNode:EventNode,GetData:InflightButton})
    before = m.requests.Count()
    OnSearchClosed({node:dialog,GetRoSGNode:EventNode,GetField:SuggestionField,field:"wasClosed",GetData:KeyboardClosedValue,closed:true})
    check_value("Explicit Search commits current term exactly once",true,m.requests.Count() = before+1 and m.requests.Peek().args.value = "explicit selection" and m.searchDlg = invalid and m.top.focused)
    OnSearchClosed({node:dialog,GetRoSGNode:EventNode,GetField:SuggestionField,field:"wasClosed",GetData:KeyboardClosedValue,closed:true})
    check_value("Repeated close cannot create a second request",before+1,m.requests.Count())
end sub

sub CheckSearchProviderContext()
    PrepareSearch()
    m.allocateSearchTasks=true
    RunSearch("same term")
    old=m.searchTask
    m.catalogVersion="config-b"
    m.response={resourceResult:{resourceList:[{contentId:"foreign"}]}}
    OnSearchResp({node:old,GetRoSGNode:EventNode,GetData:EventData})
    check_value("Provider context change rejects owned stale result before parsing",true,m.parses=0 and m.searchTask=invalid and old.detached=2 and m.items.Count()=0)
    PrepareSearch()
    m.allocateSearchTasks=true
    RunSearch("same term")
    old=m.searchTask
    m.catalogVersion="config-b"
    OnSearchErr({node:old,GetRoSGNode:EventNode,GetData:EventData})
    check_value("Provider context change rejects stale error before license handling",true,m.licenseChecks=0 and m.searchTask=invalid and old.detached=2 and m.items.Count()=0)
    PrepareSearch()
    SetSection(1)
    m.catalogVersion="config-b"
    m.navCursor=0
    EnterContent()
    check_value("Same local watch scope cannot restore another technical snapshot",true,m.navIdx=0 and m.keyboards=1 and m.searchSnapshot=invalid)
    PrepareSearch()
    m.searchTask=invalid
    m.searchPendingPage=invalid
    m.searchPageFailed=true
    m.catalogVersion="config-b"
    requested=RequestMoreSearchResults()
    check_value("Retired context cannot retry old query or page",true,not requested and m.requests.Count()=0 and m.items.Count()=0 and m.searchQuery="")
    PrepareSearch()
    m.allocateSearchTasks=true
    RunSearch("same term")
    old=m.searchTask
    m.catalogVersion="config-b"
    RunSearch("same term")
    check_value("Identical query after technical change starts a distinct owner",true,m.searchTask<>invalid and not m.searchTask.IsSameNode(old) and old.control="STOP" and m.requests.Count()=2)
    active=m.searchTask
    OnSearchResp({node:old,GetRoSGNode:EventNode,GetData:EventData})
    check_value("Stale predecessor cannot consume new owner",true,m.searchTask<>invalid and m.searchTask.IsSameNode(active) and m.parses=0)
    m.response={resourceResult:{resourceList:[{contentId:"valid"}]}}
    OnSearchResp({node:active,GetRoSGNode:EventNode,GetData:EventData})
    check_value("Same technical context publishes valid result",true,m.parses=1 and m.items.Count()=1 and m.items[0].contentId="valid")
    PrepareSearch()
    m.scope=invalid
    m.allocateSearchTasks=true
    RunSearch("direct")
    old=m.searchTask
    m.catalogVersion="config-b"
    m.response={resourceResult:{resourceList:[{contentId:"foreign"}]}}
    OnSearchResp({node:old,GetRoSGNode:EventNode,GetData:EventData})
    check_value("Direct access without watch scope also rejects stale technical owner",true,m.parses=0 and m.searchTask=invalid and m.items.Count()=0)
    PrepareSearch()
    m.scope=invalid
    m.allocateSearchTasks=true
    RunSearch("direct")
    m.response={resourceResult:{resourceList:[{contentId:"available"}]}}
    OnSearchResp({node:m.searchTask,GetRoSGNode:EventNode,GetData:EventData})
    check_value("Direct search admits same technical owner without account or watch scope",true,m.parses=1 and m.items.Count()=1 and m.items[0].contentId="available")
    PrepareSearch()
    m.catalogVersion=""
    m.allocateSearchTasks=true
    RunSearch("unknown config")
    check_value("Unavailable provider context cannot allocate a search owner",true,m.searchTask=invalid and m.requests.Count()=0 and m.gridState="error")
end sub

sub CheckSearchDialogProviderBinding()
    PrepareSearch()
    m.allocateSearchTasks=true
    m.scope=invalid
    m.searchViewScope=invalid
    m.searchViewCatalogContext=CurrentPortalCatalogContext()
    m.scene={} : m.top={visible:true,scene:m.scene,GetScene:InflightScene,SetFocus:InflightFocus}
    m.searchDlg=invalid
    ShowSearchDialog()
    old=m.searchDlg
    old.text="private direct title"
    OnSearchButton({node:old,GetRoSGNode:EventNode,GetData:InflightButton})
    m.catalogVersion="replacement"
    before=m.requests.Count() : m.top.focused=false
    OnSearchClosed({node:old,GetRoSGNode:EventNode,GetField:SuggestionField,field:"wasClosed",GetData:KeyboardClosedValue,closed:true})
    check_value("Technical provider change with no watch scope retires keyboard without submitting",true,m.requests.Count()=before and m.searchDlg=invalid and m.top.focused and m.searchNotice="La conexión cambió. Vuelve a buscar.")

    PrepareSearch()
    m.allocateSearchTasks=true
    m.scene={} : m.top={visible:true,scene:m.scene,GetScene:InflightScene,SetFocus:InflightFocus}
    m.historySearchDialog=invalid
    m.suggestionHistory=[{_historyScope:m.scope,_historyKind:"vod",contentId:"m4",name:"Local title"}]
    ShowHistorySearchSuggestions(invalid)
    owner=m.historySearchDialog
    m.catalogVersion="replacement"
    before=m.requests.Count() : m.top.focused=false
    OnHistorySearchSuggestionEvent({node:owner.dialog,GetRoSGNode:EventNode,GetData:SuggestionButton,button:0,GetField:SuggestionField,field:"buttonSelected"})
    check_value("Technical provider change cannot send a local history title to successor",true,m.requests.Count()=before and m.historySearchDialog=invalid and m.top.focused and m.searchNotice="La conexión cambió. Vuelve a buscar.")
end sub

sub CheckDirectSearchPresentation()
    PrepareSearch()
    m.scope=invalid
    m.searchViewScope=invalid
    m.searchViewCatalogContext=CurrentPortalCatalogContext()
    m.searchViewScopeBound=true
    m.region="grid" : m.gridIdx=0 : m.rowOffset=0
    m.searchTypeFilter="all" : m.searchTypeCursor=0
    handled=HandleSearchTypeKey("up")
    check_value("Direct search with technical provider can enter type filter without watch scope",true,handled and m.region="search_filters")
    m.allocateSearchTasks=true
    m.searchQuery="same pending"
    m.searchPage=0 : m.searchPendingPage=1
    previous=m.searchTask
    before=m.requests.Count()
    RunSearch("same pending")
    check_value("Direct search with identical pending query retains one request",true,m.searchTask.IsSameNode(previous) and previous.control="RUN" and m.requests.Count()=before)
    RememberSearchNavigation()
    check_value("Direct search does not broaden retained snapshot authority",invalid,m.searchSnapshot)
    m.catalogVersion="replacement"
    RunSearch("same pending")
    check_value("Changed technical provider cannot reuse direct pending request",true,m.searchTask<>invalid and not m.searchTask.IsSameNode(previous) and previous.control="STOP" and m.requests.Count()=before+1)
    nextOwner=m.searchTask
    m.catalogVersion="third"
    m.region="grid" : m.gridIdx=0 : m.rowOffset=0
    handled=HandleSearchTypeKey("up")
    check_value("Direct filter rejects stale provider before opening controls",true,handled and m.searchTask=invalid and nextOwner.control="STOP" and m.items.Count()=0 and m.region="search_entry")
    m.catalogVersion=""
    m.searchViewCatalogContext=invalid : m.searchViewScope=invalid : m.searchViewScopeBound=true
    check_value("Unavailable technical context cannot authorize direct filter",false,HandleSearchTypeKey("up"))
    before=m.requests.Count()
    RunSearch("no provider")
    check_value("Unavailable technical context cannot dispatch direct search",true,m.searchTask=invalid and m.requests.Count()=before and m.gridState="error")
end sub
