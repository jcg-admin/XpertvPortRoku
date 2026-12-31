function CreateVodPageRequestOwner(ticket as Object) as Dynamic
    trace = m.vodPageProbe
    if trace <> invalid then trace.create = CatalogPageProbeCode(ticket.page,ticket.DoesExist("page"))
    if m.vodPageRetirementPending <> invalid
        ReleaseVodPageRequestOwner(m.vodPageRetirementPending)
        if m.vodPageRetirementPending <> invalid then return invalid
    end if
    if m.vodPageRequestGeneration = invalid then m.vodPageRequestGeneration = 0
    m.vodPageRequestGeneration++
    owner = m.top.CreateChild("CatalogScreen")
    if owner = invalid then return invalid
    owner.visible = false
    ticket.generation = m.vodPageRequestGeneration
    ' El transporte recibe sólo su contrato; los índices pertenecen a Home.
    transport = {sectionId:ticket.sectionId,columnId:ticket.columnId,tag:ticket.tag,page:ticket.page,scope:ticket.scope,catalogContext:ticket.catalogContext,generation:ticket.generation,cacheKey:ticket.cacheKey}
    if trace <> invalid then trace.wire = CatalogPageProbeCode(transport.page,transport.DoesExist("page"))
    configured = owner.CallFunc("ConfigureCatalogPageRequest",transport)
    if trace <> invalid
        trace.configure = owner.probeConfigure
        trace.stored = owner.probeStored
    end if
    if configured <> true
        m.top.RemoveChild(owner)
        return invalid
    end if
    return owner
end function

sub ReleaseVodPageRequestOwner(owner as Object, completed = false as Boolean)
    if owner.CallFunc("RetireCatalogPageRequest",completed) <> true
        m.vodPageRetirementPending = owner
        return
    end if
    parent = owner.GetParent()
    if parent <> invalid and m.top.IsSameNode(parent)
        m.top.RemoveChild(owner)
        parent = owner.GetParent()
        if parent <> invalid and m.top.IsSameNode(parent)
            m.vodPageRetirementPending = owner
            return
        end if
    end if
    if m.vodPageRetirementPending <> invalid and m.vodPageRetirementPending.IsSameNode(owner) then m.vodPageRetirementPending = invalid
end sub

function CurrentVodPageTicket() as Dynamic
    owner = m.vodPageRequestOwner
    bound = m.vodPageRequestBinding
    if owner = invalid or bound = invalid then return invalid
    trace = m.vodPageProbe
    ownerMatches = owner.IsSameNode(bound.owner)
    if trace <> invalid then trace.bindingOwner = ownerMatches
    if not ownerMatches then return invalid
    generationMismatch = bound.ticket.generation <> m.vodPageRequestGeneration
    if trace <> invalid then trace.generation = not generationMismatch
    if generationMismatch then return invalid
    if trace <> invalid
        if Type(bound.ticket) = "roAssociativeArray" then trace.getIn = CatalogPageProbeCode(bound.ticket.page,bound.ticket.DoesExist("page"))
    end if
    ticket = {}
    ticket.Append(bound.ticket)
    if trace <> invalid then trace.getOut = CatalogPageProbeCode(ticket.page,ticket.DoesExist("page"))
    return ticket
end function
