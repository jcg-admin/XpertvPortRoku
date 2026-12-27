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
    check_value("Response still settles without resetting the cursor", true, m.vodPage = 2 and not m.vodLoadingMore and m.gridIdx = 7)
    m.vodFilter = "all"
    m.vodLoadingMore = true
    m.pendingVodPage = 3
    mixed = {assetList:[{contentId:"B",name:"new"}, "invalid row", {name:"anonymous"}, {contentId:"B",name:"duplicate"}],totalSize:30}
    OnVodPageResp({task:m.itemTask, payload:mixed, GetRoSGNode:Owner, GetData:GetData})
    names = []
    for each item in m.rawItems
        if Type(item) = "roAssociativeArray" then names.Push(item.name) else names.Push("invalid")
    end for
    check_value("Mixed page keeps first valid occurrences and anonymous records", "first,new,anonymous", names.Join(","))
    print "FAILURES=";m.failures
end sub
