sub Main()
    m.failures = 0
    m.navIdx = 0
    m.NAV = [{id:"movies"}]
    m.vodFilter = "avc"
    m.vodLoadingMore = true
    m.vodPage = 1
    m.pendingVodPage = 2
    m.rawItems = [{contentId:"A", name:"first"}]
    m.gridIdx = 7
    m.itemTask = {id:2, IsSameNode:SameNode}
    m.autoCalls = 0
    m.vodAutoFetchCount = 0
    bad = {assetList:["not a row", 9, invalid, ["not an object"]], totalSize:30}
    OnVodPageResp({task:m.itemTask, payload:bad, GetRoSGNode:Owner, GetData:GetData})
    check_value("Malformed entries never publish catalog rows", 1, m.rawItems.Count())
    check_value("Malformed entries cannot cause automatic pagination", 0, m.autoCalls)
    if IncludePageRetryCase()
        check_value("Malformed later page settles and keeps its retry cursor", true, m.vodPage = 1 and m.vodFailedPage = 2 and not m.vodLoadingMore and m.gridIdx = 7)
    else
        check_value("Response still settles without resetting the cursor", true, m.vodPage = 2 and not m.vodLoadingMore and m.gridIdx = 7)
    end if
    m.vodFilter = "all"
    m.vodLoadingMore = true
    m.pendingVodPage = 3
    if IncludePageRetryCase() then m.pendingVodPage = 2
    m.itemTask = {id:3, IsSameNode:SameNode}
    mixed = {assetList:[{contentId:"B",name:"new"}, "invalid row", {name:"anonymous"}, {contentId:"B",name:"duplicate"}],totalSize:30}
    OnVodPageResp({task:m.itemTask, payload:mixed, GetRoSGNode:Owner, GetData:GetData})
    names = []
    for each item in m.rawItems
        if Type(item) = "roAssociativeArray" then names.Push(item.name) else names.Push("invalid")
    end for
    check_value("Mixed page keeps first valid occurrences and anonymous records", "first,new,anonymous", names.Join(","))
    if IncludeFirstPageCases()
        m.vodLoadingMore = true
        m.vodPage = 0
        m.pendingVodPage = 1
        m.rawItems = []
        m.error = ""
        m.itemTask = {id:4, IsSameNode:SameNode}
        OnVodPageResp({task:m.itemTask, payload:bad, GetRoSGNode:Owner, GetData:GetData})
        check_value("Malformed initial page fails without advancing", true, m.error = "invalid_list" and m.vodPage = 0 and not m.vodLoadingMore)
        m.itemTask = {id:5, IsSameNode:SameNode}
        m.vodLoadingMore = true
        m.vodPage = 0
        m.error = ""
        emptyPage = {assetList:[], totalSize:0}
        OnVodPageResp({task:m.itemTask, payload:emptyPage, GetRoSGNode:Owner, GetData:GetData})
        check_value("An explicitly empty first page still settles normally", true, m.error = "" and m.vodPage = 1 and not m.vodLoadingMore)
    end if
    print "FAILURES=";m.failures
end sub
