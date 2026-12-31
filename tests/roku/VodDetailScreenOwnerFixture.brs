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
function DetailTicket(contentId = "title" as String, kind = "1" as String) as Object
    return {contentId:contentId,itemType:kind,requestKey:"key",generation:1,scope:invalid,catalogContext:"provider"}
end function
sub PrepareDetail(denied = "" as String)
    m.top={rawResp:"",error:""}
    m.requests=[]
    m.providerContext="provider" : m.watchScope=invalid
    m.contextChecks=0 : m.changeAfterContextCheck=false
    m.fixtureTask=FixtureTask("transport",denied)
    init()
end sub
sub Main()
    m.failures=0
    PrepareDetail()
    ticket=DetailTicket()
    check_value("Technical provider admits a direct-access title",true,ConfigureDetailRequest(ticket))
    ticket.contentId="changed"
    reported=GetDetailRequest() : reported.contentId="changed again"
    check_value("Request snapshot retains original identity",true,GetDetailRequest().contentId="title")
    check_value("Configured owner rejects replacement",false,ConfigureDetailRequest(DetailTicket("replacement","0")))
    check_value("Exact title starts one itemData task",true,StartDetailRequest() and m.requests.Count()=1 and m.requests[0].op="itemData" and m.requests[0].args.contentId="title" and m.requests[0].args.itemType="1")
    check_value("Repeated start cannot allocate",false,StartDetailRequest())
    OnDetailTransportResponse(Reply(FixtureTask("foreign"),"foreign"))
    check_value("Foreign sender cannot publish",true,m.top.rawResp="" and m.transportTask<>invalid)
    transport=m.transportTask
    OnDetailTransportResponse(Reply(transport,"owned"))
    check_value("Terminal publishes after synchronous transport retirement",true,m.top.rawResp="owned" and m.transportTask=invalid and transport.control="STOP" and transport.detached.Count()=2)
    OnDetailTransportError(Reply(transport,"late"))
    check_value("Competing terminal event is ignored",true,m.top.error="" and m.top.rawResp="owned")
    PrepareDetail()
    ConfigureDetailRequest(DetailTicket("season","0"))
    StartDetailRequest()
    transport=m.transportTask
    check_value("Season selects its exact ID and series type",true,m.requests[0].args.contentId="season" and m.requests[0].args.itemType="0")
    check_value("Close revokes task before detach",true,RetireDetailRequest() and m.transportTask=invalid and transport.control="STOP" and GetDetailRequest()=invalid)
    OnDetailTransportResponse(Reply(transport,"late"))
    check_value("Retired season cannot publish",true,m.top.rawResp="" and m.top.error="")
    PrepareDetail("error")
    ConfigureDetailRequest(DetailTicket())
    check_value("Failed observer registration stops before RUN",true,not StartDetailRequest() and m.fixtureTask.control="STOP" and m.fixtureTask.detached.Count()=2)
    PrepareDetail()
    ConfigureDetailRequest(DetailTicket())
    m.changeAfterContextCheck=true
    check_value("Provider change during observer setup stops before RUN",true,not StartDetailRequest() and m.fixtureTask.control="STOP")
    PrepareDetail()
    ConfigureDetailRequest(DetailTicket())
    StartDetailRequest()
    m.providerContext="other"
    OnDetailTransportResponse(Reply(m.fixtureTask,"foreign"))
    check_value("Changed technical provider cannot deliver content",true,m.top.rawResp="" and m.top.error="operation_unavailable")
    PrepareDetail()
    bad=DetailTicket() : bad.contentId="bad/id"
    check_value("Malformed identity never starts transport",false,ConfigureDetailRequest(bad))
    bad=DetailTicket() : bad.itemType={}
    check_value("Malformed request type never starts transport",false,ConfigureDetailRequest(bad))
    PrepareDetail()
    ConfigureDetailRequest(DetailTicket())
    m.providerContext="replacement"
    check_value("Retired provider cannot start",false,StartDetailRequest())
    m.providerContext="provider"
    check_value("Restored context cannot reanimate a refused owner",true,not StartDetailRequest() and m.requests.Count()=0)
    print "FAILURES=";m.failures
end sub
