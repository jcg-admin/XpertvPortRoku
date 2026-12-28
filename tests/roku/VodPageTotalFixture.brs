sub Main()
    m.failures = 0
    m.navIdx = 0
    m.NAV = [{id:"movies"}]
    m.vodFilter = "all"
    m.vodTotal = 30
    m.rawItems = [{contentId:"existing"}]
    m.itemTask = {id:2, IsSameNode:SameNode}
    m.pendingVodPage = 3
    m.vodLoadingMore = true
    invalidTotal = {assetList:[{contentId:"next"}], totalSize:-1}
    OnVodPageResp({task:m.itemTask,payload:invalidTotal,GetRoSGNode:Owner,GetData:GetData})
    check_value("Negative total cannot terminate pagination prematurely", 30, m.vodTotal)
    m.vodLoadingMore = true
    m.pendingVodPage = 4
    m.itemTask = {id:3, IsSameNode:SameNode}
    invalidText = {assetList:[], totalSize:"unknown"}
    OnVodPageResp({task:m.itemTask,payload:invalidText,GetRoSGNode:Owner,GetData:GetData})
    check_value("Malformed total cannot replace last usable count", 30, m.vodTotal)
    m.vodLoadingMore = true
    m.pendingVodPage = 5
    m.itemTask = {id:4, IsSameNode:SameNode}
    validTotal = {assetList:[], totalSize:51}
    OnVodPageResp({task:m.itemTask,payload:validTotal,GetRoSGNode:Owner,GetData:GetData})
    check_value("Valid total still updates the page limit", 51, m.vodTotal)
    check_value("Valid rows and cursor still advance", true, m.rawItems.Count() = 2 and m.vodPage = 5 and not m.vodLoadingMore)
    print "FAILURES=";m.failures
end sub
