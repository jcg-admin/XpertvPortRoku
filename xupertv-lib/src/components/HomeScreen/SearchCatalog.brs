sub RetireSearchTask()
    previousTask = m.searchTask
    m.searchTask = invalid
    if previousTask <> invalid
        if m.searchPartialPageAdvanced = true then m.searchPageFailed = true
        previousTask.UnobserveField("rawResp")
        previousTask.UnobserveField("error")
        previousTask.control = "STOP"
    end if
end sub
function TakeOwnedSearchTask(event as Object) as Boolean
    if m.NAV[m.navIdx].id <> "search" then return false
    sender = event.GetRoSGNode()
    if sender = invalid or m.searchTask = invalid then return false
    if not m.searchTask.IsSameNode(sender) then return false
    m.searchTask = invalid
    sender.UnobserveField("rawResp")
    sender.UnobserveField("error")
    return true
end function
sub RunSearch(term as String)
    if m.NAV[m.navIdx].id <> "search" then return
    RetireSearchTask()
    m.lastSearch = term
    m.searchQuery = term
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
    RenderHeader() : RenderRail() : RenderGrid()
    LoadSearchPage(1)
end sub

function RequestMoreSearchResults() as Boolean
    if m.NAV[m.navIdx].id <> "search" or m.searchTask <> invalid then return false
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
    if m.searchPage <> invalid and m.searchPage > 0 and m.searchExhausted <> true and m.items.Count() = 0
        return "Sin coincidencias · OK para cargar más"
    end if
    return ""
end function

sub LoadSearchPage(page as Integer)
    m.searchPendingPage = page
    m.searchPageFailed = false
    m.searchTask = Api_OpTask("search", { value: m.searchQuery, page: page })
    if m.searchTask = invalid
        FinishSearchPageFailure(page, "operation_unavailable") : return
    end if
    searchTask = m.searchTask
    responseObserved = searchTask.ObserveField("rawResp", "OnSearchResp")
    errorObserved = searchTask.ObserveField("error", "OnSearchErr")
    if responseObserved <> true or errorObserved <> true
        m.searchTask = invalid
        searchTask.UnobserveField("rawResp")
        searchTask.UnobserveField("error")
        searchTask.control = "STOP"
        FinishSearchPageFailure(page, "operation_unavailable")
        return
    end if
    searchTask.control = "RUN"
    if page > 1 or m.searchPartialPageAdvanced = true then RenderHeader()
end sub
sub OnSearchResp(event as Object)
    if not TakeOwnedSearchTask(event) then return
    page = m.searchPendingPage
    if page = invalid then page = 1
    m.searchPendingPage = invalid
    raw = event.GetData()
    data = Api_ParseOp(raw)
    if Type(data) <> "roAssociativeArray"
        FinishSearchPageFailure(page, "invalid_response")
        return
    end if
    items = []
    pageEvidence = {hasRestrictedRows:false}
    resourceValid = AppendSearchRows(items, data.resourceResult, "resourceList", pageEvidence)
    seriesValid = AppendSearchRows(items, data.seriesResult, "seriesList", pageEvidence)
    malformedGroup = (data.DoesExist("resourceResult") and not resourceValid) or (data.DoesExist("seriesResult") and not seriesValid)
    if malformedGroup and items.Count() = 0
        FinishSearchPageFailure(page, "invalid_response")
        return
    end if
    keepSelection = page > 1 or m.searchPartialPageAdvanced = true
    if page = 1 and m.searchPartialPageAdvanced <> true
        m.rawItems = items
        m.gridIdx = 0
        m.rowOffset = 0
        if malformedGroup
            m.searchPage = 0
            m.searchExhausted = false
            m.searchPartialPageAdvanced = true
            ApplyVodFilter(false)
            FinishSearchPageFailure(page, "invalid_response")
            RenderGrid()
            return
        end if
        m.searchExhausted = items.Count() = 0 and not pageEvidence.hasRestrictedRows
        m.searchPartialPageAdvanced = false
    else
        previousCount = m.rawItems.Count()
        MergeSearchPageRows(m.rawItems, items)
        advanced = m.rawItems.Count() <> previousCount
        if malformedGroup
            m.searchExhausted = false
            if advanced
                m.searchPartialPageAdvanced = true
                ApplyVodFilter(true)
            end if
            FinishSearchPageFailure(page, "invalid_response")
            if advanced then RenderGrid()
            return
        end if
        m.searchExhausted = not advanced and m.searchPartialPageAdvanced <> true and not pageEvidence.hasRestrictedRows
        m.searchPartialPageAdvanced = false
    end if
    m.searchPage = page
    m.searchPageFailed = false
    ApplyVodFilter(keepSelection)
    RenderHeader() : RenderGrid()
end sub
function AppendSearchRows(items as Object, group as Dynamic, listField as String, evidence as Object) as Boolean
    if Type(group) <> "roAssociativeArray" then return false
    rows = group[listField]
    if Type(rows) <> "roArray" then return false
    validGroup = rows.Count() = 0
    allowedRows = []
    for each row in rows
        if IsMergeableVodRow(row)
            restrictionType = Type(row.restricted)
            lockType = Type(row.isLock)
            if restrictionType <> "roAssociativeArray" and restrictionType <> "roArray" and lockType <> "roAssociativeArray" and lockType <> "roArray"
                validGroup = true
                if IsLocked(row)
                    evidence.hasRestrictedRows = true
                else
                    allowedRows.Push(row)
                end if
            end if
        end if
    end for
    uniqueRows = []
    MergeVodPageRows(uniqueRows, allowedRows)
    for each row in uniqueRows
        row["_searchResultKind"] = listField
        items.Push(row)
    end for
    return validGroup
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
