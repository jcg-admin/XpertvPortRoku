sub init()
    m.request = invalid
    m.requestState = "idle"
    m.transportTask = invalid
end sub

function ConfigureSearchRequest(ticket as Dynamic) as Boolean
    ' Un nodo corresponde a una página y generación, nunca a un trabajo sucesor.
    if m.requestState <> "idle" or m.request <> invalid then return false
    if Type(ticket) <> "roAssociativeArray" then return false
    if Type(ticket.query) <> "String" and Type(ticket.query) <> "roString" then return false
    page% = PositiveVodCatalogInteger(ticket.page)
    generation% = PositiveVodCatalogInteger(ticket.generation)
    if page% < 1 or generation% < 1 or ticket.catalogContext = invalid then return false
    m.request = {query:ticket.query,page:page%,scope:ticket.scope,catalogContext:ticket.catalogContext,generation:generation%}
    return true
end function

function GetSearchRequest() as Dynamic
    if m.request = invalid then return invalid
    ' No entregar el objeto mutable que conserva el dueño de transporte.
    return {query:m.request.query,page:m.request.page,scope:m.request.scope,catalogContext:m.request.catalogContext,generation:m.request.generation}
end function

sub OnSearchControl()
    if m.top.control = "STOP"
        RetireSearchTransport()
    else if m.top.control = "RUN"
        StartSearchTransport()
    end if
end sub

function SearchTransportContextCurrent() as Boolean
    if m.request = invalid then return false
    return m.request.catalogContext = CurrentPortalCatalogContext() and m.request.scope = CurrentWatchScope()
end function

sub StartSearchTransport()
    if m.requestState <> "idle" or m.request = invalid then return
    m.requestState = "running"
    if not SearchTransportContextCurrent()
        print "XPR_SEARCH_TRACE " + FormatJson({stage:"transport",result:"context_changed"})
        m.requestState = "finished"
        m.top.error = "operation_unavailable"
        return
    end if
    task = Api_OpTask("search", {value:m.request.query,page:m.request.page})
    if task = invalid
        print "XPR_SEARCH_TRACE " + FormatJson({stage:"transport",result:"task_unavailable"})
        m.requestState = "finished"
        m.top.error = "operation_unavailable"
        return
    end if
    m.transportTask = task
    responseObserved = task.ObserveField("rawResp","OnSearchTransportResponse")
    errorObserved = task.ObserveField("error","OnSearchTransportError")
    if responseObserved <> true or errorObserved <> true
        print "XPR_SEARCH_TRACE " + FormatJson({stage:"transport",result:"observer_failed"})
        RetireSearchTransport()
        m.top.error = "operation_unavailable"
        return
    end if
    if not SearchTransportContextCurrent()
        print "XPR_SEARCH_TRACE " + FormatJson({stage:"transport",result:"context_changed"})
        RetireSearchTransport()
        m.top.error = "operation_unavailable"
        return
    end if
    print "XPR_SEARCH_TRACE " + FormatJson({stage:"transport",result:"started"})
    task.control = "RUN"
end sub

function RetireSearchRequest(completed = false as Boolean) as Boolean
    ' CallFunc sincrónico: STOP y revocación preceden al retiro del componente.
    if completed and m.requestState = "finished" and m.transportTask = invalid
        m.requestState = "retired"
        return true
    end if
    RetireSearchTransport()
    return m.transportTask = invalid and m.requestState = "retired"
end function

sub RetireSearchTransport()
    task = m.transportTask
    m.transportTask = invalid
    m.requestState = "retired"
    if task = invalid then return
    task.UnobserveField("rawResp")
    task.UnobserveField("error")
    task.control = "STOP"
end sub

function TakeSearchTransport(event as Object) as Boolean
    if m.requestState <> "running" or m.transportTask = invalid then return false
    sender = event.GetRoSGNode()
    if sender = invalid or not m.transportTask.IsSameNode(sender) then return false
    ' Retirar la identidad antes de publicar. El Home ya no posee ese Task.
    m.transportTask = invalid
    m.requestState = "finished"
    sender.UnobserveField("rawResp")
    sender.UnobserveField("error")
    return true
end function

sub OnSearchTransportResponse(event as Object)
    if not TakeSearchTransport(event) then return
    if SearchTransportContextCurrent()
        print "XPR_SEARCH_TRACE " + FormatJson({stage:"transport",result:"response"})
        m.top.rawResp = event.GetData()
    else
        print "XPR_SEARCH_TRACE " + FormatJson({stage:"transport",result:"context_changed"})
        m.top.error = "operation_unavailable"
    end if
end sub

sub OnSearchTransportError(event as Object)
    if not TakeSearchTransport(event) then return
    if SearchTransportContextCurrent()
        print "XPR_SEARCH_TRACE " + FormatJson({stage:"transport",result:"error"})
        m.top.error = event.GetData()
    else
        print "XPR_SEARCH_TRACE " + FormatJson({stage:"transport",result:"context_changed"})
        m.top.error = "operation_unavailable"
    end if
end sub
