function FixtureSameTask(other as Object) as Boolean
    return m.id = other.id
end function
function FixtureObserve(field as String, callback as String) as Boolean
    m.observed.Push(field)
    return field <> m.denied
end function
sub FixtureDetach(field as String)
    m.detached.Push(field)
end sub
function FixtureTask(id as String, denied = "" as String) as Object
    return {id:id,denied:denied,observed:[],detached:[],control:"",IsSameNode:FixtureSameTask,ObserveField:FixtureObserve,UnobserveField:FixtureDetach}
end function
function EventSender() as Dynamic
    return m.sender
end function
function EventValue() as Dynamic
    return m.value
end function
function Reply(sender as Dynamic, value as String) as Object
    return {sender:sender,value:value,GetRoSGNode:EventSender,GetData:EventValue}
end function
function Api_OpTask(op as String, args as Object) as Dynamic
    m.requests.Push({op:op,args:args})
    return m.fixtureTask
end function
function CurrentPortalCatalogContext() as Dynamic
    if m.changeAfterContextCheck = true
        m.contextChecks++
        if m.contextChecks > 1 then return "changed during allocation"
    end if
    return m.providerContext
end function
function CurrentWatchScope() as Dynamic
    return m.watchScope
end function
function PageTicket(page=1 as Integer) as Object
    return {sectionId:"vod",columnId:76177,tag:"Drama",page:page,generation:1,scope:invalid,catalogContext:"provider",cacheKey:invalid}
end function
sub PreparePageOwner(denied="" as String)
    m.top={rawResp:"",error:""}
    m.requests=[] : m.providerContext="provider" : m.watchScope=invalid
    m.contextChecks=0 : m.changeAfterContextCheck=false
    m.fixtureTask=FixtureTask("transport",denied)
    init()
end sub
sub Main()
    m.failures=0
    PreparePageOwner()
    ticket=PageTicket(2)
    check_value("Direct provider supports pagination without local scope",true,ConfigureCatalogPageRequest(ticket))
    ticket.page=3
    copy=GetCatalogPageRequest() : copy.tag="changed"
    check_value("Ticket remains immutable",true,GetCatalogPageRequest().page=2 and GetCatalogPageRequest().tag="Drama")
    check_value("Configured ticket cannot be replaced",false,ConfigureCatalogPageRequest(PageTicket(3)))
    check_value("One owned filter request carries exact column/tag/page",true,StartCatalogPageRequest() and m.requests.Count()=1 and m.requests[0].op="filter" and m.requests[0].args.columnId=76177 and m.requests[0].args.tag="Drama" and m.requests[0].args.page=2)
    check_value("Repeat start cannot allocate duplicate",false,StartCatalogPageRequest())
    OnCatalogPageTransportResponse(Reply(FixtureTask("foreign"),"foreign"))
    check_value("Foreign transport cannot deliver",true,m.top.rawResp="" and m.transportTask<>invalid)
    task=m.transportTask
    OnCatalogPageTransportResponse(Reply(task,"owned"))
    check_value("Terminal detaches both observers before publishing without STOP",true,m.top.rawResp="owned" and m.transportTask=invalid and task.detached.Count()=2 and task.control="RUN")
    OnCatalogPageTransportError(Reply(task,"late"))
    check_value("Competing terminal cannot replace payload",true,m.top.error="" and m.top.rawResp="owned")
    PreparePageOwner()
    ConfigureCatalogPageRequest(PageTicket())
    StartCatalogPageRequest()
    task=m.transportTask
    check_value("Retirement stops active task synchronously",true,RetireCatalogPageRequest() and m.transportTask=invalid and task.control="STOP" and GetCatalogPageRequest()=invalid)
    OnCatalogPageTransportResponse(Reply(task,"late"))
    check_value("Retired page cannot publish",true,m.top.rawResp="")
    PreparePageOwner("error")
    ConfigureCatalogPageRequest(PageTicket())
    check_value("Observer failure cannot run the transport",true,not StartCatalogPageRequest() and m.fixtureTask.control="STOP" and m.fixtureTask.detached.Count()=2)
    PreparePageOwner()
    ConfigureCatalogPageRequest(PageTicket())
    m.changeAfterContextCheck=true
    check_value("Context transition during registration cannot dispatch",true,not StartCatalogPageRequest() and m.fixtureTask.control="STOP")
    PreparePageOwner()
    ConfigureCatalogPageRequest(PageTicket())
    StartCatalogPageRequest()
    m.providerContext="replacement"
    OnCatalogPageTransportResponse(Reply(m.fixtureTask,"foreign"))
    check_value("No local scope does not permit old provider payload",true,m.top.rawResp="" and m.top.error="operation_unavailable")
    PreparePageOwner()
    bad=PageTicket() : bad.page=0
    check_value("Invalid page rejected",false,ConfigureCatalogPageRequest(bad))
    bad=PageTicket() : bad.columnId={}
    check_value("Malformed column rejected",false,ConfigureCatalogPageRequest(bad))
    bad=PageTicket() : bad.tag={}
    check_value("Malformed category tag rejected",false,ConfigureCatalogPageRequest(bad))
    bad=PageTicket() : bad.cacheKey="foreign"
    check_value("No local scope cannot authorize cache key",false,ConfigureCatalogPageRequest(bad))
    PreparePageOwner()
    ConfigureCatalogPageRequest(PageTicket())
    m.providerContext="replacement"
    check_value("Changed provider rejects start",false,StartCatalogPageRequest())
    m.providerContext="provider"
    check_value("Rejected owner never revives",true,not StartCatalogPageRequest() and m.requests.Count()=0)
    print "FAILURES=";m.failures
end sub
