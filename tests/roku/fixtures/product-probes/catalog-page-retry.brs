function Api_OpTask(op, args)
    if op = "columns"
        m.calls = m.calls + 1
    else
        m.pages = m.pages + args.page.ToStr()
    end if
    if m.unavailable then return invalid
    return {ObserveField: observe, IsSameNode: sameNode, id: m.pages + m.calls.ToStr()}
end function
function sameNode(src)
    return m.id = src.id
end function
sub observe(field, callback)
end sub
function getPayload()
    return m.payload
end function
function getSource()
    return m.src
end function
function fixture(payload, src)
    return {payload: payload, src: src, GetData: getPayload, GetRoSGNode: getSource}
end function
function scene()
    return m
end function
function v4a37(code)
    return code = "expired"
end function
function GRID_COLS()
    return 5
end function
sub RenderGrid()
end sub
sub RenderHeader()
end sub
sub RenderCategories()
end sub
sub MaybeEnterPending()
end sub
sub ApplyVodFilter(keep)
    m.items = m.rawItems
end sub
sub Main()
    m.failures = 0
    m.top = {GetScene: scene, sessionStale: false}
    m.calls = 0
    m.navIdx = 0
    m.nav = [{id:"vod", vodCol:1}]
    m.categories = [{id:1,tag:""}]
    m.catIdx = 0
    m.gridIdx = 0
    m.vodFilter = "all"
    for each mode in ["network", "malformed", "missing"]
        m.rawItems = []
        m.pages = ""
        m.unavailable = false
        LoadItemsForCurrentCategory()
        OnVodPageResp(fixture(FormatJson({returnCode:"0",data:{assetList:[1], totalSize:3}}), m.itemTask))
        previous = m.itemTask
        m.unavailable = mode = "missing"
        MaybeLoadMoreVod()
        if mode = "network"
            OnVodPageError(fixture("timeout", m.itemTask))
        else if mode = "malformed"
            OnVodPageResp(fixture("{}", m.itemTask))
        end if
        m.unavailable = false
        MaybeLoadMoreVod()
        MaybeLoadMoreVod()
        OnVodPageResp(fixture(FormatJson({returnCode:"0",data:{assetList:[2]}}), m.itemTask))
        MaybeLoadMoreVod()
        OnVodPageResp(fixture(FormatJson({returnCode:"0",data:{assetList:[3]}}), m.itemTask))
        check_value(mode, "1223 [1,2,3]", m.pages + " " + FormatJson(m.rawItems))
    end for
    m.rawItems = []
    LoadVodPage(1)
    OnVodPageResp(fixture(FormatJson({returnCode:"0",data:{assetList:[99]}}), previous))
    OnVodPageResp(fixture(FormatJson({returnCode:"0",data:{assetList:[1]}}), m.itemTask))
    check_value("stale", "[1]", FormatJson(m.rawItems))
    print "FAILURES=";m.failures
end sub
