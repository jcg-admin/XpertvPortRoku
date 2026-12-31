sub init()
    m.request = invalid
    m.requestState = "idle"
    m.transportTask = invalid
end sub

function ConfigureCatalogPageRequest(ticket as Dynamic) as Boolean
    if m.requestState <> "idle" or m.request <> invalid or Type(ticket) <> "roAssociativeArray" then return false
    m.top.probeConfigure = CatalogPageProbeCode(ticket.page,ticket.DoesExist("page"))
    if Type(ticket.sectionId) <> "String" and Type(ticket.sectionId) <> "roString" then return false
    if ticket.sectionId <> "vod" and ticket.sectionId <> "anime" and ticket.sectionId <> "home" then return false
    if Type(ticket.columnId) <> "Integer" and Type(ticket.columnId) <> "roInt" then return false
    if Type(ticket.page) <> "Integer" and Type(ticket.page) <> "roInt" then return false
    if Type(ticket.generation) <> "Integer" and Type(ticket.generation) <> "roInt" then return false
    if ticket.columnId < 1 or ticket.page < 1 or ticket.generation < 1 then return false
    if Type(ticket.tag) <> "String" and Type(ticket.tag) <> "roString" then return false
    if Len(ticket.tag) > 128 then return false
    if Type(ticket.catalogContext) <> "String" and Type(ticket.catalogContext) <> "roString" then return false
    if ticket.catalogContext = "" then return false
    if ticket.scope <> invalid and not IsWatchScope(ticket.scope) then return false
    if ticket.cacheKey <> invalid
        if Type(ticket.cacheKey) <> "String" and Type(ticket.cacheKey) <> "roString" then return false
        if not IsWatchScope(ticket.scope) then return false
    end if
    m.request = {sectionId:ticket.sectionId,columnId:ticket.columnId,tag:ticket.tag,page:ticket.page,scope:ticket.scope,catalogContext:ticket.catalogContext,generation:ticket.generation,cacheKey:ticket.cacheKey}
    m.top.probeStored = CatalogPageProbeCode(m.request.page,m.request.DoesExist("page"))
    return true
end function

function GetCatalogPageRequest() as Dynamic
    if m.request = invalid or m.requestState = "retired" then return invalid
    ticket = {}
    ticket.Append(m.request)
    return ticket
end function

function CatalogPageContextCurrent() as Boolean
    if m.request = invalid then return false
    return m.request.catalogContext = CurrentPortalCatalogContext() and m.request.scope = CurrentWatchScope()
end function

function StartCatalogPageRequest() as Boolean
    if m.requestState <> "idle" or m.request = invalid then return false
    if not CatalogPageContextCurrent()
        RetireCatalogPageRequest()
        return false
    end if
    m.requestState = "running"
    task = Api_OpTask("filter",{columnId:m.request.columnId,tag:m.request.tag,page:m.request.page})
    if task = invalid
        m.requestState = "finished"
        return false
    end if
    m.transportTask = task
    responseObserved = task.ObserveField("rawResp","OnCatalogPageTransportResponse")
    errorObserved = task.ObserveField("error","OnCatalogPageTransportError")
    if responseObserved <> true or errorObserved <> true or not CatalogPageContextCurrent()
        RetireCatalogPageRequest()
        return false
    end if
    task.control = "RUN"
    return true
end function

function RetireCatalogPageRequest(completed = false as Boolean) as Boolean
    if completed and m.requestState = "finished" and m.transportTask = invalid
        m.requestState = "retired"
        m.request = invalid
        return true
    end if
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

function TakeCatalogPageTransport(event as Object) as Boolean
    if m.requestState <> "running" or m.transportTask = invalid then return false
    sender = event.GetRoSGNode()
    if sender = invalid or not sender.IsSameNode(m.transportTask) then return false
    ' La identidad del transporte se revoca antes de avisar a Home.
    m.transportTask = invalid
    m.requestState = "finished"
    sender.UnobserveField("rawResp")
    sender.UnobserveField("error")
    return true
end function

sub OnCatalogPageTransportResponse(event as Object)
    if not TakeCatalogPageTransport(event) then return
    if m.request <> invalid then m.top.probeTerminal = CatalogPageProbeCode(m.request.page,m.request.DoesExist("page"))
    if CatalogPageContextCurrent()
        m.top.rawResp = event.GetData()
    else
        m.top.error = "operation_unavailable"
    end if
end sub

sub OnCatalogPageTransportError(event as Object)
    if not TakeCatalogPageTransport(event) then return
    if m.request <> invalid then m.top.probeTerminal = CatalogPageProbeCode(m.request.page,m.request.DoesExist("page"))
    if CatalogPageContextCurrent()
        m.top.error = event.GetData()
    else
        m.top.error = "operation_unavailable"
    end if
end sub
