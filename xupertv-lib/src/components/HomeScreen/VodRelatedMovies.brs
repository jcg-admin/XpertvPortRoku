function RelatedMovieGenres(row as Object) as Object
    genres = {}
    for each field in ["genres","genre","genreName"]
        value = row[field]
        if Type(value) = "roString" or Type(value) = "String" then value = [value]
        if Type(value) = "roArray"
            if value.Count() > 32 then return {}
            for each label in value
                if Type(label) <> "String" and Type(label) <> "roString" then return {}
                if Len(label) > 256 then return {}
                for each part in label.Split(",")
                    genre = LCase(LocalizeVodGenre(part).Trim())
                    if genre <> "" then genres[genre] = true
                end for
            end for
            if genres.Count() > 0 then return genres
        end if
    end for
    return genres
end function

function RelatedMoviePublic(row as Dynamic) as Boolean
    if Type(row) <> "roAssociativeArray" then return false
    if not HasVodSeasonRestrictionShape(row) or IsLocked(row) or not CatalogRowLocalScopeAllowed(row) then return false
    kind = LCase(Type(row.programType))
    if kind <> "string" and kind <> "rostring" then return false
    if LCase(row.programType.Trim()) <> "movie" then return false
    if row.seriesContentId <> invalid
        parentKind = LCase(Type(row.seriesContentId))
        if parentKind <> "string" and parentKind <> "rostring" then return false
        if row.seriesContentId <> "" then return false
    end if
    if row._historySeriesMode = true or row._searchResultKind = "seriesList" then return false
    return VodCacheFocusId(row) <> ""
end function

function RelatedMovieSharedGenre(sourceGenres as Object, candidateGenres as Object) as Boolean
    for each genre in sourceGenres
        if candidateGenres.DoesExist(genre) then return true
    end for
    return false
end function

function RelatedMovieIdentityIndex(rows as Object) as Object
    indexes = {}
    indexes.SetModeCaseSensitive()
    for i = 0 to rows.Count()-1
        id = VodCacheFocusId(rows[i])
        if id <> ""
            if indexes.DoesExist(id)
                indexes[id] = -1
            else
                indexes[id] = i
            end if
        end if
    end for
    return indexes
end function

function UniqueRelatedMovieIndex(indexes as Object, id as String) as Integer
    if not indexes.DoesExist(id) then return -1
    return indexes[id]
end function

function CurrentVodRelatedMovies() as Object
    rows = []
    if m.vodDetailMode <> "movie" or m.vodDetailLoading <> false or m.vodErrorActive = true or m.vodRetainedDetail <> invalid then return rows
    if m.vodDetailContextRetired = true or m.vodDetailViewContext = invalid or m.gridState <> "ready" then return rows
    if m.top = invalid or m.top.visible <> true then return rows
    scope = CurrentWatchScope()
    context = CurrentPortalCatalogContext()
    if not IsWatchScope(scope) or context = invalid then return rows
    if m.vodDetailViewContext.scope <> scope or m.vodDetailViewContext.catalogContext <> context then return rows
    if m.NAV = invalid or m.navIdx < 0 or m.navIdx >= m.NAV.Count() then return rows
    if m.NAV[m.navIdx].id <> "vod" or m.seriesMode = true then return rows
    key = CurrentVodPageCacheKey()
    if key = invalid or m.vodCacheActiveKey <> key or m.vodPageCache = invalid then return rows
    if m.catIdx < 0 or m.catIdx >= m.categories.Count() then return rows
    category = m.categories[m.catIdx]
    if not HasVodSeasonRestrictionShape(category) or IsLocked(category) or IsCatAdult(category) then return rows
    entry = m.vodPageCache[key]
    if entry = invalid or entry.key <> key then return rows
    now = CreateObject("roDateTime").AsSeconds()
    if entry.storedAt = invalid or now < entry.storedAt or now-entry.storedAt >= 120 then return rows
    cached = ParseJson(entry.rowsJson)
    if Type(cached) <> "roArray" or cached.Count() > 128 then return rows
    if Type(m.items) <> "roArray" or Type(m.rawItems) <> "roArray" then return rows
    if m.items.Count() > 128 or m.rawItems.Count() > 128 then return rows
    root = m.vodDetailItem
    if not RelatedMoviePublic(root) then return rows
    ' Indexar una vez: la comprobación de unicidad no repite un
    ' recorrido completo del catálogo por cada tarjeta visible.
    cacheIndexes = RelatedMovieIdentityIndex(cached)
    rawIndexes = RelatedMovieIdentityIndex(m.rawItems)
    visibleIndexes = RelatedMovieIdentityIndex(m.items)
    rootId = VodCacheFocusId(root)
    cacheIndex = UniqueRelatedMovieIndex(cacheIndexes,rootId)
    rawIndex = UniqueRelatedMovieIndex(rawIndexes,rootId)
    visibleIndex = UniqueRelatedMovieIndex(visibleIndexes,rootId)
    if cacheIndex < 0 or rawIndex < 0 or visibleIndex < 0 then return rows
    if not RelatedMoviePublic(cached[cacheIndex]) or not RelatedMoviePublic(m.rawItems[rawIndex]) or not RelatedMoviePublic(m.items[visibleIndex]) then return rows
    genres = RelatedMovieGenres(root)
    acceptedGenres = RelatedMovieGenres(cached[cacheIndex])
    for each genre in genres.Keys()
        if not acceptedGenres.DoesExist(genre) then genres.Delete(genre)
    end for
    if genres.Count() = 0 then return rows
    for i = 0 to m.items.Count()-1
        item = m.items[i]
        if RelatedMoviePublic(item)
            id = VodCacheFocusId(item)
            rawIndex = UniqueRelatedMovieIndex(rawIndexes,id)
            if id <> rootId and UniqueRelatedMovieIndex(visibleIndexes,id) = i and rawIndex >= 0
                cacheIndex = UniqueRelatedMovieIndex(cacheIndexes,id)
                if cacheIndex >= 0 and RelatedMoviePublic(cached[cacheIndex]) and RelatedMoviePublic(m.rawItems[rawIndex])
                    candidate = RelatedMovieGenres(item)
                    approved = RelatedMovieGenres(cached[cacheIndex])
                    for each genre in candidate.Keys()
                        if not approved.DoesExist(genre) then candidate.Delete(genre)
                    end for
                    if RelatedMovieSharedGenre(genres,candidate)
                        title = VodDetailTitle(item,invalid,"")
                        if title <> "" and title <> id and Len(title) <= 128
                            rows.Push({id:id,title:title,index:i})
                            if rows.Count() = 3 then exit for
                        end if
                    end if
                end if
            end if
        end if
    end for
    if scope <> CurrentWatchScope() or context <> CurrentPortalCatalogContext() or key <> CurrentVodPageCacheKey() then return []
    return rows
end function

function RelatedMovieFocusIndex(rows as Object) as Integer
    for i = 0 to rows.Count()-1
        if rows[i].id = m.vodRelatedId then return i
    end for
    return -1
end function

sub ReturnFromRelatedMovieFocus()
    previous = m.vodRelatedReturnRegion
    m.vodDetailRegion = "play"
    if previous = "restart" and m.vodMovieResumeOffer <> invalid then m.vodDetailRegion = "restart"
    if previous = "favorite" and m.favoritesScope <> invalid
        if CurrentVodDetailFavorite() <> invalid then m.vodDetailRegion = "favorite"
    end if
    m.vodRelatedId = invalid
end sub

sub RenderRelatedMovieStrip(g as Object, rows as Object)
    focusedIndex = RelatedMovieFocusIndex(rows)
    if rows.Count() = 0 then return
    heading = g.CreateChild("Label")
    heading.id = "vodRelatedHeading"
    heading.translation = [936,690] : heading.width = 832 : heading.height = 40
    heading.text = "Del mismo género · catálogo cargado"
    heading.font = ThemeFont(20,true) : heading.color = THEME_ACCENT_LT()
    for i = 0 to rows.Count()-1
        x = 936 + i*280
        selected = m.vodDetailRegion = "related" and focusedIndex = i and m.vodDetailRailFocused <> true
        bg = g.CreateChild("Rectangle")
        bg.translation = [x,742] : bg.width = 272 : bg.height = 172
        bg.color = Tern(selected,"0x174D76FF","0x101F38FF")
        label = g.CreateChild("Label")
        label.id = "vodRelatedCard"+i.ToStr()
        label.translation = [x+16,754] : label.width = 240 : label.height = 148
        label.text = rows[i].title
        label.wrap = true : label.maxLines = 4
        label.horizAlign = "center" : label.vertAlign = "center"
        label.font = ThemeFont(22,true) : label.color = THEME_TEXT()
        if selected
            border = g.CreateChild("FocusFrame")
            border.id = "vodRelatedFocus"+i.ToStr()
            border.translation = bg.translation : border.frameWidth = 272 : border.frameHeight = 172
        end if
    end for
    prompt = g.CreateChild("Label")
    prompt.translation = [936,930] : prompt.width = 832 : prompt.height = 48
    prompt.font = ThemeFont(18,false) : prompt.color = THEME_MUTED()
    prompt.text = "↓ Ver películas del mismo género"
    if m.vodDetailRegion = "related" then prompt.text = "← → Elegir · OK Abrir ficha · ↑ Atrás Volver"
end sub

function HandleRelatedMovieKey(key as String) as Boolean
    rows = CurrentVodRelatedMovies()
    if m.vodDetailRegion <> "related"
        if key <> "down" or rows.Count() = 0 then return false
        m.vodRelatedReturnRegion = m.vodDetailRegion
        m.vodDetailRegion = "related"
        m.vodRelatedId = rows[0].id
        RenderVodDetail()
        return true
    end if
    index = RelatedMovieFocusIndex(rows)
    if index < 0 or key = "up" or key = "back"
        ReturnFromRelatedMovieFocus()
        RenderVodDetail()
        return true
    end if
    if key = "left" and index > 0 then index--
    if key = "right" and index < rows.Count()-1 then index++
    if key = "left" or key = "right"
        m.vodRelatedId = rows[index].id
        RenderVodDetail()
    else if key = "OK"
        selected = rows[index]
        item = m.items[selected.index]
        if VodCacheFocusId(item) <> selected.id or not RelatedMoviePublic(item) then return true
        m.gridIdx = selected.index
        m.rowOffset = CatalogViewportOffset(Int(m.gridIdx/GRID_COLS()),m.rowOffset,VisRows())
        RememberVodCacheFocus()
        m.vodRelatedGridFocusPending = CurrentVodPageCacheKey()
        ReturnFromRelatedMovieFocus()
        OpenVodDetail(item)
    end if
    return true
end function
