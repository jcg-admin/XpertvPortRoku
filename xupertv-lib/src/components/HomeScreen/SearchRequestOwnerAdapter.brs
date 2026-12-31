function CreateSearchRequestOwner(query as String, page as Integer, scope as Dynamic, catalogContext as Dynamic) as Dynamic
    if m.searchGeneration = invalid then m.searchGeneration = 0
    m.searchGeneration++
    owner = m.top.CreateChild("SearchScreen")
    if owner = invalid then return invalid
    owner.visible = false
    ticket = {query:query,page:page,scope:scope,catalogContext:catalogContext,generation:m.searchGeneration}
    if owner.CallFunc("ConfigureSearchRequest",ticket) <> true
        m.top.RemoveChild(owner)
        return invalid
    end if
    return owner
end function

sub ReleaseSearchRequestOwner(owner as Object)
    ' La identidad se retira en el llamador antes de cerrar el nodo.
    owner.control = "STOP"
    parent = owner.GetParent()
    if parent <> invalid and m.top.IsSameNode(parent) then m.top.RemoveChild(owner)
end sub
