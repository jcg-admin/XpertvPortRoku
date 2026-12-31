function CreateVodDetailRequestOwner(contentId as String, itemType as String, requestKey as Dynamic, scope as Dynamic, catalogContext as Dynamic) as Dynamic
    if m.vodDetailRetirementPending <> invalid
        ReleaseVodDetailRequestOwner(m.vodDetailRetirementPending)
        if m.vodDetailRetirementPending <> invalid then return invalid
    end if
    if m.vodDetailRequestGeneration = invalid then m.vodDetailRequestGeneration = 0
    m.vodDetailRequestGeneration++
    owner = m.top.CreateChild("VodDetailScreen")
    if owner = invalid then return invalid
    owner.visible = false
    ticket = {contentId:contentId,itemType:itemType,requestKey:requestKey,scope:scope,catalogContext:catalogContext,generation:m.vodDetailRequestGeneration}
    if owner.CallFunc("ConfigureDetailRequest",ticket) <> true
        m.top.RemoveChild(owner)
        return invalid
    end if
    return owner
end function

sub ReleaseVodDetailRequestOwner(owner as Object)
    if owner.CallFunc("RetireDetailRequest") <> true
        m.vodDetailRetirementPending = owner
        return
    end if
    parent = owner.GetParent()
    if parent <> invalid and m.top.IsSameNode(parent)
        m.top.RemoveChild(owner)
        parent = owner.GetParent()
        if parent <> invalid and m.top.IsSameNode(parent)
            m.vodDetailRetirementPending = owner
            return
        end if
    end if
    if m.vodDetailRetirementPending <> invalid and m.vodDetailRetirementPending.IsSameNode(owner) then m.vodDetailRetirementPending = invalid
end sub

function CurrentVodDetailTicket() as Dynamic
    if m.vodDetailRequestOwner = invalid then return invalid
    return m.vodDetailRequestOwner.CallFunc("GetDetailRequest")
end function
