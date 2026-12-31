function IsSameTask(other as Object) as Boolean
    return m.fixtureId = other.fixtureId
end function
function FixtureNode() as Object
    return m.sender
end function
function FixtureData() as String
    return "fixture"
end function
function Api_ParseOp(payload as String, status as Object) as Dynamic
    m.parsed = m.parsed + 1
    if m.response <> invalid then return m.response
    return {childColumnList:[{id:1}]}
end function
function Api_LicenseGone(payload as Dynamic) as Boolean
    m.licenseChecks = m.licenseChecks + 1
    return false
end function
sub SetGridError(op as String, payload as Dynamic)
    m.gridState = "error"
end sub
function InjectFavCategory(cats as Object) as Object
    return cats
end function
function Tern(test as Boolean, yes as Dynamic, no as Dynamic) as Dynamic
    if test then return yes
    return no
end function
function IsFavCat(cat as Object) as Boolean
    return false
end function
sub RefreshFavCategoryLabel()
end sub
sub RenderHeader()
end sub
sub RenderCategories()
end sub
sub BeginLiveStartup()
end sub
sub LoadItemsForCurrentCategory()
    if m.itemReloads <> invalid then m.itemReloads += 1
    m.gridState = "ready"
end sub
sub Main()
    m.failures = 0
    if IncludeColumnObserverCase()
        CheckColumnObserverRejection()
        print "FAILURES=";m.failures
        return
    end if
    if IncludeColumnCacheCase()
        CheckColumnsCacheRevisit()
        print "FAILURES=";m.failures
        return
    end if
    m.parsed = 0
    m.licenseChecks = 0
    m.navIdx = 0
    m.NAV = [{id:"vivo"}]
    m.catCache = {}
    m.savedLiveCatIdx = 0
    m.startupActive = false
    m.favList = []
    task = {fixtureId:1, IsSameNode:IsSameTask, UnobserveField:UnobserveColumn, detached:[]}
    current = {sender:task, GetRoSGNode:FixtureNode, GetData:FixtureData}
    m.catTask = task
    m.activeColumnCatalogContext = CurrentPortalCatalogContext()
    OnCategoriesResp(current)
    check_value("Current category success renders and retires", true, m.gridState = "ready" and m.catTask = invalid)
    OnCategoriesError(current)
    check_value("Queued error cannot replace already available categories", "ready", m.gridState)
    OnCategoriesResp(current)
    check_value("Duplicate success cannot parse again", 1, m.parsed)
    m.catTask = task
    m.activeColumnCatalogContext = CurrentPortalCatalogContext()
    m.licenseChecks = 0
    OnCategoriesError(current)
    OnCategoriesError(current)
    check_value("Current failure reports once and retires", true, m.licenseChecks = 1 and m.catTask = invalid)
    CheckColumnFailureAndRetry()
    if IncludePendingColumnsCase() then CheckPendingColumnsKeepRail()
    print "FAILURES=";m.failures
end sub

function SafeStr(value as Dynamic) as String
    if value = invalid then return ""
    return value
end function
function IsVodSection(section as String) as Boolean
    return section = "vod"
end function
function IsLiveSection(section as String) as Boolean
    return section = "vivo"
end function
sub RenderGrid()
end sub
sub RenderRail()
end sub
sub LoadCategoriesForSection(retrying = false as Boolean)
    m.categoryReloads += 1
    m.gridState = "loading"
end sub
sub OpenItem(index as Integer)
end sub
sub EnterContent()
    m.railActivations += 1
end sub
sub CheckColumnFailureAndRetry()
    m.gridIdx = 0
    m.region = "grid"
    m.navCursor = 0
    m.categoryReloads = 0
    m.railActivations = 0
    m.itemReloads = 0
    old = [{id:7}]
    m.catCache = {vivo:old}
    m.categories = old
    m.response = {}
    currentTask = {fixtureId:2, IsSameNode:IsSameTask, UnobserveField:UnobserveColumn, detached:[]}
    current = {sender:currentTask,GetRoSGNode:FixtureNode,GetData:FixtureData}
    m.catTask = currentTask
    m.activeColumnCatalogContext = CurrentPortalCatalogContext()
    OnCategoriesResp(current)
    check_value("Missing category lists are not a successful empty catalogue", "error", m.gridState)
    check_value("Invalid envelope keeps last valid categories and cache", true, m.categories.Count() = 1 and m.categories[0].id = 7 and m.catCache.vivo.Count() = 1)
    check_value("Category callback releases its completed task", true, m.catTask = invalid)

    m.catTask = currentTask
    m.activeColumnCatalogContext = CurrentPortalCatalogContext()
    itemReloadsBeforeRetry = m.itemReloads
    OnCategoriesError(current)
    Select_()
    Select_()
    check_value("OK restarts columns once and never loads unrelated items", true, m.categoryReloads = 1 and m.itemReloads = itemReloadsBeforeRetry and m.gridState = "loading")

    m.region = "nav"
    m.navCursor = 1
    m.catTask = currentTask
    m.activeColumnCatalogContext = CurrentPortalCatalogContext()
    OnCategoriesError(current)
    Select_()
    check_value("An inactive rail item is not intercepted by category retry", 1, m.railActivations)

    m.catTask = currentTask
    m.activeColumnCatalogContext = CurrentPortalCatalogContext()
    m.response = {childColumnList:[], list:[]}
    OnCategoriesResp(current)
    check_value("Explicit empty category list is still accepted", true, m.categories.Count() = 0 and m.catCache.vivo.Count() = 0 and m.gridState = "ready")

    m.region = "grid"
    previousReloads = m.itemReloads
    SetGridError("channelList", "timeout_20s")
    Select_()
    check_value("A channel-list error still retries items", previousReloads + 1, m.itemReloads)
end sub

sub CheckPendingColumnsKeepRail()
    m.navCursor = m.navIdx
    m.region = "nav"
    m.gridState = "loading"
    m.categories = [{id:700}]
    m.response = {childColumnList:[{id:800}]}
    task = {fixtureId:8, IsSameNode:IsSameTask, UnobserveField:UnobserveColumn, detached:[]}
    m.catTask = task
    m.activeColumnCatalogContext = CurrentPortalCatalogContext()
    Select_()
    check_value("OK cannot enter foreign categories while Live columns are pending", true, m.region = "nav" and m.catTask.IsSameNode(task))
    m.region = "nav"
    OnCategoriesResp({sender:task,GetRoSGNode:FixtureNode,GetData:FixtureData})
    Select_()
    check_value("OK opens the categories after the current Live result publishes", true, m.region = "cats" and m.catTask = invalid and m.categories[m.liveCatCursor].id = 800)
end sub

sub RetireCatalogItemTask()
end sub
sub RetireSearchTask()
end sub
sub ClosePlayer()
end sub
function IsCatAdult(category as Object) as Boolean
    return false
end function
function GetCatId(category as Object) as Integer
    return category.id
end function
function ObserveColumn(field as String, callback as String) as Boolean
    return m.deniedField <> field
end function
sub UnobserveColumn(field as String)
    m.detached.Push(field)
end sub
function Api_OpTask(operation as String, args as Object) as Object
    m.columnRequests.Push(args.columnId)
    m.latestColumn = {fixtureId:m.columnRequests.Count(), IsSameNode:IsSameTask, ObserveField:ObserveColumn, UnobserveField:UnobserveColumn, deniedField:m.deniedField, detached:[]}
    return m.latestColumn
end function
sub CheckColumnsCacheRevisit()
    m.NAV = [{id:"vivo", rootCol:13}, {id:"vod"}]
    m.navIdx = 1
    m.categories = []
    m.VOD_GENRES = []
    m.player = {visible:false}
    m.liveSessionChannelId = ""
    m.startupActive = false
    m.savedLiveCatIdx = 0
    m.catCache = {}
    m.favList = []
    m.columnRequests = []
    m.parsed = 0
    SetSection(0)
    m.response = {childColumnList:[]}
    OnCategoriesResp({sender:m.catTask,GetRoSGNode:FixtureNode,GetData:FixtureData})
    check_value("Valid empty remote columns still show local Favorites", true, m.catCache.vivo.Count() = 1 and IsFavCat(m.catCache.vivo[0]))
    SetSection(1)
    SetSection(0)
    check_value("Reentering Live does not use Favorites as a complete columns cache", true, FormatJson(m.columnRequests) = "[13,13]" and m.catTask <> invalid and m.gridState = "loading")
    m.response = {childColumnList:[{id:25}]}
    if m.catTask <> invalid then OnCategoriesResp({sender:m.catTask,GetRoSGNode:FixtureNode,GetData:FixtureData})
    check_value("The refreshed route can reveal newly available Live categories", true, m.categories.Count() = 2 and m.categories[1].id = 25)
    SetSection(1)
    SetSection(0)
    check_value("A populated columns cache still avoids a redundant request", true, FormatJson(m.columnRequests) = "[13,13]" and m.catTask = invalid)
    m.liveCatalogCacheStamps = {"categories:vivo":{scope:"v1:"+String(64,"a"),catalogContext:CurrentPortalCatalogContext(),at:CreateObject("roDateTime").AsSeconds()-120}}
    SetSection(1)
    SetSection(0)
    check_value("Expired populated columns require the next request",true,FormatJson(m.columnRequests)="[13,13,13]" and m.catTask<>invalid)

end sub

sub CheckColumnObserverRejection()
    for each denied in ["rawResp", "error"]
        m.NAV = [{id:"vivo",rootCol:13}]
        m.navIdx = 0 : m.navCursor = 0 : m.region = "grid"
        m.catCache = {} : m.categories = [] : m.favList = [] : m.startupActive = false
        m.columnRequests = [] : m.deniedField = denied : m.parsed = 0 : m.savedLiveCatIdx = 0
        LoadCategoriesForSection()
        rejected = m.latestColumn
        check_value("Rejected observer releases the Live task and makes columns retryable: " + denied, true, m.catTask = invalid and m.gridState = "error" and m.gridErrorScope = "columns")
        check_value("Rejected registration removes both observers and stops instead of running: " + denied, true, rejected.control = "STOP" and rejected.detached.Count() = 2)
        m.deniedField = ""
        Select_()
        OnCategoriesResp({sender:rejected,GetRoSGNode:FixtureNode,GetData:FixtureData})
        check_value("OK retries only Live columns and the retired callback cannot publish: " + denied, true, FormatJson(m.columnRequests) = "[13,13]" and m.catTask <> invalid and m.catTask.IsSameNode(m.latestColumn) and m.latestColumn.control = "RUN" and m.parsed = 0)
    end for
    m.NAV = [{id:"legacy",rootCol:21}]
    m.catCache = {} : m.deniedField = "rawResp"
    LoadCategoriesForSection()
    check_value("The non-Live columns path keeps its existing lifecycle", true, m.catTask <> invalid and m.catTask.IsSameNode(m.latestColumn) and m.latestColumn.control = "RUN" and m.latestColumn.detached.Count() = 0)
end sub
