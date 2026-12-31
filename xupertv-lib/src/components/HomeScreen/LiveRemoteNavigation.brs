function LivePinCategoryIdentity() as String
    if m.catIdx < 0 or m.catIdx >= m.categories.Count() then return ""
    category = m.categories[m.catIdx]
    return SafeStr(GetCatId(category)) + "|" + SafeStr(category.favoriteKind)
end function

function LivePinContextMatches(owner as Dynamic) as Boolean
    if Type(owner) <> "roAssociativeArray" or m.top.visible <> true then return false
    if not IsWatchScope(owner.scope) or CurrentWatchScope() <> owner.scope then return false
    if owner.catalogContext = invalid or owner.catalogContext <> CurrentPortalCatalogContext() then return false
    if m.navIdx < 0 or m.navIdx >= m.NAV.Count() then return false
    return owner.navIdx = m.navIdx and owner.navId = m.NAV[m.navIdx].id and owner.catIdx = m.catIdx and owner.category = LivePinCategoryIdentity()
end function

function LivePinRowMatches(owner as Object, item as Dynamic) as Boolean
    if not HasVodSeasonRestrictionShape(item) then return false
    if owner.identity <> LiveStableId(item) or owner.code <> SafeStr(item.channelCode) then return false
    for each field in ["_historyScope","_homeContinueScope"]
        explicitScope = item[field]
        if explicitScope <> invalid
            if not IsWatchScope(explicitScope) or explicitScope <> owner.scope then return false
        end if
    end for
    return true
end function

function ResolveLivePinOwner(owner as Dynamic) as Integer
    if not LivePinContextMatches(owner) or m.gridState <> "ready" then return -1
    if owner.fullscreen <> m.liveFullscreen then return -1
    if owner.fullscreen
        if m.player = invalid or m.player.visible <> true then return -1
        if owner.generation <> m.player.requestGeneration or owner.generation <> m.recoveryGeneration then return -1
    end if
    target = -1
    for i = 0 to m.items.Count()-1
        row = m.items[i]
        if Type(row) = "roAssociativeArray"
            if LiveStableId(row) = owner.identity or SafeStr(row.channelCode) = owner.code
                if target >= 0 or not LivePinRowMatches(owner,row) then return -1
                target = i
            end if
        end if
    end for
    if target < 0 then return -1
    if not IsLocked(m.items[target]) and not IsLivePreviewCategoryProtected() then return -1
    if not LivePinContextMatches(owner) then return -1
    return target
end function

function CaptureLivePinOwner(idx as Integer, fullscreen as Boolean) as Dynamic
    if m.top.visible <> true or m.gridState <> "ready" or idx < 0 or idx >= m.items.Count() then return invalid
    if m.navIdx < 0 or m.navIdx >= m.NAV.Count() then return invalid
    item = m.items[idx]
    if Type(item) <> "roAssociativeArray" then return invalid
    identity = LiveStableId(item)
    code = SafeStr(item.channelCode)
    if not WatchContextId(identity) or not WatchContextId(code) then return invalid
    scope = CurrentWatchScope()
    if not IsWatchScope(scope) then return invalid
    catalogContext = CurrentPortalCatalogContext()
    if catalogContext = invalid then return invalid
    generation = invalid
    if fullscreen
        if m.player = invalid then return invalid
        generation = m.player.requestGeneration
        if generation = invalid then return invalid
    end if
    owner = {scope:scope,catalogContext:catalogContext,navIdx:m.navIdx,navId:m.NAV[m.navIdx].id,catIdx:m.catIdx,category:LivePinCategoryIdentity(),identity:identity,code:code,fullscreen:fullscreen,generation:generation}
    if ResolveLivePinOwner(owner) <> idx then return invalid
    return owner
end function

function LiveChannelPinGrantMatches(item as Dynamic) as Boolean
    grant = m.liveChannelPinGrant
    if not LivePinContextMatches(grant)
        ' Un contexto retirado no recupera su permiso al volver a la configuración anterior.
        m.liveChannelPinGrant = invalid
        return false
    end if
    return LivePinRowMatches(grant,item)
end function

sub RequestFullLiveChannel(idx as Integer)
    if m.gridState <> "ready" or m.items.Count() = 0 then return
    if idx < 0 then idx = m.items.Count() - 1
    if idx >= m.items.Count() then idx = 0
    protected = false
    if m.catIdx >= 0 and m.catIdx < m.categories.Count()
        protected = IsCatAdult(m.categories[m.catIdx])
    end if
    if IsLocked(m.items[idx]) then protected = true
    if protected and not m.adultUnlocked
        owner = CaptureLivePinOwner(idx,true)
        if owner = invalid then return
        m.liveChannelPinOwner = owner
        m.pinContext = "fullchannel"
        m.adultPendingIdx = idx
        PinDispatch()
        return
    end if
    RecoveryCancel()
    PlayLiveItem(idx, true)
end sub
function ResolveFullLiveCategoryPin(owner as Dynamic) as Integer
    if not LivePinContextMatches(owner) then return -1
    if m.liveFullscreen <> true or m.fullPanelMode <> "categories" then return -1
    if m.player = invalid or m.player.visible <> true then return -1
    if owner.generation <> m.player.requestGeneration or owner.generation <> m.recoveryGeneration then return -1
    target = -1
    for i = 0 to m.categories.Count()-1
        category = m.categories[i]
        if Type(category) = "roAssociativeArray" and SafeStr(GetCatId(category)) = owner.target
            if target >= 0 or not IsCatAdult(category) then return -1
            target = i
        end if
    end for
    if target < 0 or not LivePinContextMatches(owner) then return -1
    return target
end function

function CaptureFullLiveCategoryPin(idx as Integer) as Dynamic
    if m.top.visible <> true or idx < 0 or idx >= m.categories.Count() then return invalid
    if m.navIdx < 0 or m.navIdx >= m.NAV.Count() or m.player = invalid then return invalid
    target = SafeStr(GetCatId(m.categories[idx]))
    if not WatchContextId(target) or target = "0" then return invalid
    scope = CurrentWatchScope()
    catalogContext = CurrentPortalCatalogContext()
    if not IsWatchScope(scope) or catalogContext = invalid then return invalid
    owner = {scope:scope,catalogContext:catalogContext,navIdx:m.navIdx,navId:m.NAV[m.navIdx].id,catIdx:m.catIdx,category:LivePinCategoryIdentity(),target:target,generation:m.player.requestGeneration}
    if ResolveFullLiveCategoryPin(owner) <> idx then return invalid
    return owner
end function

sub SelectFullLiveCategory()
    idx = m.fullPanelCursor
    if idx < 0 or idx >= m.categories.Count() then return
    if m.catIdx >= 0 and m.catIdx < m.categories.Count()
        if IsCatAdult(m.categories[m.catIdx]) and idx <> m.catIdx then m.adultUnlocked = false
    end if
    if IsCatAdult(m.categories[idx]) and not m.adultUnlocked
        owner = CaptureFullLiveCategoryPin(idx)
        if owner = invalid then return
        m.liveCategoryPinOwner = owner
        m.pinContext = "fullcategory"
        m.adultPendingCat = idx
        m.adultPendingIdx = -1
        PinDispatch()
        return
    end if
    if idx = m.catIdx and m.gridState = "ready" and m.items.Count() > 0
        m.fullPanelMode = "channels"
        CalculateFullPanelWidth("channels")
        m.fullPanelWaiting = false
        m.fullPanelCursor = m.gridIdx
        key = GetCatId(m.categories[idx]).ToStr()
        if m.fullPanelPositions[key] <> invalid then m.fullPanelCursor = m.fullPanelPositions[key]
        if m.fullPanelCursor < 0 or m.fullPanelCursor >= m.items.Count() then m.fullPanelCursor = 0
        RenderFullLivePanel()
        return
    end if
    RecoveryCancel()
    m.catIdx = idx
    m.savedLiveCatIdx = idx
    m.fullPanelMode = "loading"
    m.fullPanelWaiting = true
    RenderFullLivePanel()
    LoadItemsForCurrentCategory()
end sub
sub ExitLiveFullscreen()
    ' Detener los temporizadores de recuperación, no la solicitud de Video.
    StopRecoveryTimers()
    m.recoveryState = "IDLE"
    m.player.statusMessage = ""
    CloseFullLivePanel()
    m.liveFullscreen = false
    m.player.displayMode = "embedded"
    m.content.visible = true
    m.rail.visible = true
    RestoreLivePreviewReturn()
    m.top.SetFocus(true)
end sub
sub ShowFullLiveCategories()
    m.fullPanelMode = "categories"
    CalculateFullPanelWidth("categories")
    m.fullPanelWaiting = false
    m.fullPanelCursor = m.catIdx
    RenderFullLivePanel()
end sub
function HandleFullLiveKey(key as String) as Boolean
    if m.player.menuOpen = true
        return m.player.CallFunc("HandleMenuKey", key)
    end if
    if m.fullPanelMode = ""
        if key = "up" or key = "down"
            current = RecoveryOwnerRow()
            if current >= 0
                offset = 1
                if key = "up" then offset = -1
                RequestFullLiveChannel(current + offset)
            end if
        else if key = "OK"
            m.player.CallFunc("OpenPlayerMenu", "live")
        else if key = "left"
            OpenFullLivePanel(false)
        else if key = "right"
            OpenFullLivePanel(true)
        else if key = "options"
            current = RecoveryOwnerRow()
            if m.gridState = "ready" and current >= 0
                cur = m.items[current]
                if LiveFavoriteRestrictionAllowed(cur) and not (m.catIdx >= 0 and m.catIdx < m.categories.Count() and IsCatAdult(m.categories[m.catIdx]))
                    added = ToggleFavItem(cur)
                    if added = invalid
                        ShowFavToast("No se pudo guardar Favoritos")
                        return true
                    end if
                    m.player.isFavorite = added
                    m.player.poke = true
                    ShowFavToast(Tern(added, "Agregado a Favoritos: " + SafeStr(cur.name), "Quitado de Favoritos: " + SafeStr(cur.name)))
                end if
            end if
        else if key = "back"
            ExitLiveFullscreen()
            RenderRail() : RenderHeader() : RenderGrid()
        else
            m.player.poke = true
        end if
        return true
    end if
    if key = "back"
        if m.fullPanelMode = "channels" and m.fullPanelFavFocus
            m.fullPanelFavFocus = false
            RenderFullLivePanel()
            return true
        end if
        if m.NAV[m.navIdx].id = "favs"
            CloseFullLivePanel()
            return true
        end if
        if m.fullPanelMode = "channels" or m.fullPanelMode = "loading"
            m.fullPanelFavFocus = false
            if m.fullPanelMode = "channels" and m.catIdx >= 0 and m.catIdx < m.categories.Count()
                m.fullPanelPositions[GetCatId(m.categories[m.catIdx]).ToStr()] = m.fullPanelCursor
            end if
            ShowFullLiveCategories()
        else
            CloseFullLivePanel()
        end if
        return true
    end if
    if m.fullPanelMode = "loading" then return true
    count = m.categories.Count()
    if m.fullPanelMode = "channels" then count = m.items.Count()
    if key = "up" and m.fullPanelCursor > 0
        m.fullPanelCursor = m.fullPanelCursor - 1
        RenderFullLivePanel()
    else if key = "down" and m.fullPanelCursor < count - 1
        m.fullPanelCursor = m.fullPanelCursor + 1
        RenderFullLivePanel()
    else if key = "right" and m.fullPanelMode = "channels" and m.items.Count() > 0
        m.fullPanelFavFocus = true
        RenderFullLivePanel()
    else if key = "left" and m.fullPanelMode = "channels"
        if m.fullPanelFavFocus
            m.fullPanelFavFocus = false
            RenderFullLivePanel()
        else if m.NAV[m.navIdx].id = "vivo"
            m.fullPanelPositions[GetCatId(m.categories[m.catIdx]).ToStr()] = m.fullPanelCursor
            ShowFullLiveCategories()
        end if
    else if key = "right" and m.fullPanelMode = "categories"
        SelectFullLiveCategory()
    else if key = "OK"
        if m.fullPanelMode = "categories"
            SelectFullLiveCategory()
        else if m.fullPanelMode = "channels" and m.items.Count() > 0
            if m.fullPanelFavFocus
                cur = m.items[m.fullPanelCursor]
                if not IsLocked(cur) and not (m.catIdx >= 0 and m.catIdx < m.categories.Count() and IsCatAdult(m.categories[m.catIdx]))
                    added = ToggleFavItem(cur)
                    if added = invalid
                        ShowFavToast("No se pudo guardar Favoritos")
                        return true
                    end if
                    if SafeStr(m.player.channelCode) = SafeStr(cur.channelCode) then m.player.isFavorite = added
                    ShowFavToast(Tern(added, "Agregado a Favoritos: " + SafeStr(cur.name), "Quitado de Favoritos: " + SafeStr(cur.name)))
                    if m.NAV[m.navIdx].id = "favs" or (m.catIdx >= 0 and m.catIdx < m.categories.Count() and IsFavCat(m.categories[m.catIdx]))
                        m.items = FavItems()
                        if m.items.Count() = 0
                            ExitLiveFullscreen()
                            ClosePlayer()
                            m.gridState = "empty"
                            m.region = "nav"
                            RenderRail() : RenderHeader() : RenderGrid()
                            return true
                        else if m.fullPanelCursor >= m.items.Count()
                            m.fullPanelCursor = m.items.Count() - 1
                        end if
                    end if
                    RenderFullLivePanel()
                end if
            else
                idx = m.fullPanelCursor
                if m.catIdx >= 0 and m.catIdx < m.categories.Count()
                    m.fullPanelPositions[GetCatId(m.categories[m.catIdx]).ToStr()] = idx
                end if
                CloseFullLivePanel()
                RequestFullLiveChannel(idx)
            end if
        end if
    end if
    return true
end function
