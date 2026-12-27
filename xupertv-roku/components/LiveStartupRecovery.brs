function FindLiveCategory(catId as String, catName as String) as Integer
    fallbackIndex = -1
    for i = 0 to m.categories.Count() - 1
        cat = m.categories[i]
        if not IsCatAdult(cat)
            if IsFavCat(cat)
                if catId = "-99" and m.favList.Count() > 0 then return i
            else
                if catId <> "" and GetCatId(cat).ToStr() = catId then return i
                if fallbackIndex < 0 and catName <> "" and LCase(SafeStr(cat.name)) = LCase(catName) then fallbackIndex = i
            end if
        end if
    end for
    return fallbackIndex
end function
sub StartLiveCategory(idx as Integer)
    if idx < 0 or idx >= m.categories.Count() then return
    m.startupTriedCats["c" + idx.ToStr()] = true
    m.catIdx = idx
    m.savedLiveCatIdx = idx
    m.liveCatCursor = idx
    m.gridIdx = 0 : m.rowOffset = 0
    RenderHeader() : RenderCategories()
    LoadItemsForCurrentCategory()
end sub
sub BeginLiveStartup()
    if not m.startupActive then return
    idx = -1
    rec = m.startupRecord
    if rec <> invalid
        if SafeStr(rec.provider) = "" or SafeStr(rec.provider) = LiveProviderId()
            idx = FindLiveCategory(SafeStr(rec.categoryId), SafeStr(rec.categoryName))
        end if
    end if
    if idx < 0
        for i = 0 to m.categories.Count() - 1
            if not IsCatAdult(m.categories[i]) and not IsFavCat(m.categories[i])
                idx = i
                exit for
            end if
        end for
    end if
    if idx < 0 and m.categories.Count() > 0 and IsFavCat(m.categories[0]) and m.favList.Count() > 0
        idx = 0
    end if
    if idx < 0
        m.startupActive = false
        m.gridState = "empty"
        RenderGrid()
        return
    end if
    StartLiveCategory(idx)
end sub
function TryNextStartupCategory() as Boolean
    for i = 0 to m.categories.Count() - 1
        if m.startupTriedCats["c" + i.ToStr()] = invalid and not IsCatAdult(m.categories[i]) and (not IsFavCat(m.categories[i]) or m.favList.Count() > 0)
            StartLiveCategory(i)
            return true
        end if
    end for
    m.startupActive = false
    return false
end function
function LiveStartupPlayable(item as Object) as Boolean
    return SafeStr(item.channelCode).Trim() <> "" and not IsLocked(item)
end function
function FindStartupChannel() as Integer
    wanted = ""
    rec = m.startupRecord
    if rec <> invalid and (SafeStr(rec.provider) = "" or SafeStr(rec.provider) = LiveProviderId())
        if SafeStr(rec.categoryId) = GetCatId(m.categories[m.catIdx]).ToStr() or LCase(SafeStr(rec.categoryName)) = LCase(SafeStr(m.categories[m.catIdx].name))
            wanted = SafeStr(rec.channelId)
        end if
    end if
    if wanted <> ""
        for i = 0 to m.items.Count() - 1
            same = (LiveStableId(m.items[i]) = wanted)
            if not same and SafeStr(rec.apiId) <> "" then same = (SafeStr(m.items[i].id) = SafeStr(rec.apiId))
            if not same and SafeStr(rec.channelCode) <> "" then same = (SafeStr(m.items[i].channelCode) = SafeStr(rec.channelCode))
            if same and LiveStartupPlayable(m.items[i]) then return i
        end for
    end if
    for i = 0 to m.items.Count() - 1
        if LiveStartupPlayable(m.items[i]) then return i
    end for
    return -1
end function
sub ContinueLiveStartup()
    if not m.startupActive then return
    if m.items.Count() = 0
        if not TryNextStartupCategory()
            m.gridState = "empty" : RenderGrid()
        end if
        return
    end if
    idx = FindStartupChannel()
    if idx < 0
        if not TryNextStartupCategory()
            m.gridState = "empty" : RenderGrid()
        end if
        return
    end if
    m.startupActive = false
    m.startupPlayback = true
    m.startupFallbackUsed = false
    m.region = "grid"
    m.gridIdx = idx : m.rowOffset = 0
    EnsureLiveChannelVisible()
    RenderRail() : RenderCategories() : RenderGrid()
    PlayLiveItem(idx, false)
end sub
function TryStartupFallback() as Boolean
    if m.startupFallbackUsed or m.items.Count() < 2 then return false
    m.startupFallbackUsed = true
    startIdx = m.gridIdx
    for offset = 1 to m.items.Count() - 1
        idx = (startIdx + offset) mod m.items.Count()
        if LiveStartupPlayable(m.items[idx])
            PlayLiveItem(idx, false)
            return true
        end if
    end for
    return false
end function
sub ContinueLiveResume()
    if not m.resumeLiveOnLoad then return
    m.resumeLiveOnLoad = false
    if m.liveSessionChannelId = "" then return
    for i = 0 to m.items.Count() - 1
        if LiveStableId(m.items[i]) = m.liveSessionChannelId and LiveStartupPlayable(m.items[i])
            m.region = "grid" : m.gridIdx = i : m.rowOffset = 0
            EnsureLiveChannelVisible()
            RenderRail() : RenderCategories() : RenderGrid()
            PlayLiveItem(i, false)
            return
        end if
    end for
end sub
