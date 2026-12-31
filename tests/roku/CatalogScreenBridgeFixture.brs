function MakePageOwner(component as String) as Dynamic
    if component <> "CatalogScreen" then return invalid
    m.serial++
    owner={id:m.serial.ToStr(),parent:m,request:invalid,requestState:"idle",transportTask:invalid,providerContext:"provider",watchScope:invalid,requests:[],fixtureTask:FixtureTask(m.serial.ToStr()+"-transport"),observed:[],detached:[],denied:"",rawResp:"",error:"",CallFunc:PageOwnerCall,GetParent:OwnerParent,IsSameNode:FixtureSameTask,ObserveField:FixtureObserve,UnobserveField:FixtureDetach,ConfigureCatalogPageRequest:ConfigureCatalogPageRequest,GetCatalogPageRequest:GetCatalogPageRequest,StartCatalogPageRequest:StartCatalogPageRequest,RetireCatalogPageRequest:RetireCatalogPageRequest,TakeCatalogPageTransport:TakeCatalogPageTransport,CatalogPageContextCurrent:CatalogPageContextCurrent,CurrentPortalCatalogContext:CurrentPortalCatalogContext,CurrentWatchScope:CurrentWatchScope,Api_OpTask:Api_OpTask,OnCatalogPageTransportResponse:OnCatalogPageTransportResponse,OnCatalogPageTransportError:OnCatalogPageTransportError}
    owner.top=owner
    m.children.Push(owner)
    return owner
end function
function PageOwnerCall(name as String,ticket=invalid as Dynamic) as Dynamic
    if name="ConfigureCatalogPageRequest" then return m.ConfigureCatalogPageRequest(ticket)
    if name="GetCatalogPageRequest" then return m.GetCatalogPageRequest()
    if name="StartCatalogPageRequest" then return m.StartCatalogPageRequest()
    if name="RetireCatalogPageRequest"
        if m.rejectRetirement=true then return false
        return m.RetireCatalogPageRequest(ticket)
    end if
    return invalid
end function
function OwnerParent() as Object
    return m.parent
end function
sub RemoveOwner(owner as Object)
    m.removed++
    owner.parent=invalid
end sub
function IsVodSection(section as String) as Boolean
    return section="vod"
end function
function IsHomeShelf(kind as String) as Boolean
    return false
end function
function CurrentVodPageCacheKey() as Dynamic
    return invalid
end function
sub FinishVodPageFailure(detail as Dynamic)
    m.failure=detail : m.vodLoadingMore=false
end sub
sub PreparePageHome()
    m.top={id:"home",serial:0,children:[],removed:0,CreateChild:MakePageOwner,RemoveChild:RemoveOwner,IsSameNode:FixtureSameTask}
    m.providerContext="provider" : m.watchScope=invalid
    m.vodPageRequestOwner=invalid : m.vodPageRetirementPending=invalid
    m.vodPageRequestGeneration=0 : m.NAV=[{id:"vod",vodCol:76177},{id:"vod",vodCol:76178}]
    m.categories=[{tag:"Drama"},{tag:"Comedia"}] : m.navIdx=0 : m.catIdx=0
    m.vodLoadingMore=false : m.failure=""
    m.itemTask=FixtureTask("live-unrelated")
end sub
sub Main()
    m.failures=0
    PreparePageHome()
    LoadVodPage(1)
    owner=m.vodPageRequestOwner : raw=owner.transportTask
    check_value("Home creates an independent page owner without stealing other item Task",true,owner.requests.Count()=1 and raw<>invalid and m.itemTask.id="live-unrelated")
    LoadVodPage(1)
    check_value("Identical active page coalesces without new node",true,m.vodPageRequestOwner.IsSameNode(owner) and m.top.children.Count()=1)
    owner.OnCatalogPageTransportResponse(Reply(raw,"admitted"))
    ticket=TakeVodPageOwner(Reply(owner,owner.rawResp))
    check_value("Only exact page/column/category gives Home a ticket",true,ticket<>invalid and ticket.page=1 and ticket.columnId=76177 and m.top.removed=1)
    check_value("Duplicate notice cannot consume page",invalid,TakeVodPageOwner(Reply(owner,"duplicate")))
    PreparePageHome()
    LoadVodPage(1)
    old=m.vodPageRequestOwner : raw=old.transportTask
    RetireVodPageOwner()
    check_value("Retirement STOP precedes detach",true,old.transportTask=invalid and raw.control="STOP" and m.top.removed=1)
    m.navIdx=1
    LoadVodPage(2)
    successor=m.vodPageRequestOwner
    old.OnCatalogPageTransportResponse(Reply(raw,"late"))
    check_value("Different column same nav id has different immutable owner",true,successor.request.columnId=76178 and old.rawResp="" and TakeVodPageOwner(Reply(old,"late"))=invalid and m.vodPageRequestOwner.IsSameNode(successor))
    m.providerContext="replacement"
    check_value("Direct provider change blocks delivery before parsing despite missing cache key",true,TakeVodPageOwner(Reply(successor,"wrong"))=invalid and m.failure="context_changed")
    PreparePageHome()
    LoadVodPage(1)
    owner=m.vodPageRequestOwner
    m.catIdx=1
    check_value("Category change invalidates ticket even without cache identity",true,TakeVodPageOwner(Reply(owner,"wrong"))=invalid and m.failure="context_changed")
    PreparePageHome()
    LoadVodPage(1)
    old=m.vodPageRequestOwner : old.rejectRetirement=true
    RetireVodPageOwner()
    check_value("Unconfirmed retirement retains hidden child",true,m.vodPageRetirementPending.IsSameNode(old) and m.top.removed=0)
    LoadVodPage(2)
    check_value("Unconfirmed retirement blocks new raw Task",true,m.vodPageRequestOwner=invalid and m.top.children.Count()=1)
    old.rejectRetirement=false
    LoadVodPage(2)
    check_value("Confirmed retry allows new independent page",true,m.vodPageRetirementPending=invalid and m.vodPageRequestOwner.request.page=2 and old.fixtureTask.control="STOP")
    print "FAILURES=";m.failures
end sub
