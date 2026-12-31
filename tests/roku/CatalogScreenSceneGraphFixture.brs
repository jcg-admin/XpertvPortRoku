' Propietarios SceneGraph reales; sólo proveedor/render son sintéticos.
sub init()
    m.NAV=[{id:"vod",vodCol:76177},{id:"vod",vodCol:76178},{id:"vod",vodCol:76180},{id:"anime",vodCol:76178}]
    m.categories=[{tag:""}]
    m.navIdx=0 : m.catIdx=0
    m.vodFilter="all"
end sub
sub PrepareSceneCatalog(index as Integer,tag as String)
    RetireVodPageOwner()
    m.navIdx=index
    m.categories=[{tag:tag}]
    m.rawItems=[] : m.items=[] : m.gridIdx=0 : m.rowOffset=0
    m.vodPage=0 : m.vodTotal=0 : m.gridState="loading"
    m.vodLoadingMore=false : m.vodFailedPage=invalid : m.vodRetryInFlight=false
end sub
function RunCatalogChecks() as Boolean
    m.failures=0
    for i=0 to 3
        PrepareSceneCatalog(i,"")
        LoadVodPage(1)
        expected=m.NAV[i].vodCol.ToStr()+"-1"
        check_value("Real XML page owner delivers selected section "+i.ToStr(),true,m.gridState="ready" and m.vodPage=1 and m.items.Count()=1 and m.items[0].contentId=expected and m.vodPageRequestOwner=invalid)
    end for
    LoadVodPage(2)
    check_value("Real XML owner paginates without dropping preceding row",true,m.vodPage=2 and m.items.Count()=2 and m.items[1].contentId="76178-2")
    PrepareSceneCatalog(0,"error")
    LoadVodPage(1)
    check_value("Provider terminal error clears its owner",true,m.gridState="error" and not m.vodLoadingMore and m.vodPageRequestOwner=invalid)
    m.categories[0].tag=""
    LoadVodPage(1)
    check_value("Explicit retry constructs a new owner and admits valid data",true,m.gridState="ready" and m.items.Count()=1 and m.vodPage=1)
    PrepareSceneCatalog(0,"deferred")
    LoadVodPage(1)
    old=m.vodPageRequestOwner
    task=old.CallFunc("GetTransportForFixture")
    LoadVodPage(1)
    check_value("Equivalent pending request does not duplicate real owner",true,old.IsSameNode(m.vodPageRequestOwner))
    RetireVodPageOwner()
    check_value("Real owner retirement sends STOP before detach",true,task.control="STOP" and m.vodPageRequestOwner=invalid)
    PrepareSceneCatalog(1,"deferred")
    LoadVodPage(1)
    nextOwner=m.vodPageRequestOwner
    task.rawResp=FormatJson({assetList:[{contentId:"foreign"}],totalSize:1})
    check_value("Late actual transport cannot publish into new owner",true,m.rawItems.Count()=0 and m.vodPageRequestOwner.IsSameNode(nextOwner))
    nextTransport=nextOwner.CallFunc("GetTransportForFixture")
    nextTransport.rawResp=FormatJson({assetList:[{contentId:"current"}],totalSize:1})
    check_value("Current transport publishes exactly once",true,m.items.Count()=1 and m.items[0].contentId="current" and m.vodPageRequestOwner=invalid)
    print "FAILURES=";m.failures
    return m.failures=0
end function
sub RenderHeader()
end sub
sub RenderGrid()
end sub
sub ApplyVodFilter(keepSelection as Boolean)
    m.items=m.rawItems : m.gridState="ready"
end sub
sub MaybeEnterPending()
end sub
sub SetGridError(context as String, detail as Dynamic)
    m.gridState="error"
end sub
sub MarkVodCacheRetry(key as Dynamic, page as Dynamic)
end sub
sub RememberVodPageCache(key as Dynamic, now as Integer)
end sub
function Api_LicenseGone(err as Dynamic) as Boolean
    return false
end function
function GRID_COLS() as Integer
    return 5
end function
function Tern(flag as Boolean,yes as Dynamic,no as Dynamic) as Dynamic
    if flag then return yes
    return no
end function
