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
    if owner.CallFunc("ConfigureCatalogPageRequest",ticket) <> true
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
    if m.vodPageRequestOwner = invalid then return invalid
    return m.vodPageRequestOwner.CallFunc("GetCatalogPageRequest")
end function
