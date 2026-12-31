function Owner() as Object
    return m.task
end function
function Payload() as Dynamic
    return m.payload
end function
function SameTask(other as Object) as Boolean
    return m.identifier = other.identifier
end function
function Observe(field as String, callback as String) as Boolean
    return m.deniedField <> field
end function
sub Unobserve(field as String)
    m.detached.Push(field)
end sub
function Api_OpTask(operation as String, args as Object) as Object
    m.requests.Push(args.page)
    m.latestTask = {identifier:m.requests.Count(), deniedField:m.deniedField, control:"INIT", detached:[], IsSameNode:SameTask, ObserveField:Observe, UnobserveField:Unobserve}
    return m.latestTask
end function
function Api_ParseOp(data as Dynamic) as Dynamic
    return data
end function
function Api_LicenseGone(data as Dynamic) as Boolean
    return false
end function
function ItemCode(item as Object) as String
    return SafeStr(item.contentId)
end function
function SafeStr(value as Dynamic) as String
    if value = invalid then return ""
    return value
end function
function IsVodFilterContext() as Boolean
    return true
end function
function VodCodecForItem(item as Object) as String
    if item.fixtureCodec <> invalid then return item.fixtureCodec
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
    m.renderedPartialNotice = VodPartialPageNotice()
end sub
sub RenderGrid()
end sub
sub SetGridError(scope as String, detail as Dynamic)
    m.gridErrorScope=scope
    m.gridState = "error"
end sub
sub MaybeEnterPending()
end sub
function EventFor(task as Object, value as Dynamic) as Object
    return {task:task, payload:value, GetData:Payload, GetRoSGNode:Owner}
end function
sub PreparePage(page = 2 as Integer, section = "vod" as String)
    m.navIdx = 0
    m.catIdx = 0
    m.NAV = [{id:section, vodCol:1}]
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
    m.vodPageRequestOwner = invalid
    m.requests = []
    m.deniedField = ""
    LoadVodPage(page)
end sub
sub Main()
    m.failures = 0
    if m.identityRowsCase = true
        CheckNestedVodIdentities()
        print "FAILURES="; m.failures
        return
    end if
    PreparePage()
    retired = m.vodPageRequestOwner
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
    OnVodPageResp(EventFor(m.vodPageRequestOwner, {assetList:[{contentId:"C"}],totalSize:3}))
    check_value("Retry success appends once and preserves focused item", true, m.rawItems.Count() = 3 and m.rawItems[2].contentId = "C" and m.items[m.gridIdx].contentId = "B" and m.vodPage = 2 and VodPartialPageNotice() = "")
    PreparePage()
    OnVodPageResp(EventFor(m.vodPageRequestOwner, {assetList:[{contentId:"A"}],totalSize:10}))
    check_value("Duplicate-only page cannot auto-fetch through viewport refresh", 1, m.requests.Count())
    check_value("Duplicate-only page advances once without losing loop state", true, m.vodPage = 2 and m.rawItems.Count() = 2)
    PreparePage()
    m.rawItems = []
    OnVodPageError(EventFor(m.vodPageRequestOwner, "timeout_11s"))
    check_value("Initial timeout remains a full catalog error", "error", m.gridState)
    for each filter in ["all", "only_h264"]
        PreparePage()
        m.vodFilter = filter
        OnVodPageError(EventFor(m.vodPageRequestOwner, "timeout_20s"))
        RetryFailedVodPage()
        if not m.vodLoadingMore then LoadVodPage(2)
        OnVodPageResp(EventFor(m.vodPageRequestOwner, {assetList:[{contentId:"C"}],totalSize:10}))
        check_value("Explicit retry waits for navigation: " + filter, true, FormatJson(m.requests) = "[2,2]" and m.rawItems.Count() = 3 and m.vodPage = 2 and not m.vodLoadingMore)
    end for
    CheckSettingsPagination()
    CheckFilteredPageFailure()
    CheckFirstPageRetryFromRemote()
    CheckFilterDuringFirstPage()
    CheckFilterAfterFirstPageError()
    CheckContinueFilteredCatalog()
    CheckFilteredContinuationNotice()
    CheckLockedCategoryRetiresVodPage()
    CheckActualVodCategorySwitch()
    CheckMalformedLaterPage()
    CheckPageEnvelope()
    CheckRecommendedPageEnvelope()
    CheckPageTotalContract()
    CheckInconsistentFirstPage()
    CheckCompletedPageOwner()
    CheckEmptyCatalogRetry()
    CheckPartialBackFocus()
    CheckFilterDuringPartialRetry()
    CheckPageObserverFailures()
    CheckPageLifecycle()
    print "FAILURES="; m.failures.ToStr()
end sub

function GetFixtureScene() as Object
    return m.scene
end function
sub RetireSearchTask()
end sub
function Tern(condition as Boolean, yes as Dynamic, no as Dynamic) as Dynamic
    if condition then return yes
    return no
end function
sub RenderRail()
end sub
sub RenderCategories()
end sub
sub ShowSearchDialog()
end sub
sub EnsureLiveChannelVisible()
end sub
function IsLiveSection(section as String) as Boolean
    return false
end function
sub SetSection(index as Integer)
end sub
function FixtureSettingsHasField(field as String) as Boolean
    return field = "showSettings"
end function
sub OpenSettingsFromCatalog()
    m.NAV.Push({id:"settings"})
    m.region = "nav"
    m.navCursor = 1
    m.top = {scene:{showSettings:false, HasField:FixtureSettingsHasField}, GetScene:GetFixtureScene}
    EnterContent()
end sub
sub CheckSettingsPagination()
    PreparePage()
    prior = m.vodPageRequestOwner
    OpenSettingsFromCatalog()
    check_value("Settings stops the previous page before releasing it", true, m.top.scene.showSettings and prior.control = "STOP" and m.vodPageRequestOwner = invalid)
    check_value("Settings turns a pending page into one explicit retry", true, not m.vodLoadingMore and m.vodFailedPage = 2 and Instr(1, VodPartialPageNotice(), "Reintentar") > 0)
    OnVodPageResp(EventFor(prior, {assetList:[{contentId:"stale"}],totalSize:10}))
    check_value("Settings retains rows, cursor, selection and viewport", true, m.rawItems.Count() = 2 and m.vodPage = 1 and m.gridIdx = 1 and m.rowOffset = 3)
    RetryFailedVodPage()
    check_value("Settings return can restart the same page once", true, FormatJson(m.requests) = "[2,2]")
    OnVodPageResp(EventFor(prior, {assetList:[{contentId:"stale"}],totalSize:10}))
    check_value("A retired task never appends during the retry", 2, m.rawItems.Count())

    PreparePage()
    OnVodPageError(EventFor(m.vodPageRequestOwner, "timeout_20s"))
    OpenSettingsFromCatalog()
    check_value("Settings preserves an existing failed-page retry", true, m.vodFailedPage = 2 and not m.vodLoadingMore and m.requests.Count() = 1)

    PreparePage()
    m.rawItems = []
    m.items = []
    m.gridState = "loading"
    m.vodPage = 0
    m.pendingVodPage = 1
    OpenSettingsFromCatalog()
    check_value("Settings cancels an initial load without leaving a spinner", true, m.gridState = "error" and m.region = "grid" and not m.vodLoadingMore and m.vodFailedPage = 1)

    RetryFailedVodPage()
    check_value("First page remains explicitly retryable", true, m.requests.Count() = 2 and m.requests[1] = 1)
    if m.vodPageRequestOwner <> invalid
        OnVodPageResp(EventFor(m.vodPageRequestOwner, {assetList:[{contentId:"first"}],totalSize:2}))
    end if
    check_value("Valid first page restores navigation without another fetch", true, m.vodPage = 1 and m.gridState = "ready" and m.items.Count() = 1 and m.items[0].contentId = "first" and not m.vodLoadingMore and m.vodFailedPage = invalid and m.requests.Count() = 2)

    PreparePage()
    m.items = []
    m.vodFilter = "only_hevc"
    m.gridState = "loading"
    OpenSettingsFromCatalog()
    check_value("Settings stops filtered loading with no visible rows", "empty", m.gridState)
    check_value("Settings preserves filtered rows and their retry page", true, m.rawItems.Count() = 2 and m.vodFilter = "only_hevc" and m.vodFailedPage = 2 and not m.vodLoadingMore)
end sub

sub CheckFilteredPageFailure()
    for each failureKind in ["timeout", "malformed"]
        PreparePage()
        m.vodFilter = "only_h264"
        m.rawItems = [{contentId:"A", fixtureCodec:"H.265/HEVC"}]
        m.items = []
        OnVodPageResp(EventFor(m.vodPageRequestOwner, {assetList:[{contentId:"B", fixtureCodec:"H.265/HEVC"}], totalSize:10}))
        check_value(failureKind + " starts the real filtered auto-fetch", true, m.rawItems.Count() = 2 and m.items.Count() = 0 and m.pendingVodPage = 3 and m.vodLoadingMore and m.gridState = "loading")
        owner = m.vodPageRequestOwner
        if failureKind = "timeout"
            OnVodPageError(EventFor(owner, "timeout_20s"))
        else
            OnVodPageResp(EventFor(owner, {assetList:invalid}))
        end if
        check_value(failureKind + " preserves cached rows and the explicit retry", true, m.vodPageRequestOwner = invalid and not m.vodLoadingMore and m.vodFailedPage = 3 and m.vodPage = 2 and m.rawItems.Count() = 2 and FormatJson(m.requests) = "[2,3]")
        check_value(failureKind + " removes the ownerless spinner", "empty", m.gridState)
    end for
end sub

sub LoadItemsForCurrentCategory(allowReuse = true as Boolean)
    m.retryCalls += 1
    m.gridState = "loading"
    LoadVodPage(1)
end sub
sub CheckFirstPageRetryFromRemote()
    for each focusRegion in ["cats", "grid"]
        PreparePage()
        m.region = focusRegion
        m.rawItems = []
        m.items = []
        m.vodPageRequestOwner = invalid
        m.vodPage = 0
        m.requests = []
        m.retryCalls = 0
        LoadVodPage(1)
        OnVodPageError(EventFor(m.vodPageRequestOwner, "timeout_20s"))
        check_value(focusRegion + " first-page timeout shows an error", "error", m.gridState)
        Select_()
        Select_()
        check_value(focusRegion + " advertised OK retries page one exactly once", true, m.retryCalls = 1 and FormatJson(m.requests) = "[1,1]" and m.gridState = "loading")
    end for
end sub

sub VodFilterPref_Save(value as String)
    m.savedFixtureFilter = value
end sub
sub ShowUiNotice(message as String)
end sub
function VodFilterLabel() as String
    return m.vodFilter
end function
sub StartPendingFirstVodPage()
    PreparePage()
    m.rawItems = []
    m.items = []
    m.vodPage = 0
    m.vodTotal = 0
    m.gridState = "loading"
    m.requests = []
    LoadVodPage(1)
end sub
sub CheckFilterDuringFirstPage()
    StartPendingFirstVodPage()
    prior = m.vodPageRequestOwner
    CycleVodFilter()
    check_value("Filter changes keep the same in-flight first page", true, m.vodPageRequestOwner.IsSameNode(prior) and m.vodLoadingMore and m.pendingVodPage = 1 and FormatJson(m.requests) = "[1]")
    check_value("An in-flight first page is not reported as empty", "loading", m.gridState)
    OnVodPageResp(EventFor(prior, {assetList:[],totalSize:0}))
    check_value("A legitimately empty completed page settles without another request", true, m.gridState = "empty" and not m.vodLoadingMore and m.vodPage = 1 and m.requests.Count() = 1)
    StartPendingFirstVodPage()
    CycleVodFilter()
    OnVodPageError(EventFor(m.vodPageRequestOwner, "timeout_20s"))
    check_value("An interrupted initial page still reports a retryable error", true, m.gridState = "error" and not m.vodLoadingMore and m.vodPageRequestOwner = invalid and m.requests.Count() = 1)
    StartPendingFirstVodPage()
    CycleVodFilter()
    OnVodPageResp(EventFor(m.vodPageRequestOwner, {assetList:[{contentId:"new"}],totalSize:1}))
    check_value("A valid first page becomes ready and keeps the new filter", true, m.gridState = "ready" and m.items.Count() = 1 and m.items[0].contentId = "new" and m.savedFixtureFilter = "hide_hevc" and not m.vodLoadingMore and m.requests.Count() = 1)
end sub

sub CheckFilterAfterFirstPageError()
    StartPendingFirstVodPage()
    m.retryCalls = 0
    OnVodPageError(EventFor(m.vodPageRequestOwner, "timeout_20s"))
    CycleVodFilter()
    check_value("Changing filter preserves the uncompleted first-page error", "error", m.gridState)
    check_value("Changing filter persists preference without starting a request", true, m.savedFixtureFilter = "hide_hevc" and m.requests.Count() = 1 and m.vodPageRequestOwner = invalid)
    Select_()
    check_value("OK still retries the first page once after changing filter", true, m.retryCalls = 1 and FormatJson(m.requests) = "[1,1]" and m.vodLoadingMore)
end sub

sub CheckContinueFilteredCatalog()
    PreparePage()
    m.vodFilter = "only_h264"
    m.rawItems = [{contentId:"A", fixtureCodec:"H.265/HEVC"}]
    m.items = []
    OnVodPageError(EventFor(m.vodPageRequestOwner, "timeout_20s"))
    RetryFailedVodPage()
    OnVodPageResp(EventFor(m.vodPageRequestOwner, {assetList:[{contentId:"B", fixtureCodec:"H.265/HEVC"}], totalSize:3}))
    check_value("Successful explicit retry stays bounded and leaves no matching rows", true, m.gridState = "empty" and FormatJson(m.requests) = "[2,2]")
    Select_()
    Select_()
    check_value("OK continues filtered catalog one page without duplicates", "[2,2,3]", FormatJson(m.requests))
    if m.vodLoadingMore
        OnVodPageResp(EventFor(m.vodPageRequestOwner, {assetList:[{contentId:"C", fixtureCodec:"H.264/AVC"}], totalSize:3}))
    end if
    check_value("Continuation exposes a matching title on the next page", true, m.gridState = "ready" and m.items.Count() = 1)
end sub

sub CheckFilteredContinuationNotice()
    PreparePage()
    m.vodFilter = "only_h264"
    m.rawItems = [{contentId:"A", fixtureCodec:"H.265/HEVC"}]
    m.items = []
    OnVodPageError(EventFor(m.vodPageRequestOwner, "timeout_20s"))
    check_value("Failed page keeps the existing Play hint", "Catálogo parcial · ▶ Reintentar página", VodPartialPageNotice())
    RetryFailedVodPage()
    check_value("Retry in progress keeps the existing loading notice", "Catálogo parcial · Reintentando página…", VodPartialPageNotice())
    OnVodPageResp(EventFor(m.vodPageRequestOwner, {assetList:[{contentId:"B", fixtureCodec:"H.265/HEVC"}], totalSize:3}))
    check_value("Header renders the next-page OK hint after retry settles", "Sin coincidencias · OK para cargar más", m.renderedPartialNotice)
    m.vodLoadingMore = true
    check_value("An active page hides the OK hint", "", VodPartialPageNotice())
    m.vodLoadingMore = false
    m.gridState = "error"
    check_value("An error does not use the OK continuation hint", "", VodPartialPageNotice())
    m.gridState = "ready"
    check_value("Visible results do not use the empty-grid hint", "", VodPartialPageNotice())
    m.gridState = "empty"
    m.vodTotal = 2
    check_value("Completed catalog does not advertise OK", "", VodPartialPageNotice())
    m.vodTotal = 3
    m.vodFilter = "all"
    check_value("Unfiltered empty catalog does not advertise OK", "", VodPartialPageNotice())
end sub

sub CheckMalformedLaterPage()
    PreparePage()
    OnVodPageResp(EventFor(m.vodPageRequestOwner, {assetList:[false, 11],totalSize:20}))
    intact = m.vodPage = 1 and m.vodFailedPage = 2 and m.rawItems.Count() = 2 and m.gridIdx = 1 and m.rowOffset = 3
    check_value("Malformed later page remains uncommitted with current focus", true, intact)
    retried = RetryFailedVodPage()
    check_value("Malformed later page can retry the exact page", true, retried and FormatJson(m.requests) = "[2,2]")
    if retried then OnVodPageResp(EventFor(m.vodPageRequestOwner, {assetList:[{contentId:"C"}],totalSize:3}))
    check_value("Corrected later page appends without skipping its cursor", true, m.vodPage = 2 and m.rawItems.Count() = 3)
end sub

sub CheckNestedVodIdentities()
    PreparePage()
    rows = [{contentId:{id:"bad"}}, {contentId:["bad"]}, {contentId:"A"}, {contentId:"a"}, {name:"anonymous"}, {contentId:7}, {contentId:"unknown",restricted:"unknown"}, {contentId:"bad-lock",isLock:"false"}, {contentId:"locked",restricted:"1"}]
    OnVodPageResp(EventFor(m.vodPageRequestOwner, {assetList:rows,totalSize:10}))
    check_value("Nested IDs cannot discard valid siblings", true, m.vodPage = 1 and m.vodFailedPage = 2 and m.rawItems.Count() = 6 and m.items[m.gridIdx].contentId = "B")
    check_value("Keep case-distinct anonymous and numeric IDs", true, m.rawItems[2].contentId = "a" and m.rawItems[3].name = "anonymous" and m.rawItems[4].contentId = 7 and m.rawItems[5].contentId = "locked")
    PreparePage()
    invalidGroup = [{contentId:{id:"bad"}}, {contentId:["bad"]},{contentId:"bad-flag",restricted:"unknown"}]
    OnVodPageResp(EventFor(m.vodPageRequestOwner, {assetList:invalidGroup,totalSize:10}))
    check_value("Page of nested IDs stays retryable", true, m.vodPage = 1 and m.vodFailedPage = 2 and m.rawItems.Count() = 2 and m.gridIdx = 1)
end sub

function IsCatAdult(category as Object) as Boolean
    return category.tag = "locked"
end function
sub ClosePlayer()
end sub
sub CheckLockedCategoryRetiresVodPage()
    PreparePage()
    m.categories.Push({tag:"locked"})
    m.player = {visible:false}
    m.adultUnlocked = false
    m.liveFullscreen = false
    previousPage = m.vodPageRequestOwner
    ChooseCat(1)
    check_value("Locked category retires the old page request", true, m.vodPageRequestOwner = invalid and previousPage.control = "STOP" and not m.vodLoadingMore)
    OnVodPageResp(EventFor(previousPage, {assetList:[{contentId:"C"}],totalSize:3}))
    check_value("Previous category cannot replace locked state or focus", true, m.gridState = "locked" and m.catIdx = 1 and m.vodPage = 1 and m.gridIdx = 1 and m.rowOffset = 3 and m.items.Count() = 2 and m.items[1].contentId = "B")
end sub

sub CheckFilterDuringPartialRetry()
    PreparePage()
    m.rawItems = [{contentId:"retained", fixtureCodec:"H.265/HEVC"}]
    m.items = m.rawItems
    m.gridIdx = 0
    OnVodPageError(EventFor(m.vodPageRequestOwner, "timeout_20s"))
    RetryFailedVodPage()
    active = m.vodPageRequestOwner
    CycleVodFilter()
    check_value("Filtering during an explicit retry does not show a finished empty catalog", true, m.gridState = "loading" and m.items.Count() = 0 and m.rawItems.Count() = 1 and m.vodPageRequestOwner.IsSameNode(active) and FormatJson(m.requests) = "[2,2]")
    OnVodPageResp(EventFor(active, {assetList:[{contentId:"recovered", fixtureCodec:"H.264/AVC"}], totalSize:2}))
    check_value("The retried page publishes under the newly saved codec filter", true, m.gridState = "ready" and m.items.Count() = 1 and m.items[0].contentId = "recovered" and m.vodPage = 2 and not m.vodLoadingMore)
end sub

sub CheckPartialBackFocus()
    PreparePage()
    OnVodPageError(EventFor(m.vodPageRequestOwner, "timeout_20s"))
    handled = MoveBack()
    check_value("Back opens the current categories without retrying the failed page", true, handled and m.region = "cats" and m.vodFailedPage = 2 and FormatJson(m.requests) = "[2]")
    Select_()
    check_value("Reentering partial results preserves the selected row and retry", true, m.region = "grid" and m.gridIdx = 1 and m.rowOffset = 3 and m.items[m.gridIdx].contentId = "B" and m.vodFailedPage = 2 and FormatJson(m.requests) = "[2]")
    MoveBack()
    Move("down")
    check_value("Down from the current categories preserves the partial grid focus", true, m.region = "grid" and m.gridIdx = 1 and m.rowOffset = 3 and m.items[m.gridIdx].contentId = "B" and m.vodFailedPage = 2 and FormatJson(m.requests) = "[2]")
end sub

function IsFavCat(category as Object) as Boolean
    return false
end function
sub CheckActualVodCategorySwitch()
    PreparePage()
    m.player = {visible:false}
    m.categories.Push({tag:"different-category"})
    OnVodPageError(EventFor(m.vodPageRequestOwner, "timeout_20s"))
    RetryFailedVodPage()
    previousRetry = m.vodPageRequestOwner
    ChooseCat(1)
    currentCategory = m.vodPageRequestOwner
    check_value("Changing category stops the explicit retry", true, previousRetry.control = "STOP" and not currentCategory.IsSameNode(previousRetry))
    check_value("New category starts page one without inheriting rows or retry", true, m.catIdx = 1 and m.items.Count() = 0 and m.vodPage = 0 and m.pendingVodPage = 1 and m.vodFailedPage = invalid and FormatJson(m.requests) = "[2,2,1]")
    OnVodPageResp(EventFor(previousRetry, {assetList:[{contentId:"late-old-category"}],totalSize:3}))
    check_value("Retired retry cannot consume the current category task", true, m.vodPageRequestOwner.IsSameNode(currentCategory) and m.items.Count() = 0 and m.gridState = "loading")
    OnVodPageResp(EventFor(currentCategory, {assetList:[{contentId:"current-category"}, {contentId:"current-focus"}]}))
    check_value("Only the current category owns published rows", true, m.items.Count() = 2 and m.items[0].contentId = "current-category" and m.gridIdx = 0 and m.rowOffset = 0)
    m.gridIdx = 1
    MaybeLoadMoreVod()
    newContinuation = m.vodPageRequestOwner
    OnVodPageError(EventFor(previousRetry, "timeout_20s"))
    check_value("A retired category failure cannot disturb the new continuation", true, m.vodPageRequestOwner.IsSameNode(newContinuation) and m.vodFailedPage = invalid and m.items[m.gridIdx].contentId = "current-focus")
    OnVodPageError(EventFor(newContinuation, "timeout_20s"))
    check_value("Only the active failure keeps the new category retryable with its focused row", true, m.vodFailedPage = 2 and m.items.Count() = 2 and m.items[m.gridIdx].contentId = "current-focus")
    RetryFailedVodPage()
    OnVodPageResp(EventFor(m.vodPageRequestOwner, {assetList:[{contentId:"current-more"}]}))
    check_value("Retry merges into the new category without moving the selected row", true, m.vodPage = 2 and m.items.Count() = 3 and m.items[m.gridIdx].contentId = "current-focus")
end sub

sub CheckEmptyCatalogRetry()
    PreparePage()
    m.rawItems = [{contentId:"retained", fixtureCodec:"H.265/HEVC"}]
    m.items = []
    m.vodFilter = "only_h264"
    m.gridState = "loading"
    OnVodPageError(EventFor(m.vodPageRequestOwner, "timeout_20s"))
    started = RetryFailedVodPage()
    check_value("Explicit retry replaces misleading empty grid with loading", true, started and m.gridState = "loading" and m.items.Count() = 0 and m.vodRetryInFlight and FormatJson(m.requests) = "[2,2]")
    OnVodPageError(EventFor(m.vodPageRequestOwner, "timeout_20s"))
    check_value("A second failure settles back to empty with explicit retry", true, m.gridState = "empty" and m.vodFailedPage = 2 and not m.vodLoadingMore and m.rawItems.Count() = 1)
end sub

sub CheckCompletedPageOwner()
    PreparePage()
    finished = m.vodPageRequestOwner
    OnVodPageResp(EventFor(finished, {assetList:[{contentId:"C"}],totalSize:3}))
    check_value("Completed page keeps published rows but releases its task", true, m.vodPageRequestOwner = invalid and not m.vodLoadingMore and m.vodPage = 2 and m.items.Count() = 3)
    LoadVodPage(3)
    replacement = m.vodPageRequestOwner
    OnVodPageError(EventFor(finished, "timeout_20s"))
    check_value("A late error cannot consume the new task or stop the old completed task", true, m.vodPageRequestOwner.IsSameNode(replacement) and finished.control = "RUN" and m.gridState = "ready" and m.items.Count() = 3)
end sub

sub CheckInconsistentFirstPage()
    PreparePage()
    m.rawItems = []
    m.items = []
    m.vodPage = 0
    m.pendingVodPage = 1
    m.vodTotal = 0
    m.gridState = "loading"
    task = m.vodPageRequestOwner
    OnVodPageResp(EventFor(task, {assetList:[],totalSize:4}))
    check_value("An empty first page with advertised titles stays retryable", true, m.gridState = "error" and m.vodPage = 0 and m.items.Count() = 0 and not m.vodLoadingMore)
    LoadVodPage(1)
    OnVodPageResp(EventFor(m.vodPageRequestOwner, {assetList:[],totalSize:0}))
    check_value("An explicitly empty first page still settles normally", true, m.gridState = "empty" and m.vodPage = 1 and m.items.Count() = 0 and not m.vodLoadingMore)
end sub

sub CheckPageObserverFailures()
    for each field in ["rawResp", "error"]
        PreparePage()
        m.rawItems = []
        m.items = []
        m.vodPage = 0
        m.vodTotal = 0
        m.gridState = "loading"
        m.deniedField = field
        LoadVodPage(1)
        unavailable = m.latestTask
        check_value("First page shows an error when " + field + " registration fails", true, m.gridState = "error" and not m.vodLoadingMore and m.vodPageRequestOwner = invalid)
        check_value("First page detaches and stops after failed " + field + " registration", true, unavailable.control = "STOP" and unavailable.detached.Count() = 2)
        OnVodPageResp(EventFor(unavailable, {assetList:[{contentId:"stale"}],totalSize:1}))
        check_value("Rejected initial owner cannot publish: " + field, true, m.rawItems.Count() = 0 and m.vodPage = 0)

        PreparePage()
        OnVodPageError(EventFor(m.vodPageRequestOwner, "timeout_20s"))
        m.deniedField = field
        RetryFailedVodPage()
        unavailable = m.latestTask
        check_value("Failed retry registration preserves visible results: " + field, true, not m.vodLoadingMore and not m.vodRetryInFlight and m.vodPageRequestOwner = invalid and m.vodFailedPage = 2 and m.vodPage = 1 and m.items.Count() = 2 and m.items[m.gridIdx].contentId = "B" and m.rowOffset = 3 and m.vodFilter = "all")
        check_value("Retry detaches and stops after failed " + field + " registration", true, unavailable.control = "STOP" and unavailable.detached.Count() = 2)
        m.deniedField = ""
        RetryFailedVodPage()
        OnVodPageResp(EventFor(unavailable, {assetList:[{contentId:"stale"}],totalSize:3}))
        if m.vodPageRequestOwner <> invalid
                recoveredRows = [{contentId:"B"}, {contentId:"fresh"}, {contentId:"fresh"}]
            OnVodPageResp(EventFor(m.vodPageRequestOwner, {assetList:recoveredRows,totalSize:3}))
        end if
        check_value("Only the newly observed retry can append distinct results: " + field, true, FormatJson(m.requests) = "[2,2,2]" and m.vodPage = 2 and m.rawItems.Count() = 3 and m.rawItems[2].contentId = "fresh" and m.items[m.gridIdx].contentId = "B" and not m.vodLoadingMore)
    end for
end sub

sub PrepareFirstPageForTotalContract()
    PreparePage(1)
    m.rawItems = []
    m.items = []
    m.gridIdx = 0
    m.vodPage = 0
    m.pendingVodPage = 1
    m.vodTotal = 0
    m.gridState = "loading"
    m.requests = [1]
end sub
sub CheckPageTotalContract()
    PrepareFirstPageForTotalContract()
    OnVodPageResp(EventFor(m.vodPageRequestOwner, {assetList:[{contentId:"A"}],totalSize:"2"}))
    check_value("A decimal string total resumes ordinary pagination", "[1,2]", FormatJson(m.requests))

    PrepareFirstPageForTotalContract()
    OnVodPageResp(EventFor(m.vodPageRequestOwner, {assetList:[{contentId:"A"}]}))
    EnsureRowVisible()
    check_value("Unknown total does not trigger speculative paging", "[1]", FormatJson(m.requests))
    Move("down")
    check_value("Demand can continue after a page with no reported total", "[1,2]", FormatJson(m.requests))
    if m.vodPageRequestOwner <> invalid then OnVodPageResp(EventFor(m.vodPageRequestOwner, {assetList:[]}))
    Move("down")
    check_value("An empty next page ends demand paging with rows retained", true, FormatJson(m.requests) = "[1,2]" and m.items.Count() = 1 and m.items[0].contentId = "A" and not m.vodLoadingMore)

    PrepareFirstPageForTotalContract()
    m.vodFilter = "only_h264"
    OnVodPageResp(EventFor(m.vodPageRequestOwner, {assetList:[{contentId:"A",fixtureCodec:"H.265/HEVC"}],totalSize:"2pending"}))
    check_value("A malformed total cannot trigger a speculative fetch", true, m.gridState = "empty" and Instr(1, VodPartialPageNotice(), "OK") > 0 and FormatJson(m.requests) = "[1]")
    Select_()
    if m.vodPageRequestOwner <> invalid then OnVodPageResp(EventFor(m.vodPageRequestOwner, {assetList:[{contentId:"A",fixtureCodec:"H.265/HEVC"}]}))
    Select_()
    check_value("A duplicate-only result stops unknown-total continuation", true, FormatJson(m.requests) = "[1,2]" and m.vodPage = 2 and VodPartialPageNotice() = "")

    PrepareFirstPageForTotalContract()
    OnVodPageResp(EventFor(m.vodPageRequestOwner, {assetList:[],totalSize:0}))
    Move("down")
    check_value("An explicit zero remains a legitimately empty catalog", true, FormatJson(m.requests) = "[1]" and m.gridState = "empty")

    PrepareFirstPageForTotalContract()
    OnVodPageResp(EventFor(m.vodPageRequestOwner, {assetList:[{contentId:"A"}],totalSize:1.5}))
    check_value("Fractional totals do not trigger speculative continuation", true, m.vodTotal = invalid and FormatJson(m.requests) = "[1]")
    Move("down")
    check_value("Explicit demand still requests the next page", "[1,2]", FormatJson(m.requests))
    check_value("Fractional numeric totals preserve the previous valid total", 12, ResolveVodPageTotal(2.5,12))
    check_value("Whole numeric float totals remain compatible", 12, ResolveVodPageTotal(12.0,invalid))
    check_value("Boxed zero is a known empty total", 0, ResolveVodPageTotal(BoxCatalogTotal(0),invalid))
    check_value("Boxed positive total preserves provider count", 48, ResolveVodPageTotal(BoxCatalogTotal(48),invalid))
    check_value("Negative boxed total retains previous valid count", 12, ResolveVodPageTotal(BoxCatalogTotal(-1),12))
    PrepareFirstPageForTotalContract()
    OnVodPageResp(EventFor(m.vodPageRequestOwner, {assetList:[],totalSize:BoxCatalogTotal(0)}))
    Move("down")
    check_value("Boxed zero through response ends paging without speculative fetch",true,m.gridState="empty" and FormatJson(m.requests)="[1]")
    PrepareFirstPageForTotalContract()
    OnVodPageResp(EventFor(m.vodPageRequestOwner, {assetList:[{contentId:"A"}],totalSize:BoxCatalogTotal(48)}))
    check_value("Boxed positive total through response continues the next owned page",true,m.vodTotal=48 and FormatJson(m.requests)="[1,2]")
end sub

sub CheckPageEnvelope()
    PreparePage()
    previous = m.vodPageRequestOwner
    OnVodPageResp(EventFor(previous, 17))
    check_value("A scalar payload retains the owned page cursor and current focus", true, m.vodPage = 1 and m.vodFailedPage = 2 and m.rawItems.Count() = 2 and m.gridIdx = 1 and m.rowOffset = 3 and not m.vodLoadingMore)
    retried = RetryFailedVodPage()
    check_value("A malformed envelope can retry the same page", true, retried and FormatJson(m.requests) = "[2,2]")
    OnVodPageResp(EventFor(previous, {assetList:[{contentId:"retired"}],totalSize:3}))
    check_value("Late retired payload cannot replace the retry owner", true, m.vodPageRequestOwner <> invalid and m.rawItems.Count() = 2)
    if retried then OnVodPageResp(EventFor(m.vodPageRequestOwner, {assetList:[{contentId:"recovered"}],totalSize:3}))
    check_value("The valid retry appends without changing the selected title", true, m.vodPage = 2 and m.rawItems.Count() = 3 and m.items[m.gridIdx].contentId = "B")
end sub

sub CheckRecommendedPageEnvelope()
    PreparePage(1,"home")
    m.rawItems = []
    m.items = []
    m.vodPage = 0
    m.pendingVodPage = 1
    m.vodTotal = 0
    m.gridState = "loading"
    active = m.vodPageRequestOwner
    OnVodPageResp(EventFor(active, {recommendList:[{assetList:[{contentId:"one"},{contentId:"two"}]},{assetList:[{contentId:"two"},{contentId:"three"}]}],totalSize:3}))
    check_value("Recommended groups publish unique ordered rows through the owned page", true, m.vodPage = 1 and m.items.Count() = 3 and m.items[0].contentId = "one" and m.items[2].contentId = "three" and m.gridState = "ready" and m.vodPageRequestOwner = invalid)
    LoadVodPage(2)
    nextPage = m.vodPageRequestOwner
    OnVodPageResp(EventFor(active, {recommendList:[{assetList:[{contentId:"retired"}]}]}))
    check_value("Retired grouped response cannot affect successor", true, m.vodPageRequestOwner.IsSameNode(nextPage) and m.rawItems.Count() = 3)
    OnVodPageResp(EventFor(nextPage, {recommendList:[{assetList:[{contentId:"unconfirmed"}]},{assetList:"malformed"}]}))
    check_value("Malformed grouped page preserves rows and exact retry cursor", true, m.rawItems.Count() = 3 and m.vodPage = 1 and m.vodFailedPage = 2 and not m.vodLoadingMore)
    retried = RetryFailedVodPage()
    check_value("Explicit retry requests the same page", true, retried and m.requests.Peek() = 2)
    if retried then OnVodPageResp(EventFor(m.vodPageRequestOwner,{recommendList:[],totalSize:3}))
    check_value("Explicitly empty recommendation page settles without inventing rows", true, retried and m.vodPage = 2 and m.rawItems.Count() = 3 and m.vodFailedPage = invalid and not m.vodLoadingMore)
    PreparePage()
    OnVodPageResp(EventFor(m.vodPageRequestOwner,{recommendList:[{assetList:[{contentId:"not-for-vod"}]}],totalSize:3}))
    check_value("Grouped home envelope is not accepted in movie or series catalog", true, m.rawItems.Count() = 2 and m.vodPage = 1 and m.vodFailedPage = 2)
end sub


sub CheckPageLifecycle()
    PreparePage()
    completed = m.vodPageRequestOwner
    OnVodPageResp(EventFor(completed, {assetList:[{contentId:"C"}],totalSize:3}))
    check_value("Successful page releases both callbacks without stopping completed work", true, completed.detached.Count() = 2 and completed.detached[0] = "rawResp" and completed.detached[1] = "error" and completed.control = "RUN" and m.vodPageRequestOwner = invalid)
    PreparePage()
    malformed = m.vodPageRequestOwner
    OnVodPageResp(EventFor(malformed, {assetList:"bad"}))
    check_value("Malformed page detaches both callbacks and preserves partial results", true, malformed.detached.Count() = 2 and malformed.detached[0] = "rawResp" and malformed.detached[1] = "error" and malformed.control = "RUN" and m.vodFailedPage = 2 and m.items.Count() = 2)
    PreparePage()
    failed = m.vodPageRequestOwner
    OnVodPageError(EventFor(failed, "timeout_20s"))
    check_value("Terminal transport error detaches callbacks without stopping finished work", true, failed.detached.Count() = 2 and failed.detached[0] = "rawResp" and failed.detached[1] = "error" and failed.control = "RUN" and m.vodFailedPage = 2)
    PreparePage()
    replaced = m.vodPageRequestOwner
    LoadVodPage(3)
    current = m.vodPageRequestOwner
    OnVodPageResp(EventFor(replaced, {assetList:[{contentId:"stale"}],totalSize:3}))
    check_value("Replaced page detaches and stops only old owner", true, replaced.detached.Count() = 2 and replaced.detached[0] = "rawResp" and replaced.detached[1] = "error" and replaced.control = "STOP" and current.detached.Count() = 0 and current.control = "RUN" and m.vodPageRequestOwner.IsSameNode(current))
    RetireCatalogItemTask()
    check_value("Catalog retirement detaches and stops active task", true, current.detached.Count() = 2 and current.detached[0] = "rawResp" and current.detached[1] = "error" and current.control = "STOP" and m.vodPageRequestOwner = invalid)
end sub

sub CheckMixedPageRecovery()
    PreparePage()
    previous = m.vodPageRequestOwner
    OnVodPageResp(EventFor(previous, {assetList:[{contentId:"C"}, 17, {contentId:"bad",restricted:"unknown"}],totalSize:10}))
    check_value("Mixed response preserves valid siblings and focused tile", true, m.rawItems.Count() = 3 and m.items[m.gridIdx].contentId = "B")
    check_value("Mixed response exposes retry for the incomplete page", true, m.vodFailedPage = 2 and Instr(1,VodPartialPageNotice(),"Reintentar") > 0)
    EnsureRowVisible()
    check_value("Incomplete page cannot start an automatic request", 1, m.requests.Count())
    retried = RetryFailedVodPage()
    check_value("Retry requests the same page once", true, retried and FormatJson(m.requests) = "[2,2]")
    if retried then OnVodPageResp(EventFor(m.vodPageRequestOwner, {assetList:[{contentId:"C"},{contentId:"D"}],totalSize:10}))
    check_value("Recovered page deduplicates retained rows", true, m.vodFailedPage = invalid and m.vodPage = 2 and m.rawItems.Count() = 4 and m.rawItems[3].contentId = "D")
end sub

sub CheckMixedFirstPageRecovery()
    PreparePage(1)
    m.vodPage = 0
    m.pendingVodPage = 1
    m.rawItems = []
    m.items = []
    m.gridIdx = 0
    m.rowOffset = 0
    m.requests = [1]
    OnVodPageResp(EventFor(m.vodPageRequestOwner, {assetList:[{name:"legacy"},{contentId:"A"},false],totalSize:3}))
    check_value("Partial first page retains valid rows without confirming the cursor", true, m.vodPage = 0 and m.vodFailedPage = 1 and m.rawItems.Count() = 2)
    retried = RetryFailedVodPage()
    check_value("First-page retry uses the same owner once", true, retried and FormatJson(m.requests) = "[1,1]")
    if not retried then return
    OnVodPageResp(EventFor(m.vodPageRequestOwner, {assetList:[{name:"legacy"},{contentId:"A"},false],totalSize:3}))
    check_value("Repeated incomplete response stays explicitly retryable", true, m.vodPage = 0 and m.vodFailedPage = 1 and m.rawItems.Count() = 2)
    retried = RetryFailedVodPage()
    if retried then OnVodPageResp(EventFor(m.vodPageRequestOwner, {assetList:[{name:"legacy"},{contentId:"A"},{contentId:"B"}],totalSize:3}))
    check_value("Legacy rows do not multiply when a repaired page is merged", true, m.vodPage = 1 and m.vodFailedPage = invalid and m.rawItems.Count() = 3)
    check_value("Retries never advance automatically", "[1,1,1]", FormatJson(m.requests))
end sub

sub CheckSelectedNavFirstPageRetry()
    PreparePage(1)
    m.region="nav" : m.navCursor=m.navIdx : m.railToggleFocused=false
    m.rawItems=[] : m.items=[] : m.vodPage=0 : m.vodTotal=0
    m.retryCalls=0
    OnVodPageError(EventFor(m.vodPageRequestOwner,"context_changed"))
    check_value("Initial error remains visible with selected rail focus",true,m.gridState="error" and m.region="nav" and m.vodPageRequestOwner=invalid)
    Select_()
    check_value("Single advertised OK immediately retries from selected rail",true,m.retryCalls=1 and FormatJson(m.requests)="[1,1]" and m.vodLoadingMore)
    Select_()
    check_value("Repeated OK does not duplicate the active retry",true,m.retryCalls=1 and FormatJson(m.requests)="[1,1]")
end sub

function BoxCatalogTotal(value as Object) as Object
    return value
end function
