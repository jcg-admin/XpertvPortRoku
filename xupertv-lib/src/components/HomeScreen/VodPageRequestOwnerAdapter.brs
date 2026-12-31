function CreateVodPageRequestOwner(ticket as Object) as Dynamic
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
    if owner.CallFunc("ConfigureCatalogPageRequest",transport) <> true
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
    if owner = invalid or bound = invalid or not owner.IsSameNode(bound.owner) then return invalid
    if bound.ticket.generation <> m.vodPageRequestGeneration then return invalid
    ticket = {}
    ticket.Append(bound.ticket)
    return ticket
end function
