function HomeHistoryVodParent(row as Object) as Dynamic
    if row._historyKind <> "vod" then return invalid
    if row._historySeriesMode = true
        parent = row._historySeriesContentId
        if not IsWatchProgressId(parent, false) then return invalid
        return parent
    end if
    if row._historySeriesContentId <> invalid and row._historySeriesContentId <> "" then return invalid
    return ""
end function

function ProjectHomeContinueWatching(history as Object, records as Object, scope as Dynamic, admitRow as Dynamic) as Object
    rows = []
    if not IsWatchScope(scope) then return rows
    for each record in records
        if IsWatchProgressRecord(record) and record.scope = scope and record.completed <> true
            recordCount = 0
            for each other in records
                if IsWatchProgressRecord(other) and other.scope = scope and other.contentId = record.contentId and other.seriesId = record.seriesId then recordCount += 1
            end for
            if recordCount = 1
                position = record.position
                matches = 0
                chosen = invalid
                for each item in history
                    if Type(item) = "roAssociativeArray" and item._historyScope = scope and HomeHistoryVodContentId(item) = record.contentId
                        parent = HomeHistoryVodParent(item)
                        if parent <> invalid and parent = record.seriesId
                            matches += 1
                            if admitRow(item) then chosen = item
                        end if
                    end if
                end for
                if matches = 1 and chosen <> invalid
                    copy = ProjectHistoryDescriptor(chosen,"vod",scope)
                    if copy <> invalid and copy.name <> invalid
                        copy._homeContinueScope = scope
                        copy._homeWatchPosition = position
                        rows.Push(copy)
                    end if
                end if
            end if
        end if
    end for
    return rows
end function

function HomeHistoryVodContentId(row as Object) as String
    kind = LCase(Type(row.contentId))
    if kind <> "string" and kind <> "rostring" and kind <> "integer" and kind <> "roint" and kind <> "longinteger" and kind <> "rolonginteger" then return ""
    id = SafeStr(row.contentId)
    if not IsWatchProgressId(id, false) then return ""
    return id
end function

function CurrentHomeContinueOwner() as Dynamic
    if m.top.visible <> true or m.region <> "grid" or m.gridState <> "ready" then return invalid
    if not IsHomeShelf() or m.vodDetailMode <> "" or m.vodRetainedDetail <> invalid then return invalid
    if m.player = invalid or m.player.visible then return invalid
    scope = CurrentWatchScope()
    if not IsWatchScope(scope) or m.homeContinueScope <> scope then return invalid
    if m.gridIdx < 0 or m.gridIdx >= m.items.Count() then return invalid
    item = m.items[m.gridIdx]
    if not IsCurrentHomeContinueItem(item) then return invalid
    contentId = HomeHistoryVodContentId(item)
    seriesId = HomeHistoryVodParent(item)
    if contentId = "" or seriesId = invalid then return invalid
    position = item._homeWatchPosition
    if not IsWatchProgressRecord({scope:scope,contentId:contentId,seriesId:seriesId,position:position}) then return invalid
    return {scope:scope,contentId:contentId,seriesId:seriesId,position:position,navIdx:m.navIdx,catIdx:m.catIdx}
end function

function ShowHomeContinueOptions() as Boolean
    owner = CurrentHomeContinueOwner()
    if owner = invalid then return false
    scene = m.top.GetScene()
    if scene = invalid or scene.dialog <> invalid then return true
    dlg = CreateObject("roSGNode", "StandardMessageDialog")
    if dlg = invalid then return true
    m.homeContinueDialog = dlg
    m.homeContinueChoice = owner
    dlg.title = "Continuar viendo"
    dlg.message = ["¿Quitar el progreso guardado de este título o episodio? Historial y Favoritos se conservan."]
    buttons = ["Cancelar","Quitar progreso","Cambiar filtro"]
    if m.favoritesPersistenceSuspended <> true and m.favoritesScope = owner.scope
        key = VodFavoriteKey(m.items[m.gridIdx])
        if key <> ""
            owner.favoriteKey = key
            action = "Agregar a Favoritos"
            if m.vodFavs <> invalid and m.vodFavs[key] <> invalid then action = "Quitar de Favoritos"
            buttons.Push(action)
        end if
    end if
    dlg.buttons = buttons
    if not dlg.ObserveField("buttonSelected","OnHomeContinueOptions") or not dlg.ObserveField("wasClosed","OnHomeContinueOptions")
        RetireHomeContinueDialog()
        return true
    end if
    scene.dialog = dlg
    return true
end function

sub RetireHomeContinueDialog()
    dlg = m.homeContinueDialog
    m.homeContinueDialog = invalid
    m.homeContinueChoice = invalid
    if dlg = invalid then return
    dlg.UnobserveField("buttonSelected") : dlg.UnobserveField("wasClosed")
    dlg.close = true
end sub

sub OnHomeContinueOptions(event as Object)
    dlg = event.GetRoSGNode()
    if dlg = invalid or m.homeContinueDialog = invalid or not dlg.IsSameNode(m.homeContinueDialog) then return
    owner = m.homeContinueChoice
    RetireHomeContinueDialog()
    ApplyHomeContinueChoice(owner,event)
    RestoreHomeOverviewOptions()
end sub

sub ApplyHomeContinueChoice(owner as Dynamic,event as Object)
    if owner = invalid or event.GetField() <> "buttonSelected" then return
    current = CurrentHomeContinueOwner()
    if current = invalid then return
    if owner.scope <> current.scope or owner.contentId <> current.contentId or owner.seriesId <> current.seriesId or owner.position <> current.position then return
    if owner.navIdx <> current.navIdx or owner.catIdx <> current.catIdx then return
    selected = event.GetData()
    if selected = 1
        if RemoveHomeWatchProgress(owner)
            LoadHomeContinueShelf()
            ShowUiNotice("Progreso eliminado")
        else
            ShowUiNotice("No se pudo quitar el progreso")
        end if
    else if selected = 2
        CycleVodFilter()
    else if selected = 3 and owner.favoriteKey <> invalid and m.favoritesScope = owner.scope
        item = m.items[m.gridIdx]
        if VodFavoriteKey(item) <> owner.favoriteKey then return
        outcome = ToggleVodFavorite(item)
        if outcome = "added"
            ShowUiNotice("Agregado a Favoritos")
        else if outcome = "removed"
            ShowUiNotice("Quitado de Favoritos")
        else
            ShowUiNotice("No se pudo guardar Favoritos")
        end if
        RefreshFavCategoryLabel()
        m.tileGridSignature = ""
        RenderRail() : RenderHeader() : RenderGrid()
    end if
end sub

function RemoveHomeWatchProgress(owner as Object) as Boolean
    if not IsWatchProgressRecord(owner) or not IsWatchScope(owner.scope) or owner.scope <> CurrentWatchScope() then return false
    reg = CreateObject("roRegistrySection", "jglcustoms")
    if reg = invalid or not reg.Exists("watchProgress") then return false
    raw = reg.Read("watchProgress")
    if Len(raw) > 8192 then return false
    records = ParseJson(raw)
    if Type(records) <> "roArray" then return false
    out = []
    matches = 0
    for each record in records
        matched = false
        if IsWatchProgressRecord(record)
            matched = record.scope = owner.scope and record.contentId = owner.contentId and record.seriesId = owner.seriesId
        end if
        if matched
            matches++
            if record.completed = true or record.position <> owner.position then return false
        else
            out.Push(record)
        end if
    end for
    if matches <> 1 or CurrentWatchScope() <> owner.scope then return false
    encoded = FormatJson(out)
    if Len(encoded) > 8192 or reg.Read("watchProgress") <> raw then return false
    if CurrentWatchScope() <> owner.scope then return false
    wrote = reg.Write("watchProgress",encoded)
    if wrote and CurrentWatchScope() = owner.scope and reg.Read("watchProgress") = encoded
        if reg.Flush() and CurrentWatchScope() = owner.scope and reg.Read("watchProgress") = encoded then return true
    end if
    ' Restaurar solamente nuestra escritura; no sustituir cambios de otro dueño.
    if reg.Read("watchProgress") = encoded
        if reg.Write("watchProgress",raw) then reg.Flush()
    end if
    return false
end function


function ProjectHomeRecentWatching(history as Object, scope as Dynamic, admitRow as Dynamic) as Object
    rows = []
    if not IsWatchScope(scope) then return rows
    for each item in history
        if Type(item) = "roAssociativeArray" and item._historyScope = scope
            id = HomeHistoryVodContentId(item)
            parent = HomeHistoryVodParent(item)
            if id <> "" and parent <> invalid and admitRow(item)
                matches = 0
                for each other in history
                    if Type(other) = "roAssociativeArray" and other._historyScope = scope
                        if HomeHistoryVodContentId(other) = id and HomeHistoryVodParent(other) = parent then matches++
                    end if
                end for
                if matches = 1
                    copy = ProjectHistoryDescriptor(item, "vod", scope)
                    if copy <> invalid and copy.name <> invalid then rows.Push(copy)
                    if rows.Count() >= 10 then exit for
                end if
            end if
        end if
    end for
    return rows
end function

' La colección sigue usando el historial existente; sólo recibe reproducciones
' Live confirmadas, nunca los intentos legados ni datos de otro contexto.
function HomeRecentLiveRows(history = invalid as Dynamic) as Object
    rows = []
    scope = CurrentWatchScope()
    if not IsWatchScope(scope) or m.homeRecentLiveStorageUncertain = true then return rows
    counts = {}
    counts.SetModeCaseSensitive()
    candidates = []
    if history = invalid then history = HistoryItems()
    for each item in history
        if Type(item) = "roAssociativeArray" and item._historyScope = scope and item._historyKind = "live"
            if Type(item._historyLiveConfirmed) = "Boolean" or Type(item._historyLiveConfirmed) = "roBoolean"
                if item._historyLiveConfirmed and HasValidCatalogIdentity(item) and HasVodSeasonRestrictionShape(item) and not IsLocked(item)
                    candidate = ProjectHistoryDescriptor(item,"live",scope)
                    if candidate <> invalid and candidate.channelCode <> invalid and candidate.name <> invalid and candidate._historyColumnId <> invalid
                        candidate._historyLiveConfirmed = true
                        code = candidate.channelCode
                        if counts[code] = invalid then counts[code] = 0
                        counts[code]++
                        candidates.Push(candidate)
                    end if
                end if
            end if
        end if
    end for
    for each candidate in candidates
        if counts[candidate.channelCode] = 1 then rows.Push(candidate)
        if rows.Count() >= 10 then exit for
    end for
    if scope <> CurrentWatchScope() then return []
    return rows
end function
