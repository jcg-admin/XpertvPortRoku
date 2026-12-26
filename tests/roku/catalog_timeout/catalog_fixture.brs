function NativeTaskIdentity(other as Object) as Boolean
    return m.identity = other.identity
end function
sub ObserveNoop(field as String, callback as String)
end sub
sub RetireObserver(field as String)
    m.retiredObservers = m.retiredObservers + 1
end sub
function Api_OpTask(op as String, args as Object) as Dynamic
    if op <> "filter" then return invalid
    m.starts.Push(args.page)
    m.tags.Push(args.tag)
    if m.taskUnavailable then return invalid
    return {identity:m.starts.Count(), IsSameNode:NativeTaskIdentity, ObserveField:ObserveNoop,
        UnobserveField:RetireObserver, retiredObservers:0, control:"new"}
end function
function NodeOf() as Object
    return m.src
end function
function DataOf() as Dynamic
    return m.payload
end function
function event_for(src as Object, payload as Dynamic) as Object
    return {src:src, payload:payload, GetRoSGNode:NodeOf, GetData:DataOf}
end function
function Api_ParseOp(raw as String, status = invalid as Dynamic) as Dynamic
    if raw = "session_expired"
        if status <> invalid and status.allowRenew = false then return invalid
        m.renewSignals = m.renewSignals + 1
        if status <> invalid then status.renewing = true
        return invalid
    end if
    return ParseJson(raw)
end function
function Api_LicenseGone(raw as Dynamic) as Boolean
    return false
end function
function SafeStr(raw as Dynamic) as String
    if raw = invalid then return ""
    return raw.ToStr()
end function
function GRID_COLS() as Integer
    return 5
end function
sub RenderGrid()
    m.draws = m.draws + 1
end sub
sub RenderHeader()
end sub
sub LoadCategoriesForSection(retrying = false as Boolean)
end sub
sub MaybeEnterPending()
end sub
sub ApplyVodFilter(keep as Boolean)
    m.items = m.rawItems
    m.gridState = "ready"
end sub
sub ShowUiNotice(message as String)
    m.notice = message
end sub
function task_label(task as Dynamic) as Integer
    if task = invalid then return 0
    return task.identity
end function
sub reset_catalog()
    m.starts = []
    m.tags = []
    m.navIdx = 0
    m.nav = [{id:"vod",vodCol:3},{id:"anime",vodCol:9}]
    m.categories = [{tag:"a"},{tag:"b"}]
    m.catIdx = 0
    m.items = []
    m.rawItems = []
    m.vodPage = 0
    m.vodTotal = 0
    m.vodLoadingMore = false
    m.vodPageTask = invalid
    m.renewSignals = 0
    m.vodRenewWaitPage = 0
    m.vodFailedPage = 0
    m.gridState = "loading"
    m.vodFilter = "all"
    m.gridIdx = 0
    m.rowOffset = 0
    m.itemTask = invalid
    m.taskUnavailable = false
    m.seriesMode = false
    m.draws = 0
    m.notice = ""
end sub
sub Main()
    m.failures = 0
    reset_catalog()
    LoadVodPage(1)
    old = m.itemTask
    OnVodPageError(event_for(old, "timeout_20s"))
    check_value("timeout on page one starts one replacement", "[1,1]", FormatJson(m.starts))
    retry = m.itemTask
    check_value("retired task has two observers removed", 2, old.retiredObservers)
    check_value("retired task receives stop", "STOP", old.control)
    check_value("replacement keeps original tag", "a", m.tags[m.tags.Count() - 1])
    check_value("fallback uses a new source node", true, task_label(retry) > task_label(old))
    OnVodPageResp(event_for(old, "{""assetList"":[99]}"))
    check_value("late response cannot poison empty page", "[]", FormatJson(m.rawItems))
    if retry <> invalid
        OnVodPageResp(event_for(retry, "{""assetList"":[1],""totalSize"":3}"))
        OnVodPageResp(event_for(retry, "{""assetList"":[1],""totalSize"":3}"))
    end if
    check_value("successful retry installs data exactly once", "[1]", FormatJson(m.rawItems))

    reset_catalog()
    LoadVodPage(1)
    OnVodPageError(event_for(m.itemTask, "timeout_20s"))
    if m.itemTask <> invalid and m.vodLoadingMore then OnVodPageError(event_for(m.itemTask, "timeout_20s"))
    check_value("retries stop at two attempts", "[1,1]", FormatJson(m.starts))
    check_value("exhausted first page unlocks error state", "error", m.gridState)
    check_value("exhausted first page records explicit retry target", 1, m.vodFailedPage)

    reset_catalog()
    m.rawItems = [1,2]
    m.items = m.rawItems
    m.gridState = "ready"
    m.vodPage = 1
    m.vodTotal = 3
    m.gridIdx = 1
    m.rowOffset = 2
    LoadVodPage(2)
    OnVodPageError(event_for(m.itemTask, "timeout_11s"))
    if m.itemTask <> invalid and m.vodLoadingMore then OnVodPageError(event_for(m.itemTask, "timeout_11s"))
    MaybeLoadMoreVod()
    MaybeLoadMoreVod()
    check_value("navigation cannot retry exhausted page", "[2,2]", FormatJson(m.starts))
    check_value("valid items and selection preserved", "[1,2]|1|2", FormatJson(m.rawItems)+"|"+m.gridIdx.ToStr()+"|"+m.rowOffset.ToStr())
    check_value("last committed page stays unchanged", 1, m.vodPage)
    check_value("failed second page records explicit retry target", 2, m.vodFailedPage)

    reset_catalog()
    LoadVodPage(1)
    old = m.itemTask
    m.navIdx = 1
    m.catIdx = 1
    OnVodPageError(event_for(old, "timeout_20s"))
    check_value("navigation ignores old timeout", "loading", m.gridState)
    check_value("navigation never starts old retry", "[1]", FormatJson(m.starts))
    OnVodPageResp(event_for(old, "{""assetList"":[99]}"))
    check_value("navigation ignores old response", "[]", FormatJson(m.rawItems))

    reset_catalog()
    LoadVodPage(1)
    OnVodPageError(event_for(m.itemTask, "http_403"))
    check_value("authorization status is not timeout retry", "[1]", FormatJson(m.starts))
    check_value("authorization path releases busy", false, m.vodLoadingMore)

    reset_catalog()
    LoadVodPage(1)
    OnVodPageResp(event_for(m.itemTask, "{""assetList"":{}}"))
    check_value("malformed outcome is not timeout retry", "[1]", FormatJson(m.starts))
    check_value("malformed outcome releases busy", false, m.vodLoadingMore)
    ' EXTENDED_CATALOG_TESTS
    print "FAILURES=";m.failures
end sub
