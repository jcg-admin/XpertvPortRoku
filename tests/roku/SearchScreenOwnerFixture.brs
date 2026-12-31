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
function FixtureTicket(query = "movie" as String, page = 1 as Integer, generation = 1 as Integer) as Object
    return {query:query,page:page,generation:generation,scope:invalid,catalogContext:"provider"}
end function
sub PrepareOwner(denied = "" as String)
    m.top = {control:"",rawResp:"",error:""}
    m.requests = []
    m.providerContext = "provider"
    m.changeAfterContextCheck = false
    m.contextChecks = 0
    m.watchScope = invalid
    m.fixtureTask = FixtureTask("current",denied)
    init()
end sub
sub Main()
    m.failures = 0
    PrepareOwner()
    ticket = FixtureTicket("query",3,7)
    check_value("Direct provider scope admits a valid page ticket",true,ConfigureSearchRequest(ticket))
    ticket.query = "mutated"
    reported = GetSearchRequest()
    reported.page = 9
    check_value("Request snapshot remains immutable from both sides",true,GetSearchRequest().query="query" and GetSearchRequest().page=3 and GetSearchRequest().generation=7)
    check_value("A configured owner refuses replacement",false,ConfigureSearchRequest(FixtureTicket("other",1,8)))
    m.top.control = "RUN"
    OnSearchControl()
    OnSearchControl()
    check_value("One generation creates exactly one provider task",true,m.requests.Count()=1 and m.requests[0].args.value="query" and m.requests[0].args.page=3 and m.fixtureTask.control="RUN")
    check_value("Owner alone installs both transport observers",true,m.fixtureTask.observed.Count()=2 and m.fixtureTask.observed[0]="rawResp" and m.fixtureTask.observed[1]="error")
    OnSearchTransportResponse(Reply(FixtureTask("foreign"),"foreign"))
    check_value("Foreign task cannot publish into owner",true,m.top.rawResp="" and m.transportTask <> invalid)
    OnSearchTransportResponse(Reply(m.fixtureTask,"valid"))
    check_value("Owner retires transport before publishing result",true,m.transportTask=invalid and m.fixtureTask.detached.Count()=2 and m.top.rawResp="valid")
    OnSearchTransportError(Reply(m.fixtureTask,"late"))
    check_value("Late competing terminal event cannot overwrite output",true,m.top.error="" and m.top.rawResp="valid")
    OnSearchControl()
    check_value("Terminal owner cannot restart",1,m.requests.Count())

    PrepareOwner()
    ConfigureSearchRequest(FixtureTicket())
    m.top.control="RUN"
    OnSearchControl()
    m.top.control="STOP"
    OnSearchControl()
    OnSearchControl()
    OnSearchTransportResponse(Reply(m.fixtureTask,"late"))
    check_value("STOP revokes task and rejects queued data",true,m.transportTask=invalid and m.fixtureTask.control="STOP" and m.top.rawResp="" and m.fixtureTask.detached.Count()=2)

    PrepareOwner("error")
    ConfigureSearchRequest(FixtureTicket())
    m.top.control="RUN"
    OnSearchControl()
    check_value("Observer failure never starts provider task",true,m.fixtureTask.control="STOP" and m.fixtureTask.detached.Count()=2 and m.top.error="operation_unavailable" and m.transportTask=invalid)

    PrepareOwner()
    m.fixtureTask=invalid
    ConfigureSearchRequest(FixtureTicket())
    m.top.control="RUN"
    OnSearchControl()
    check_value("Transport allocation failure emits exactly one terminal error",true,m.top.error="operation_unavailable" and m.transportTask=invalid and m.requests.Count()=1)
    OnSearchControl()
    check_value("Allocation failure cannot restart this owner",1,m.requests.Count())

    PrepareOwner()
    invalidTicket=FixtureTicket()
    invalidTicket.catalogContext=invalid
    check_value("Missing provider context rejects configuration",false,ConfigureSearchRequest(invalidTicket))
    check_value("Invalid page rejects configuration",false,ConfigureSearchRequest(FixtureTicket("x",0,2)))
    check_value("Invalid generation rejects configuration",false,ConfigureSearchRequest(FixtureTicket("x",1,0)))
    m.top.control="RUN"
    OnSearchControl()
    check_value("Invalid ticket cannot start a provider request",0,m.requests.Count())
    PrepareOwner()
    ConfigureSearchRequest(FixtureTicket())
    m.providerContext = "different"
    m.top.control="RUN"
    OnSearchControl()
    check_value("Retired provider ticket cannot start a request",true,m.requests.Count()=0 and m.top.error="operation_unavailable")
    PrepareOwner()
    ConfigureSearchRequest(FixtureTicket())
    m.watchScope = "new-scope"
    m.top.control="RUN"
    OnSearchControl()
    check_value("Retired persistence ticket cannot start a request",true,m.requests.Count()=0 and m.top.error="operation_unavailable")
    PrepareOwner()
    ConfigureSearchRequest(FixtureTicket())
    m.top.control="RUN"
    OnSearchControl()
    m.providerContext="different"
    OnSearchTransportResponse(Reply(m.fixtureTask,"foreign data"))
    check_value("Changed provider never publishes old raw data",true,m.top.rawResp="" and m.top.error="operation_unavailable" and m.transportTask=invalid)
    PrepareOwner()
    ConfigureSearchRequest(FixtureTicket())
    m.changeAfterContextCheck = true
    m.top.control="RUN"
    OnSearchControl()
    check_value("Provider change during observer setup stops before RUN",true,m.top.error="operation_unavailable" and m.fixtureTask.control="STOP" and m.transportTask=invalid)
    PrepareOwner()
    boxedPage = CreateObject("roInt") : boxedPage.SetInt(3)
    boxedGeneration = CreateObject("roInt") : boxedGeneration.SetInt(7)
    ticket = FixtureTicket("query",3,7)
    ticket.page = boxedPage : ticket.generation = boxedGeneration
    check_value("Boxed search page and generation configure",true,ConfigureSearchRequest(ticket))
    m.top.control = "RUN"
    OnSearchControl()
    check_value("Owned boxed search page reaches transport",true,m.requests.Count()=1 and m.requests[0].args.page=3)
    for each value in [0,-1,1&,1!,1#,"1",true,invalid]
        PrepareOwner()
        ticket=FixtureTicket()
        ticket.page=value
        check_value("Unrelated or nonpositive search page rejected "+Type(value),false,ConfigureSearchRequest(ticket))
        PrepareOwner()
        ticket=FixtureTicket()
        ticket.generation=value
        check_value("Unrelated or nonpositive search generation rejected "+Type(value),false,ConfigureSearchRequest(ticket))
    end for
    print "FAILURES=";m.failures
end sub
