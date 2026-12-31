sub RequestFullLiveChannel(idx as Integer)
    if m.gridState <> "ready" or m.items.Count() = 0 then return
    RecoveryCancel()
    if idx < 0 then idx = m.items.Count() - 1
    if idx >= m.items.Count() then idx = 0
    protected = false
    if m.catIdx >= 0 and m.catIdx < m.categories.Count()
        protected = IsCatAdult(m.categories[m.catIdx])
    end if
    if IsLocked(m.items[idx]) then protected = true
    if protected and not m.adultUnlocked
        m.pinContext = "fullchannel"
        m.adultPendingIdx = idx
        PinDispatch()
        return
    end if
    PlayLiveItem(idx, true)
end sub
sub SelectFullLiveCategory()
    idx = m.fullPanelCursor
    if idx < 0 or idx >= m.categories.Count() then return
    if m.catIdx >= 0 and m.catIdx < m.categories.Count()
        if IsCatAdult(m.categories[m.catIdx]) and idx <> m.catIdx then m.adultUnlocked = false
    end if
    if IsCatAdult(m.categories[idx]) and not m.adultUnlocked
        RecoveryCancel()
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
