sub init()
    m.request = invalid
    m.requestState = "idle"
    m.transportTask = invalid
end sub

function ConfigureDetailRequest(ticket as Dynamic) as Boolean
    if m.requestState <> "idle" or m.request <> invalid or Type(ticket) <> "roAssociativeArray" then return false
    if not WatchContextId(ticket.contentId) then return false
    if Type(ticket.itemType) <> "String" and Type(ticket.itemType) <> "roString" then return false
    if ticket.itemType <> "0" and ticket.itemType <> "1" then return false
    if Type(ticket.generation) <> "Integer" and Type(ticket.generation) <> "roInt" then return false
    if ticket.generation < 1 then return false
    if Type(ticket.catalogContext) <> "String" and Type(ticket.catalogContext) <> "roString" then return false
    if ticket.catalogContext = "" then return false
    if ticket.scope <> invalid and not IsWatchScope(ticket.scope) then return false
    if ticket.requestKey <> invalid
        if Type(ticket.requestKey) <> "String" and Type(ticket.requestKey) <> "roString" then return false
    end if
    m.request = {contentId:ticket.contentId,itemType:ticket.itemType,scope:ticket.scope,catalogContext:ticket.catalogContext,generation:ticket.generation,requestKey:ticket.requestKey}
    return true
end function

function GetDetailRequest() as Dynamic
    if m.request = invalid or m.requestState = "retired" then return invalid
    ticket = {}
    ticket.Append(m.request)
    return ticket
end function

function DetailContextCurrent() as Boolean
    if m.request = invalid then return false
    return m.request.catalogContext = CurrentPortalCatalogContext() and m.request.scope = CurrentWatchScope()
end function

function StartDetailRequest() as Boolean
    if m.requestState <> "idle" or m.request = invalid then return false
    if not DetailContextCurrent()
        RetireDetailRequest()
        return false
    end if
    m.requestState = "running"
    task = Api_OpTask("itemData",{contentId:m.request.contentId,itemType:m.request.itemType})
    if task = invalid
        m.requestState = "finished"
        return false
    end if
    m.transportTask = task
    responseObserved = task.ObserveField("rawResp","OnDetailTransportResponse")
    errorObserved = task.ObserveField("error","OnDetailTransportError")
    if responseObserved <> true or errorObserved <> true or not DetailContextCurrent()
        RetireDetailRequest()
        return false
    end if
    task.control = "RUN"
    return true
end function

function RetireDetailRequest() as Boolean
    task = m.transportTask
    m.transportTask = invalid
    m.requestState = "retired"
    m.request = invalid
    if task <> invalid
        task.UnobserveField("rawResp")
        task.UnobserveField("error")
        task.control = "STOP"
    end if
    return true
end function

function TakeDetailTransport(event as Object) as Boolean
    if m.requestState <> "running" or m.transportTask = invalid then return false
    sender = event.GetRoSGNode()
    if sender = invalid or not sender.IsSameNode(m.transportTask) then return false
    ' La identidad del transporte se revoca antes de avisar a Home.
    m.transportTask = invalid
    m.requestState = "finished"
    sender.UnobserveField("rawResp")
    sender.UnobserveField("error")
    sender.control = "STOP"
    return true
end function

sub OnDetailTransportResponse(event as Object)
    if not TakeDetailTransport(event) then return
    if DetailContextCurrent()
        m.top.rawResp = event.GetData()
    else
        m.top.error = "operation_unavailable"
    end if
end sub

sub OnDetailTransportError(event as Object)
    if not TakeDetailTransport(event) then return
    if DetailContextCurrent()
        m.top.error = event.GetData()
    else
        m.top.error = "operation_unavailable"
    end if
end sub
