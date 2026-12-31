function CreateSearchRequestOwner(query as String, page as Integer, scope as Dynamic, catalogContext as Dynamic) as Dynamic
    if m.searchRetirementPending <> invalid
        ReleaseSearchRequestOwner(m.searchRetirementPending)
        if m.searchRetirementPending <> invalid then return invalid
    end if
    if m.searchGeneration = invalid then m.searchGeneration = 0
    m.searchGeneration++
    owner = m.top.CreateChild("SearchRequestOwner")
    if owner = invalid then return invalid
    owner.visible = false
    ticket = {query:query,page:page,scope:scope,catalogContext:catalogContext,generation:m.searchGeneration}
    if owner.CallFunc("ConfigureSearchRequest",ticket) <> true
        m.top.RemoveChild(owner)
        return invalid
    end if
    return owner
end function

sub ReleaseSearchRequestOwner(owner as Object, completed = false as Boolean)
    ' La identidad se retira en el llamador antes de cerrar el nodo.
    if owner.CallFunc("RetireSearchRequest", completed) <> true
        ' No desprender un nodo cuya terminación no fue confirmada.
        m.searchRetirementPending = owner
        owner.control = "STOP"
        return
    end if
    parent = owner.GetParent()
    if parent <> invalid and m.top.IsSameNode(parent)
        m.top.RemoveChild(owner)
        parent = owner.GetParent()
        if parent <> invalid and m.top.IsSameNode(parent)
            m.searchRetirementPending = owner
            return
        end if
    end if
    if m.searchRetirementPending <> invalid and m.searchRetirementPending.IsSameNode(owner) then m.searchRetirementPending = invalid
end sub
