function MakeSearchOwner(component as String) as Dynamic
    if component <> "SearchRequestOwner" then return invalid
    m.serial++
    owner = {id:m.serial.ToStr(),parent:m,request:invalid,requestState:"idle",transportTask:invalid,providerContext:"provider",watchScope:invalid,requests:[],fixtureTask:FixtureTask(m.serial.ToStr()+"-transport"),observed:[],detached:[],denied:"",control:"",rawResp:"",error:"",CallFunc:OwnerCall,GetParent:OwnerParent,IsSameNode:FixtureSameTask,ObserveField:FixtureObserve,UnobserveField:FixtureDetach,ConfigureSearchRequest:ConfigureSearchRequest,GetSearchRequest:GetSearchRequest,OnSearchControl:OnSearchControl,StartSearchTransport:StartSearchTransport,RetireSearchTransport:RetireSearchTransport,RetireSearchRequest:RetireSearchRequest,TakeSearchTransport:TakeSearchTransport,SearchTransportContextCurrent:SearchTransportContextCurrent,CurrentPortalCatalogContext:CurrentPortalCatalogContext,CurrentWatchScope:CurrentWatchScope,Api_OpTask:Api_OpTask,OnSearchTransportResponse:OnSearchTransportResponse,OnSearchTransportError:OnSearchTransportError}
    owner.top = owner
    m.children.Push(owner)
    return owner
end function
function OwnerCall(name as String, ticket = invalid as Dynamic) as Dynamic
    if name = "ConfigureSearchRequest" then return m.ConfigureSearchRequest(ticket)
    if name = "RetireSearchRequest"
        if m.rejectRetirement = true then return false
        return m.RetireSearchRequest(ticket)
    end if
    return invalid
end function
function OwnerParent() as Object
    return m.parent
end function
sub RemoveOwner(owner as Object)
    m.removed++
    owner.parent = invalid
end sub
function SearchViewContextChanged() as Boolean
    return m.changed
end function
sub ClearRetiredSearchView()
    m.clearCount++
    RetireSearchTask()
end sub
sub FinishSearchPageFailure(page as Integer, detail as Dynamic)
    m.failure = detail
end sub
sub RenderHeader()
end sub
sub PrepareHome()
    m.top = {id:"home",serial:0,children:[],removed:0,CreateChild:MakeSearchOwner,RemoveChild:RemoveOwner,IsSameNode:FixtureSameTask}
    m.searchGeneration = 0
    m.searchRetirementPending = invalid
    m.searchViewScopeBound = true
    m.searchViewScope = invalid
    m.searchViewCatalogContext = "provider"
    m.searchQuery = "movie"
    m.NAV = [{id:"search"}]
    m.navIdx = 0
    m.changed = false
    m.clearCount = 0
    m.failure = ""
    m.searchTask = invalid
    m.searchPartialPageAdvanced = false
end sub
sub Main()
    m.failures=0
    PrepareHome()
    LoadSearchPage(1)
    owner = m.searchTask
    check_value("Home creates a SceneGraph owner, not a provider task",true,owner<>invalid and m.top.children.Count()=1 and owner.transportTask=invalid and owner.control="RUN" and owner.observed.Count()=2)
    check_value("Owner receives explicit page, context and generation",true,owner.request.query="movie" and owner.request.page=1 and owner.request.generation=1 and owner.request.catalogContext="provider")
    owner.OnSearchControl()
    check_value("Owner starts its internal transport after Home observes",true,owner.transportTask<>invalid and owner.requests.Count()=1 and owner.observed.Count()=2)
    raw=owner.transportTask
    owner.OnSearchTransportResponse(Reply(raw,"admission payload"))
    check_value("Transport terminal result is delivered through owner node",true,owner.rawResp="admission payload" and owner.transportTask=invalid)
    check_value("Home consumes only the owned node event",true,TakeOwnedSearchTask(Reply(owner,owner.rawResp)) and m.searchTask=invalid and m.top.removed=1 and owner.detached.Count()=2)
    check_value("Duplicate outer event cannot consume Home twice",false,TakeOwnedSearchTask(Reply(owner,owner.rawResp)))

    PrepareHome()
    LoadSearchPage(1)
    old=m.searchTask
    old.OnSearchControl()
    previous=old.transportTask
    RetireSearchTask()
    check_value("Home retirement stops transport before detaching child",true,old.transportTask=invalid and previous.control="STOP" and m.top.removed=1)
    LoadSearchPage(2)
    successor=m.searchTask
    successor.OnSearchControl()
    check_value("Successor owns a new generation and an independent task",true,successor.request.generation=2 and successor.request.page=2 and previous.control="STOP" and successor.transportTask.control="RUN")
    old.OnSearchTransportResponse(Reply(previous,"late"))
    check_value("Retired owner and stale event cannot consume successor",true,old.rawResp="" and not TakeOwnedSearchTask(Reply(old,"late")) and m.searchTask.IsSameNode(successor))
    m.changed=true
    check_value("Provider transition revokes current outer owner before parsing",true,not TakeOwnedSearchTask(Reply(successor,"stale context")) and m.searchTask=invalid and m.clearCount=1 and m.top.removed=2)
    check_value("Provider transition stops only its owned transport",true,successor.fixtureTask.control="STOP" and successor.transportTask=invalid)
    PrepareHome()
    LoadSearchPage(1)
    pending=m.searchTask
    pending.OnSearchControl()
    pending.rejectRetirement=true
    RetireSearchTask()
    check_value("Unconfirmed retirement preserves one hidden child",true,m.searchTask=invalid and m.searchRetirementPending.IsSameNode(pending) and m.top.removed=0)
    LoadSearchPage(2)
    check_value("Unconfirmed child blocks allocation of another owner",true,m.searchTask=invalid and m.top.children.Count()=1 and m.failure="operation_unavailable")
    pending.rejectRetirement=false
    LoadSearchPage(2)
    check_value("Confirmed retry removes prior owner before allocating next",true,m.searchRetirementPending=invalid and m.top.removed=1 and m.searchTask<>invalid and m.searchTask.request.page=2 and pending.fixtureTask.control="STOP")
    print "FAILURES=";m.failures
end sub
