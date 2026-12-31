function PublishLivePreviewOwner(ticket as Object) as Boolean
    ticket.catalogContext = CurrentPortalCatalogContext()
    ticket.categoryKey = LivePinCategoryIdentity()
    owner = m.livePreviewOwner
    if owner = invalid then return false
    ' La generación nueva reemplaza el ticket anterior en el mismo nodo.
    return owner.CallFunc("ConfigureLivePreview",ticket) = true
end function

function RetireLivePreviewOwner() as Boolean
    owner = m.livePreviewOwner
    if owner = invalid then return true
    return owner.CallFunc("RetireLivePreview") = true
end function

function LivePreviewCandidates() as Object
    rows = []
    for each item in m.items
        if Type(item) = "roAssociativeArray"
            rows.Push({id:item.id,channelCode:item.channelCode,restricted:item.restricted,isLock:item.isLock,_historyScope:item._historyScope,_homeContinueScope:item._homeContinueScope})
        else
            rows.Push(invalid)
        end if
    end for
    return rows
end function

function ResolveLivePreviewSelection() as Object
    owner = m.livePreviewOwner
    if owner = invalid or m.player = invalid then return {state:"stale",index:-1}
    result = owner.CallFunc("ResolvePreviewRow",LivePreviewCandidates(),SafeStr(m.player.channelCode),m.player.requestGeneration,CurrentWatchScope(),CurrentPortalCatalogContext())
    if Type(result) <> "roAssociativeArray" then return {state:"stale",index:-1}
    return result
end function

sub RestoreLivePreviewReturn()
    owner = m.livePreviewOwner
    if owner = invalid or m.player = invalid then return
    categoryKey = LivePinCategoryIdentity()
    result = owner.CallFunc("ResolvePreviewReturn",LivePreviewCandidates(),SafeStr(m.player.channelCode),m.player.requestGeneration,CurrentWatchScope(),CurrentPortalCatalogContext(),m.NAV[m.navIdx].id,categoryKey)
    if Type(result) <> "roAssociativeArray" then return
    if result.index < 0 or result.index >= m.items.Count() then return
    m.gridIdx = result.index
    m.region = result.region
    EnsureLiveChannelVisible()
end sub

function LivePreviewSnapshot() as Dynamic
    if m.livePreviewOwner = invalid then return invalid
    return m.livePreviewOwner.CallFunc("ReadLivePreview")
end function

function LivePreviewScope() as Dynamic
    owner = LivePreviewSnapshot()
    if owner = invalid then return invalid
    return owner.scope
end function
