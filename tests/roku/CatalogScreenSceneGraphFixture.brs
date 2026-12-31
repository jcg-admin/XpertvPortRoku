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
    if IncludeWireCases()
        CheckCatalogWire()
        CheckCatalogPageProbe()
        CheckOwnedBoxedPageContract()
    end if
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
    m.gridState="error" : m.fixtureErrorDetail=detail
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

function TransportTicketMatchesSnapshot(wire as Dynamic, bound as Dynamic) as Boolean
    return wire <> invalid and bound <> invalid and wire.sectionId=bound.sectionId and wire.columnId=bound.columnId and wire.tag=bound.tag and wire.page=bound.page and wire.scope=bound.scope and wire.catalogContext=bound.catalogContext and wire.cacheKey=bound.cacheKey and wire.generation=bound.generation and wire.navIndex=invalid and wire.categoryIndex=invalid
end function

sub CheckCatalogWire()
    m.top.fixtureCatalogContext=FormatJson(["provider","49920"])
    m.top.fixtureCatalogScope=""
    PrepareSceneCatalog(0,"deferred")
    LoadVodPage(1)
    owner=m.vodPageRequestOwner
    transport=owner.CallFunc("GetTransportForFixture")
    snapshot=owner.CallFunc("GetCatalogPageRequest")
    homeSnapshot=CurrentVodPageTicket()
    initial=CurrentVodPageIdentity(1)
    check_value("CallFunc returns precise scalar ticket and generation",true,VodPageIdentityMatches(homeSnapshot,1) and TransportTicketMatchesSnapshot(snapshot,homeSnapshot) and snapshot.generation=m.vodPageRequestGeneration)
    check_value("CallFunc preserves exact column page tag types",true,Type(snapshot.columnId)=Type(initial.columnId) and Type(snapshot.page)=Type(initial.page) and Type(snapshot.tag)=Type(initial.tag))
    copy=owner.CallFunc("GetCatalogPageRequest")
    copy.tag="modified"
    check_value("Caller mutation never changes owner's immutable ticket",true,owner.CallFunc("GetCatalogPageRequest").tag="deferred")
    m.pendingVodPage=invalid
    transport.rawResp=FormatJson({assetList:[{contentId:"stable"}],totalSize:1})
    check_value("Delayed response under intact ticket uses captured page despite temporary cursor",true,m.items.Count()=1 and m.items[0].contentId="stable" and m.vodPage=1 and m.pendingVodPage=1 and m.vodPageRequestOwner=invalid)
    check_value("Caller snapshot remains usable after owner retires and detaches",true,snapshot.generation=m.vodPageRequestGeneration and TransportTicketMatchesSnapshot(snapshot,homeSnapshot) and VodPageIdentityMatches(homeSnapshot,1))
    check_value("Retired getter returns invalid, saved ticket remains intact",true,owner.CallFunc("GetCatalogPageRequest")=invalid and snapshot.tag="deferred")

    PrepareSceneCatalog(1,"deferred")
    LoadVodPage(1)
    owner=m.vodPageRequestOwner
    transport=owner.CallFunc("GetTransportForFixture")
    m.top.fixtureCatalogContext="next-provider"
    transport.rawResp=FormatJson({assetList:[{contentId:"foreign"}],totalSize:1})
    check_value("Changed technical context between dispatch and response cannot publish",true,m.items.Count()=0 and m.fixtureErrorDetail="context_changed" and m.vodPageRequestOwner=invalid)
    check_value("Compact context failure includes child terminal and evaluated mismatch",true,Instr(1,m.vodPageProbeFailure,"E:I1")>0 and Instr(1,m.vodPageProbeFailure,"K-")>0 and Instr(1,m.vodPageProbeFailure,"O+")=0)

    PrepareSceneCatalog(2,"deferred")
    m.top.fixtureCatalogScope="v1:"+String(64,"b")
    LoadVodPage(1)
    owner=m.vodPageRequestOwner
    snapshot=owner.CallFunc("GetCatalogPageRequest")
    check_value("Verified scope and exact cache key survive CallFunc",true,snapshot.scope=m.top.fixtureCatalogScope and snapshot.cacheKey=CurrentVodPageCacheKey() and snapshot.cacheKey<>invalid)
    transport=owner.CallFunc("GetTransportForFixture")
    m.top.fixtureCatalogScope="v1:"+String(64,"c")
    transport.rawResp=FormatJson({assetList:[{contentId:"foreign"}],totalSize:1})
    check_value("Changed verified scope retires without publishing",true,m.items.Count()=0 and m.fixtureErrorDetail="context_changed" and m.vodPageRequestOwner=invalid)
    PrepareSceneCatalog(3,"deferred")
    LoadVodPage(1)
    owner=m.vodPageRequestOwner
    transport=owner.CallFunc("GetTransportForFixture")
    m.top.fixtureCatalogScope="none"
    transport.rawResp=FormatJson({assetList:[{contentId:"removed"}],totalSize:1})
    check_value("Scope retirement fails closed without preserving obsolete rows",true,m.items.Count()=0 and m.fixtureErrorDetail="context_changed" and m.vodPageRequestOwner=invalid)
    m.top.fixtureCatalogContext="" : m.top.fixtureCatalogScope=""
end sub

sub CheckCatalogPageProbe()
    for each sample in [{page:invalid,kind:"_",argument:"N?"},{page:1&,kind:"L1"},{page:"https://SECRET.example/token",kind:"S?"},{page:"12345678901234567890",kind:"S?"}]
        PrepareSceneCatalog(0,"deferred")
        LoadVodPage(1)
        owner=m.vodPageRequestOwner
        task=owner.CallFunc("GetTransportForFixture")
        check_value("Probe child observes configure and stored integer page",true,owner.probeConfigure=10001 and owner.probeStored=10001)
        if sample.page=invalid
            m.vodPageRequestBinding.ticket.Delete("page")
        else
            m.vodPageRequestBinding.ticket.page=sample.page
        end if
        task.rawResp=FormatJson({assetList:[{contentId:"SECRET-ROW"}],totalSize:1})
        trace=m.vodPageProbeFailure
        argument=sample.kind
        if sample.argument<>invalid then argument=sample.argument
        check_value("Probe identifies first divergent boundary without admitting malformed page",true,m.fixtureErrorDetail="context_changed" and m.vodPageIdentityMismatch="identity_page-type" and m.items.Count()=0 and trace="L:I1 i:I1 C:I1 W:I1 F:I1 B:I1 A:I1 G:"+sample.kind+" g:"+sample.kind+" E:I1 T:"+sample.kind+" M:"+argument)
        check_value("Probe strips payload and private values",true,Instr(1,trace,"SECRET")=0 and Instr(1,trace,"123456")=0 and Len(trace)<100)
    end for
    PrepareSceneCatalog(1,"deferred")
    LoadVodPage(1)
    owner=m.vodPageRequestOwner
    task=owner.CallFunc("GetTransportForFixture")
    task.rawResp=FormatJson({assetList:[{contentId:"fresh"}],totalSize:1})
    check_value("Fresh owner cannot inherit failed diagnostics",true,m.vodPageProbeFailure=invalid and m.items.Count()=1 and m.items[0].contentId="fresh")
    check_value("Probe bounds numeric values and never renders textual data",true,CatalogPageProbeText(CatalogPageProbeCode(2147483648&))="L?" and CatalogPageProbeText(CatalogPageProbeCode("123"))="S?" and CatalogPageProbeText(CatalogPageProbeCode({token:"SECRET"}))="O?")
    check_value("Probe summary cannot reproduce arbitrary fields", "L:-",CatalogPageProbeSummary({load:"SECRET",unknown:"SECRET"},true))
    check_value("Compact probe exposes evaluated failing flags only","E:I1 O- G-",CatalogPageProbeSummary({childTerminal:10001,owner:false,bindingOwner:true,generation:false,context:"SECRET"},true))
    check_value("Complete probe retains true and false evaluated flags","E:I1 O- V+ G-",CatalogPageProbeSummary({childTerminal:10001,owner:false,bindingOwner:true,generation:false,context:"SECRET"}))
end sub

function BoxCatalogInteger(value as Object) as Object
    return value
end function

sub CheckOwnedBoxedPageContract()
    PrepareSceneCatalog(0,"deferred")
    LoadVodPage(1)
    owner=m.vodPageRequestOwner
    task=owner.CallFunc("GetTransportForFixture")
    m.vodPageRequestBinding.ticket.page=BoxCatalogInteger(1)
    task.rawResp=FormatJson({assetList:[{contentId:"first"}],totalSize:1})
    check_value("Owned boxed Integer page admits first response",true,m.gridState="ready" and m.vodPage=1 and m.items.Count()=1 and m.items[0].contentId="first")
    PrepareSceneCatalog(1,"deferred")
    LoadVodPage(1)
    task=m.vodPageRequestOwner.CallFunc("GetTransportForFixture")
    task.rawResp=FormatJson({assetList:[{contentId:"first"}],totalSize:2})
    LoadVodPage(2)
    task=m.vodPageRequestOwner.CallFunc("GetTransportForFixture")
    m.vodPageRequestBinding.ticket.page=BoxCatalogInteger(2)
    task.rawResp=FormatJson({assetList:[{contentId:"second"}],totalSize:2})
    check_value("Owned boxed Integer page preserves pagination",true,m.gridState="ready" and m.vodPage=2 and m.items.Count()=2 and m.items[1].contentId="second")
    PrepareSceneCatalog(2,"deferred")
    LoadVodPage(1)
    task=m.vodPageRequestOwner.CallFunc("GetTransportForFixture")
    task.error="timeout_20s"
    LoadVodPage(1)
    task=m.vodPageRequestOwner.CallFunc("GetTransportForFixture")
    m.vodPageRequestBinding.ticket.page=BoxCatalogInteger(1)
    task.rawResp=FormatJson({assetList:[{contentId:"retry"}],totalSize:1})
    check_value("Retry admits same owned boxed Integer page",true,m.gridState="ready" and m.vodPage=1 and m.items.Count()=1 and m.items[0].contentId="retry")

    ' Configure del propietario SceneGraph conserva las mismas restricciones.
    ticket=CurrentVodPageIdentity(1)
    ticket.generation=1
    ticket.page=BoxCatalogInteger(1)
    child=m.top.CreateChild("CatalogScreen")
    accepted=child.CallFunc("ConfigureCatalogPageRequest",ticket)
    check_value("Child configure accepts the documented Integer wrapper",true,accepted=true)
    child.CallFunc("RetireCatalogPageRequest")
    m.top.RemoveChild(child)
    for each value in [0,-1,1&,1!,1#,"1",true,invalid]
        child=m.top.CreateChild("CatalogScreen")
        ticket.page=value
        accepted=child.CallFunc("ConfigureCatalogPageRequest",ticket)
        check_value("Child configure rejects nonpositive or unrelated page "+Type(value),false,accepted)
        child.CallFunc("RetireCatalogPageRequest")
        m.top.RemoveChild(child)
    end for
end sub
