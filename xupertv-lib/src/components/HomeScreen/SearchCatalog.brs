function SearchViewContextChanged() as Boolean
    if m.searchViewScopeBound <> true then return false
    ' La sesión técnica y la persistencia local no son la misma identidad.
    return m.searchViewScope <> CurrentWatchScope() or m.searchViewCatalogContext <> CurrentPortalCatalogContext()
end function

sub RetireSearchTask()
    previousTask = m.searchTask
    m.searchTask = invalid
    if previousTask <> invalid
        if m.searchPartialPageAdvanced = true or (m.searchPendingPage <> invalid and m.searchPendingPage > 1) then m.searchPageFailed = true
        previousTask.UnobserveField("rawResp")
        previousTask.UnobserveField("error")
        ReleaseSearchRequestOwner(previousTask)
    end if
end sub
function TakeOwnedSearchTask(event as Object) as Boolean
    if m.NAV[m.navIdx].id <> "search" then return false
    sender = event.GetRoSGNode()
    if sender = invalid or m.searchTask = invalid
        print "XPR_SEARCH_TRACE " + FormatJson({stage:"admission",result:"retired_owner"})
        return false
    end if
    if not m.searchTask.IsSameNode(sender)
        print "XPR_SEARCH_TRACE " + FormatJson({stage:"admission",result:"retired_owner"})
        return false
    end if
    if SearchViewContextChanged()
        ClearRetiredSearchView()
        return false
    end if
    m.searchTask = invalid
    sender.UnobserveField("rawResp")
    sender.UnobserveField("error")
    ReleaseSearchRequestOwner(sender, true)
    return true
end function
sub RunSearch(term as String, preserveType = false as Boolean)
    if m.NAV[m.navIdx].id <> "search" then return
    scope = CurrentWatchScope()
    catalogContext = CurrentPortalCatalogContext()
    ' Sólo reutilizar el mismo trabajo pendiente; un reintento explícito,
    ' otra página, consulta o contexto conserva la ruta de reemplazo.
    if not preserveType and catalogContext <> invalid and m.searchViewScopeBound = true and not SearchViewContextChanged() and m.searchTask <> invalid
        if m.searchViewScope = scope and m.searchQuery = term and m.searchPage = 0 and m.searchPendingPage = 1
            m.lastSearch = term
            m.region = "grid"
            RenderHeader() : RenderRail() : RenderCategories() : RenderGrid()
            return
        end if
    end if
    retainedType = "all"
    if preserveType and m.searchViewScopeBound = true and not SearchViewContextChanged() and m.searchQuery = term
        if m.searchTypeFilter = "movies" or m.searchTypeFilter = "series" then retainedType = m.searchTypeFilter
    end if
    RetireSearchTask()
    m.searchSnapshot = invalid
    m.searchViewScope = scope
    m.searchViewCatalogContext = catalogContext
    m.searchViewScopeBound = true
    m.categories = []
    m.seriesMode = false
    m.seriesContentId = ""
    m.adultUnlocked = false
    m.adultPendingCat = -1
    m.adultPendingIdx = -1
    m.lastSearch = term
    m.searchQuery = term
    m.searchAlternateQuery = invalid
    m.searchTypeFilter = retainedType
    m.searchTypeCursor = 0
    if retainedType = "movies" then m.searchTypeCursor = 1
    if retainedType = "series" then m.searchTypeCursor = 2
    m.searchPage = 0
    m.searchPendingPage = invalid
    m.searchPageFailed = false
    m.searchPartialPageAdvanced = false
    m.searchExhausted = false
    m.region = "grid"
    m.gridIdx = 0
    m.rowOffset = 0
    m.rawItems = []
    m.items = []
    m.gridState = "loading"
    m.sectionTitle.text = "Buscar: " + term
    RenderHeader() : RenderRail() : RenderCategories() : RenderGrid()
    LoadSearchPage(1)
end sub

function RequestMoreSearchResults() as Boolean
    if m.NAV[m.navIdx].id <> "search" or m.searchTask <> invalid then return false
    if SearchViewContextChanged()
        ClearRetiredSearchView()
        return false
    end if
    if m.searchPage = invalid or m.searchExhausted = true then return false
    if m.searchPage < 1 and not (m.searchPageFailed = true and m.searchPartialPageAdvanced = true) then return false
    LoadSearchPage(m.searchPage + 1)
    return true
end function

function SearchPageNotice() as String
    if m.NAV[m.navIdx].id <> "search" then return ""
    if m.searchTask <> invalid and m.searchPendingPage <> invalid and (m.searchPendingPage > 1 or m.searchPartialPageAdvanced = true)
        return "Cargando más resultados…"
    end if
    if m.searchPageFailed = true then return "Resultados parciales · Reintenta cargar más"
    if m.gridState = "error" and SafeStr(m.lastSearch).Trim() <> ""
        return "No se pudieron cargar los resultados · OK para reintentar"
    end if
    if m.gridState = "empty" and SafeStr(m.searchQuery).Trim() = "" and SafeStr(m.uiNotice) = ""
        return "Selecciona Buscar títulos para empezar"
    end if
    if m.items.Count() = 0 and m.rawItems <> invalid and m.rawItems.Count() > 0
        if m.searchTypeFilter = "movies" or m.searchTypeFilter = "series"
            if m.searchExhausted <> true and m.searchPage <> invalid and m.searchPage > 0
                return "Sin resultados visibles para este filtro · OK para cargar más"
            end if
            return "Sin resultados visibles para este filtro"
        end if
    end if
    if m.searchPage <> invalid and m.searchPage > 0 and m.searchExhausted <> true and m.items.Count() = 0
        return "Sin coincidencias · OK para cargar más"
    end if
    return ""
end function

sub LoadSearchPage(page as Integer)
    if m.searchViewScopeBound = true
        if SearchViewContextChanged()
            print "XPR_SEARCH_TRACE " + FormatJson({stage:"request",result:"context_changed"})
            ClearRetiredSearchView()
            return
        end if
        if m.searchViewCatalogContext = invalid
            print "XPR_SEARCH_TRACE " + FormatJson({stage:"request",result:"context_unavailable"})
            FinishSearchPageFailure(page, "operation_unavailable")
            return
        end if
    end if
    m.searchPendingPage = page
    m.searchPageFailed = false
    if page = 1 and m.searchAlternateQuery <> invalid then print "XPR_SEARCH_TRACE " + FormatJson({stage:"admission",result:"alternate"})
    wireQuery = m.searchQuery
    if m.searchAlternateQuery <> invalid then wireQuery = m.searchAlternateQuery
    m.searchTask = CreateSearchRequestOwner(wireQuery, page, m.searchViewScope, m.searchViewCatalogContext)
    if m.searchTask = invalid
        print "XPR_SEARCH_TRACE " + FormatJson({stage:"request",result:"owner_unavailable"})
        FinishSearchPageFailure(page, "operation_unavailable") : return
    end if
    searchTask = m.searchTask
    responseObserved = searchTask.ObserveField("rawResp", "OnSearchResp")
    errorObserved = searchTask.ObserveField("error", "OnSearchErr")
    if responseObserved <> true or errorObserved <> true
        print "XPR_SEARCH_TRACE " + FormatJson({stage:"request",result:"observer_failed"})
        m.searchTask = invalid
        searchTask.UnobserveField("rawResp")
        searchTask.UnobserveField("error")
        ReleaseSearchRequestOwner(searchTask)
        FinishSearchPageFailure(page, "operation_unavailable")
        return
    end if
    print "XPR_SEARCH_TRACE " + FormatJson({stage:"request",result:"dispatched",page:page})
    searchTask.control = "RUN"
    if page > 1 or m.searchPartialPageAdvanced = true then RenderHeader()
end sub
sub OnSearchResp(event as Object)
    generation = m.searchGeneration
    bound = m.searchViewScopeBound
    viewScope = m.searchViewScope
    viewContext = m.searchViewCatalogContext
    query = m.searchQuery
    page = m.searchPendingPage
    if not TakeOwnedSearchTask(event) then return
    if generation <> m.searchGeneration or m.searchTask <> invalid
        print "XPR_SEARCH_TRACE " + FormatJson({stage:"admission",result:"successor_present"})
        return
    end if
    if page = invalid then page = 1
    m.searchPendingPage = invalid
    data = Api_ParseOp(event.GetData())
    decoded = "not_object"
    if data = invalid then decoded = "invalid"
    if Type(data) = "roAssociativeArray" then decoded = "object"
    print "XPR_SEARCH_TRACE " + FormatJson({stage:"decode",result:decoded,page:page})
    ' La lectura del sobre puede notificar renovación del Portal.
    ' Una respuesta no tiene autoridad después de cambiar su contexto.
    if generation <> m.searchGeneration or m.searchTask <> invalid or m.NAV[m.navIdx].id <> "search" or bound <> m.searchViewScopeBound or viewScope <> m.searchViewScope or viewContext <> m.searchViewCatalogContext or query <> m.searchQuery
        print "XPR_SEARCH_TRACE " + FormatJson({stage:"admission",result:"successor_present"})
        return
    end if
    if SearchViewContextChanged()
        print "XPR_SEARCH_TRACE " + FormatJson({stage:"admission",result:"context_changed"})
        ClearRetiredSearchView()
        return
    end if
    admission = ResolveSearchPageAdmission(data, page, m.rawItems, m.searchPartialPageAdvanced = true)
    resourceGroup = false : seriesGroup = false
    if Type(data) = "roAssociativeArray"
        resourceGroup = data.DoesExist("resourceResult")
        seriesGroup = data.DoesExist("seriesResult")
    end if
    print "XPR_SEARCH_TRACE " + FormatJson({stage:"admission",result:admission.state,page:page,resourceGroup:resourceGroup,seriesGroup:seriesGroup})
    if admission.state = "invalid"
        FinishSearchPageFailure(page, admission.detail)
        return
    end if
    ' Un único intento alternativo sólo ante ambos grupos explícitamente vacíos.
    ' No reinterpretar errores, resultados restringidos ni páginas posteriores.
    if admission.emptyConfirmed = true and page = 1 and m.searchAlternateQuery = invalid and m.searchViewScopeBound = true and not SearchViewContextChanged()
        if m.searchPage = 0 and m.searchPartialPageAdvanced <> true and m.rawItems.Count() = 0
            alternate = m.searchQuery
            accents = [["Á","a"],["É","e"],["Í","i"],["Ó","o"],["Ú","u"],["Ü","u"],["á","a"],["é","e"],["í","i"],["ó","o"],["ú","u"],["ü","u"]]
            for each pair in accents
                alternate = alternate.Replace(pair[0],pair[1])
            end for
            ' La misma vocal puede llegar como carácter compuesto o como
            ' vocal seguida de un diacrítico. No eliminar marcas ajenas ni
            ' convertir la letra española ñ en n.
            decomposed = [["Á","a"],["É","e"],["Í","i"],["Ó","o"],["Ú","u"],["Ü","u"],["á","a"],["é","e"],["í","i"],["ó","o"],["ú","u"],["ü","u"],["Ñ","ñ"],["ñ","ñ"],["Ñ","ñ"]]
            for each pair in decomposed
                alternate = alternate.Replace(pair[0],pair[1])
            end for
            alternate = LCase(alternate)
            if alternate <> m.searchQuery
                m.searchAlternateQuery = alternate
                LoadSearchPage(1)
                return
            end if
        end if
    end if
    if admission.replace
        m.gridIdx = 0
        m.rowOffset = 0
    end if
    if admission.changed then m.rawItems = admission.rows
    movieCount = 0 : seriesCount = 0
    for each row in m.rawItems
        if row._searchResultKind = "resourceList" then movieCount++
        if row._searchResultKind = "seriesList" then seriesCount++
    end for
    print "XPR_SEARCH_TRACE " + FormatJson({stage:"classification",result:"admitted",movieCount:movieCount,seriesCount:seriesCount})
    m.searchExhausted = admission.exhausted
    m.searchPartialPageAdvanced = admission.partialAdvanced
    if admission.state = "partial"
        if admission.replace then m.searchPage = 0
        if admission.changed
            ApplyVodFilter(not admission.replace)
            print "XPR_SEARCH_TRACE " + FormatJson({stage:"grid",result:"published",rawCount:m.rawItems.Count(),visibleCount:m.items.Count()})
        end if
        FinishSearchPageFailure(page, admission.detail)
        if admission.changed then RenderGrid()
        return
    end if
    m.searchPage = admission.acceptedPage
    m.searchPageFailed = false
    ApplyVodFilter(not admission.replace)
    print "XPR_SEARCH_TRACE " + FormatJson({stage:"grid",result:"published",rawCount:m.rawItems.Count(),visibleCount:m.items.Count()})
    RenderHeader() : RenderCategories() : RenderGrid()
end sub

function ResolveSearchPageAdmission(data as Dynamic, page as Integer, previousRows as Object, previousPartial as Boolean) as Object
    ' Contrato de admisión de los dos grupos de búsqueda. El resultado describe
    ' datos y avance; el llamador conserva tarea, selección, filtro y reintento.
    if Type(data) <> "roAssociativeArray"
        return {state:"invalid", detail:"invalid_response"}
    end if
    if not data.DoesExist("resourceResult") and not data.DoesExist("seriesResult")
        return {state:"invalid", detail:"invalid_response"}
    end if
    items = []
    pageEvidence = {hasRestrictedRows:false}
    resourceValid = AppendSearchRows(items, data.resourceResult, "resourceList", pageEvidence)
    seriesValid = AppendSearchRows(items, data.seriesResult, "seriesList", pageEvidence)
    malformedGroup = (data.DoesExist("resourceResult") and not resourceValid) or (data.DoesExist("seriesResult") and not seriesValid)
    if malformedGroup and items.Count() = 0
        return {state:"invalid", detail:"invalid_response"}
    end if
    replace = page = 1 and not previousPartial
    advanced = items.Count() > 0
    rows = items
    if not replace
        rows = []
        rows.Append(previousRows)
        MergeSearchPageRows(rows, items)
        advanced = rows.Count() <> previousRows.Count()
    end if
    changed = replace or advanced
    if malformedGroup
        return {state:"partial", detail:"invalid_response", rows:rows, replace:replace, changed:changed, acceptedPage:invalid, exhausted:false, partialAdvanced:previousPartial or changed}
    end if
    exhausted = not advanced and not previousPartial and not pageEvidence.hasRestrictedRows
    emptyConfirmed = resourceValid and seriesValid and items.Count() = 0 and not pageEvidence.hasRestrictedRows
    return {state:"complete", emptyConfirmed:emptyConfirmed, detail:"", rows:rows, replace:replace, changed:changed, acceptedPage:page, exhausted:exhausted, partialAdvanced:false}
end function
function AppendSearchRows(items as Object, group as Dynamic, listField as String, evidence as Object) as Boolean
    if Type(group) <> "roAssociativeArray" then return false
    rows = group[listField]
    if Type(rows) <> "roArray" then return false
    validGroup = rows.Count() = 0
    malformedMember = false
    allowedRows = []
    for each row in rows
        if Type(row) <> "roAssociativeArray"
            malformedMember = true
        else if HasVodSeasonRestrictionShape(row)
            if Type(row.contentId) = "roAssociativeArray" or Type(row.contentId) = "roArray"
                malformedMember = true
            else if IsMergeableVodRow(row)
                if IsLocked(row)
                    ' Una fila bloqueada confirma que la página no está vacía,
                    ' pero nunca se presenta sin autorización.
                    validGroup = true
                    evidence.hasRestrictedRows = true
                else if HasPlayableEpisodeId(row.contentId) and WatchContextId(SafeStr(row.contentId))
                    validGroup = true
                    allowedRows.Push(row)
                else
                    malformedMember = true
                end if
            end if
        end if
    end for
    uniqueRows = []
    MergeVodPageRows(uniqueRows, allowedRows)
    for each row in uniqueRows
        ' La etiqueta del resultado pertenece a búsqueda, no al dato del
        ' proveedor. Dos grupos pueden referir el mismo objeto de origen.
        resultRow = {}
        resultRow.Append(row)
        resultRow["_searchResultKind"] = listField
        items.Push(resultRow)
    end for
    return validGroup and not malformedMember
end function
sub OnSearchErr(event as Object)
    if not TakeOwnedSearchTask(event) then return
    page = m.searchPendingPage
    if page = invalid then page = 1
    m.searchPendingPage = invalid
    if Api_LicenseGone(event.GetData()) then return
    FinishSearchPageFailure(page, event.GetData())
end sub

sub FinishSearchPageFailure(page as Integer, detail as Dynamic)
    m.searchPendingPage = invalid
    if page = 1 and m.searchPartialPageAdvanced <> true
        SetGridError("search", detail)
    else
        m.searchPageFailed = true
        RenderHeader()
    end if
    RenderCategories()
end sub

function SearchRowKey(row as Object) as String
    contentId = SafeStr(row.contentId)
    if contentId = "" then return FormatJson([row._searchResultKind, row])
    return FormatJson([row._searchResultKind, contentId])
end function

sub MergeSearchPageRows(previous as Object, incoming as Object)
    seen = {}
    seen.SetModeCaseSensitive()
    for each row in previous
        seen[SearchRowKey(row)] = true
    end for
    for each row in incoming
        key = SearchRowKey(row)
        if not seen.DoesExist(key)
            previous.Push(row)
            seen[key] = true
        end if
    end for
end sub

function SearchSnapshotAvailable() as Boolean
    entry = m.searchSnapshot
    if entry = invalid then return false
    scope = CurrentWatchScope()
    context = CurrentPortalCatalogContext()
    if not IsWatchScope(scope) or entry.scope <> scope or context = invalid or entry.catalogContext <> context
        m.searchSnapshot = invalid
        m.lastSearch = invalid
        return false
    end if
    return true
end function

function UniqueSearchFocusIndex(rows as Object, key as String) as Integer
    if key = "" then return -1
    found = -1
    for i = 0 to rows.Count() - 1
        if SearchRowKey(rows[i]) = key
            if found >= 0 then return -1
            found = i
        end if
    end for
    return found
end function

sub RememberSearchNavigation()
    previous = m.searchSnapshot
    m.searchSnapshot = invalid
    scope = CurrentWatchScope()
    context = CurrentPortalCatalogContext()
    if not IsWatchScope(scope) or m.searchViewScope <> scope or context = invalid or m.searchViewCatalogContext <> context then return
    term = SafeStr(m.searchQuery)
    if term.Trim() = "" or Len(term) > 128 or m.rawItems = invalid then return
    now = CreateObject("roDateTime").AsSeconds()
    at = now
    if previous <> invalid
        if previous.scope = scope and previous.catalogContext = context and previous.query = term then at = previous.at
    end if
    snapshot = {scope:scope,catalogContext:context,query:term,alternateQuery:m.searchAlternateQuery,at:at,typeFilter:SearchTypeFilterValue(),page:m.searchPage,exhausted:m.searchExhausted,failed:m.searchPageFailed,partial:m.searchPartialPageAdvanced,state:m.gridState,focusKey:"",offset:m.rowOffset}
    if m.searchTask <> invalid
        snapshot.failed = true
        if m.rawItems.Count() = 0 then snapshot.state = "error"
    end if
    encoded = ""
    if m.rawItems.Count() <= 128
        projected = []
        complete = true
        for each row in m.rawItems
            item = VodCacheMetadataRow(row,false)
            if item = invalid or not IsMergeableVodRow(row) or not HasPlayableEpisodeId(row.contentId) or not WatchContextId(SafeStr(row.contentId))
                complete = false
                exit for
            end if
            if row._searchResultKind <> "resourceList" and row._searchResultKind <> "seriesList"
                complete = false
                exit for
            end if
            item._searchResultKind = row._searchResultKind
            projected.Push(item)
        end for
        if complete then encoded = FormatJson(projected)
    end if
    if Len(encoded) = 0 or Len(encoded) > 131072
        ' Mantener la consulta, no truncar resultados ni simular agotamiento.
        snapshot.alternateQuery = invalid
        snapshot.rowsJson = "[]"
        snapshot.page = 0
        snapshot.exhausted = false
        snapshot.partial = false
        snapshot.failed = true
        snapshot.state = "error"
    else
        snapshot.rowsJson = encoded
        if m.items <> invalid and m.gridIdx >= 0 and m.gridIdx < m.items.Count()
            row = m.items[m.gridIdx]
            id = SafeStr(row.contentId)
            if WatchContextId(id)
                key = SearchRowKey(row)
                if UniqueSearchFocusIndex(m.items,key) = m.gridIdx and UniqueSearchFocusIndex(m.rawItems,key) >= 0 then snapshot.focusKey = key
            end if
        end if
    end if
    if scope = CurrentWatchScope() and context = CurrentPortalCatalogContext() then m.searchSnapshot = snapshot
end sub

function RestoreSearchNavigation() as Boolean
    if not SearchSnapshotAvailable() then return false
    entry = m.searchSnapshot
    now = CreateObject("roDateTime").AsSeconds()
    expired = entry.at = invalid
    if not expired then expired = now < entry.at or now - entry.at >= 120
    if expired
        entry.alternateQuery = invalid
        entry.rowsJson = "[]"
        entry.page = 0
        entry.exhausted = false
        entry.partial = false
        entry.failed = true
        entry.state = "error"
        entry.focusKey = ""
        entry.offset = 0
    end if
    rows = ParseJson(entry.rowsJson)
    if Type(rows) <> "roArray" then return false
    allowed = []
    for each row in rows
        if IsMergeableVodRow(row) and (row._searchResultKind = "resourceList" or row._searchResultKind = "seriesList")
            if HasVodSeasonRestrictionShape(row) and not IsLocked(row) and HasPlayableEpisodeId(row.contentId) and WatchContextId(SafeStr(row.contentId)) then allowed.Push(row)
        end if
    end for
    if entry.scope <> CurrentWatchScope() or entry.catalogContext <> CurrentPortalCatalogContext() then return false
    m.searchViewScope = entry.scope
    m.searchViewCatalogContext = entry.catalogContext
    m.searchViewScopeBound = true
    m.searchQuery = entry.query
    m.searchAlternateQuery = entry.alternateQuery
    m.lastSearch = entry.query
    m.searchTypeFilter = entry.typeFilter
    m.searchTypeFilter = SearchTypeFilterValue()
    m.searchTypeCursor = SearchTypeFilterIndex()
    m.searchPage = entry.page
    m.searchPendingPage = invalid
    m.searchPageFailed = entry.failed
    m.searchPartialPageAdvanced = entry.partial
    m.searchExhausted = entry.exhausted
    m.rawItems = allowed
    m.items = []
    m.gridIdx = 0
    m.rowOffset = 0
    m.vodTotal = invalid
    ApplyVodFilter(false)
    index = UniqueSearchFocusIndex(m.items,entry.focusKey)
    if index >= 0
        m.gridIdx = index
        m.rowOffset = entry.offset
        EnsureRowVisible()
    end if
    if entry.state = "error" and allowed.Count() = 0
        m.searchPageFailed = false
        m.gridState = "error"
        m.gridErrorScope = "search"
        m.errorDetail = "Búsqueda: carga interrumpida. OK para reintentar."
        if expired then m.errorDetail = "Búsqueda: resultados vencidos. OK para actualizar."
    end if
    m.region = "grid"
    m.pendingEnter = false
    m.tileGridSignature = ""
    return true
end function

sub ClearRetiredSearchView()
    ' Un cambio de contexto retira también la ficha y el renderer que la
    ' búsqueda abrió; reiniciar resultados dentro del mismo ámbito no lo hace.
    ownerChanged = SearchViewContextChanged()
    restoreFocus = false
    RetireSearchTask()
    if ownerChanged
        m.vodPlaybackScope = invalid
        m.lastVodPlaybackItem = invalid
        m.vodRetrySnapshot = invalid
        m.vodErrorActive = false
        m.vodErrorDetail = invalid
        if m.player <> invalid then m.player.episodeNavigation = {}
        if m.pinDlg <> invalid or m.pinVodDetailOwner <> invalid or m.vodDetailPinGrant <> invalid then RetirePinContext()
        if m.codecWarningDlg <> invalid then RetireCodecWarning()
        if m.vodDetailMode <> invalid and m.vodDetailMode <> ""
            restoreFocus = true
            CloseVodDetail(false)
        end if
        if m.player <> invalid
            if m.player.visible or m.vodRetainedDetail <> invalid
                restoreFocus = true
                ClosePlayer(false)
            end if
        end if
        m.vodDetailItem = invalid
        m.vodDetailData = invalid
        m.vodDetailSeries = invalid
        m.vodDetailSeriesData = invalid
        m.vodDetailSeasons = []
        m.vodDetailLoading = false
    end if
    m.searchSnapshot = invalid
    m.searchViewScope = invalid
    m.searchViewCatalogContext = invalid
    m.searchViewScopeBound = false
    m.searchQuery = ""
    m.searchAlternateQuery = invalid
    m.searchTypeFilter = "all"
    m.searchTypeCursor = 0
    m.lastSearch = invalid
    m.searchPage = 0
    m.searchPendingPage = invalid
    m.searchPageFailed = false
    m.searchPartialPageAdvanced = false
    m.searchExhausted = true
    m.rawItems = []
    m.items = []
    m.gridIdx = 0 : m.rowOffset = 0
    m.gridState = "empty"
    m.region = "search_entry"
    m.tileGridSignature = ""
    RenderHeader() : RenderCategories() : RenderGrid()
    if restoreFocus and m.top <> invalid
        if m.top.visible = true then m.top.SetFocus(true)
    end if
end sub

function SearchTypeFilterValue() as String
    if m.searchTypeFilter = "movies" then return "movies"
    if m.searchTypeFilter = "series" then return "series"
    return "all"
end function

function SearchTypeFilterIndex() as Integer
    mode = SearchTypeFilterValue()
    if mode = "movies" then return 1
    if mode = "series" then return 2
    return 0
end function

sub RenderSearchTypeTabs()
    if m.searchScreen = invalid then return
    hasQuery = m.searchViewScopeBound = true and not SearchViewContextChanged() and SafeStr(m.searchQuery).Trim() <> ""
    selected = SearchTypeFilterIndex()
    cursor = m.searchTypeCursor
    if cursor = invalid then cursor = selected
    m.searchScreen.CallFunc("PresentSearchControls", {hasQuery:hasQuery,selected:selected,cursor:cursor,region:m.region,state:m.gridState})
end sub

function HandleSearchTypeKey(key as String) as Boolean
    if m.region = "search_entry"
        if key = "OK"
            ShowSearchDialog()
        else if key = "left" or key = "back"
            m.region = "nav"
            RenderRail() : RenderCategories() : RenderGrid()
        else if key = "right" or key = "down"
            if m.searchViewScopeBound = true and not SearchViewContextChanged() and SafeStr(m.searchQuery).Trim() <> ""
                m.region = Tern(key = "right", "search_filters", "grid")
                m.searchTypeCursor = SearchTypeFilterIndex()
                RenderCategories() : RenderGrid()
            end if
        else
            return false
        end if
        return true
    end if
    if m.searchViewScopeBound <> true then return false
    if SearchViewContextChanged()
        ClearRetiredSearchView()
        return true
    end if
    if m.searchViewCatalogContext = invalid then return false
    if m.searchViewScope <> invalid and not IsWatchScope(m.searchViewScope) then return false
    if m.region = "grid"
        if key = "up" and m.rowOffset = 0 and m.gridIdx < GRID_COLS()
            m.searchTypeCursor = SearchTypeFilterIndex()
            m.region = "search_filters"
            RenderCategories() : RenderGrid()
            return true
        end if
        return false
    end if
    if m.region <> "search_filters" then return false
    if key = "left" or key = "right"
        cursor = m.searchTypeCursor
        if cursor = invalid then cursor = SearchTypeFilterIndex()
        if key = "left" and cursor = 0
            m.region = "search_entry"
            RenderCategories() : RenderGrid()
            return true
        end if
        if key = "left" and cursor > 0 then cursor--
        if key = "right" and cursor < 2 then cursor++
        m.searchTypeCursor = cursor
        RenderCategories()
    else if key = "OK"
        modes = ["all", "movies", "series"]
        cursor = m.searchTypeCursor
        if cursor = invalid or cursor < 0 or cursor > 2 then return true
        oldState = m.gridState
        m.searchTypeFilter = modes[cursor]
        ApplyVodFilter(true)
        if oldState = "loading" and m.rawItems.Count() = 0 then m.gridState = "loading"
        if oldState = "error" and m.rawItems.Count() = 0 then m.gridState = "error"
        m.region = "grid"
        RenderCategories() : RenderGrid()
    else if key = "down" or key = "back"
        m.region = "grid"
        RenderCategories() : RenderGrid()
    end if
    return true
end function

' Las sugerencias son exclusivamente títulos reales del historial local
' admitido, no tendencias ni recomendaciones del proveedor.
function HistorySearchSuggestions() as Object
    terms = []
    scope = CurrentWatchScope()
    if not IsWatchScope(scope) then return terms
    for each row in HistoryItems()
        if Type(row) = "roAssociativeArray" and row._historyKind = "vod" and row._historyScope = scope
            if row._historySeriesMode <> true and (row._homeContinueScope = invalid or row._homeContinueScope = scope)
                if HasVodSeasonRestrictionShape(row) and not IsLocked(row) and WatchContextId(row.contentId)
                    term = HistoryDescriptorText(row.name,96)
                    if term = invalid then term = HistoryDescriptorText(row.title,96)
                    if term <> invalid and term <> row.contentId
                        duplicate = false
                        for each existing in terms
                            if LCase(existing) = LCase(term) then duplicate = true
                        end for
                        if not duplicate then terms.Push(term)
                        if terms.Count() >= 3 then exit for
                    end if
                end if
            end if
        end if
    end for
    if CurrentWatchScope() <> scope then return []
    return terms
end function

sub ShowHistorySearchSuggestions(target as Dynamic)
    scope = CurrentWatchScope()
    catalogContext = CurrentPortalCatalogContext()
    if not IsWatchScope(scope) or m.historySearchDialog <> invalid then return
    terms = HistorySearchSuggestions()
    if terms.Count() = 0 then return
    scene = m.top.GetScene()
    if scene = invalid then return
    dlg = CreateObject("roSGNode", "StandardMessageDialog")
    if dlg = invalid then return
    labels = []
    for each term in terms
        labels.Push(term)
    end for
    labels.Push("Cancelar")
    dlg.title = "Buscar desde tu historial"
    dlg.message = ["Títulos de tu historial local. Elige uno para buscarlo."]
    dlg.buttons = labels
    if not dlg.ObserveField("buttonSelected","OnHistorySearchSuggestionEvent") or not dlg.ObserveField("wasClosed","OnHistorySearchSuggestionEvent")
        dlg.UnobserveField("buttonSelected")
        dlg.UnobserveField("wasClosed")
        return
    end if
    if scope <> CurrentWatchScope() or catalogContext <> CurrentPortalCatalogContext()
        dlg.UnobserveField("buttonSelected")
        dlg.UnobserveField("wasClosed")
        ShowUiNotice("La conexión cambió. Vuelve a buscar.")
        return
    end if
    m.historySearchDialog = {dialog:dlg,scope:scope,catalogContext:catalogContext,origin:m.navIdx,target:target,terms:terms}
    scene.dialog = dlg
end sub

sub RetireHistorySearchSuggestions()
    owner = m.historySearchDialog
    m.historySearchDialog = invalid
    if owner = invalid then return
    owner.dialog.UnobserveField("buttonSelected")
    owner.dialog.UnobserveField("wasClosed")
    scene = m.top.GetScene()
    if scene <> invalid and scene.dialog <> invalid and owner.dialog.IsSameNode(scene.dialog) then scene.dialog = invalid
    owner.dialog.close = true
end sub

sub OnHistorySearchSuggestionEvent(event as Object)
    owner = m.historySearchDialog
    sender = event.GetRoSGNode()
    if owner = invalid or sender = invalid or not owner.dialog.IsSameNode(sender) then return
    if event.GetField() = "wasClosed" and event.GetData() <> true then return
    scene = m.top.GetScene()
    if scene = invalid or (scene.dialog <> invalid and not owner.dialog.IsSameNode(scene.dialog))
        RetireHistorySearchSuggestions()
        return
    end if
    term = invalid
    if event.GetField() = "buttonSelected"
        selected = event.GetData()
        if (Type(selected) = "Integer" or Type(selected) = "roInt") and selected >= 0 and selected < owner.terms.Count() then term = owner.terms[selected]
    end if
    RetireHistorySearchSuggestions()
    if owner.origin <> m.navIdx or m.top.visible <> true then return
    m.top.SetFocus(true)
    if owner.scope <> CurrentWatchScope() or owner.catalogContext <> CurrentPortalCatalogContext()
        ShowUiNotice("La conexión cambió. Vuelve a buscar.")
        return
    end if
    if term = invalid then return
    if owner.target <> invalid
        if owner.target < 0 or owner.target >= m.NAV.Count() then return
        if m.NAV[owner.target].id <> "search" then return
    end if
    ' Un borrado del historial o cambio de autorización invalida el título.
    admitted = false
    for each current in HistorySearchSuggestions()
        if current = term then admitted = true
    end for
    if not admitted then return
    preserveType = (m.searchPage <> invalid and m.searchPage > 0 and m.searchQuery = term)
    CommitSearchDialogTerm(term,owner.target,preserveType)
end sub
