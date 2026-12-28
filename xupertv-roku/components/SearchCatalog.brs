sub RetireSearchTask()
    previousTask = m.searchTask
    m.searchTask = invalid
    if previousTask <> invalid then previousTask.control = "STOP"
end sub
function TakeOwnedSearchTask(event as Object) as Boolean
    if m.NAV[m.navIdx].id <> "search" then return false
    sender = event.GetRoSGNode()
    if sender = invalid or m.searchTask = invalid then return false
    if not m.searchTask.IsSameNode(sender) then return false
    m.searchTask = invalid
    return true
end function
sub RunSearch(term as String)
    if m.NAV[m.navIdx].id <> "search" then return
    RetireSearchTask()
    m.lastSearch = term
    m.region = "grid"
    m.gridIdx = 0
    m.rowOffset = 0
    m.rawItems = []
    m.items = []
    m.gridState = "loading"
    m.sectionTitle.text = "Buscar: " + term
    RenderHeader() : RenderRail() : RenderGrid()
    m.searchTask = Api_OpTask("search", { value: term, page: 1 })
    if m.searchTask = invalid
        SetGridError("search", "operation_unavailable") : return
    end if
    searchTask = m.searchTask
    responseObserved = searchTask.ObserveField("rawResp", "OnSearchResp")
    errorObserved = searchTask.ObserveField("error", "OnSearchErr")
    if responseObserved <> true or errorObserved <> true
        m.searchTask = invalid
        searchTask.UnobserveField("rawResp")
        searchTask.UnobserveField("error")
        searchTask.control = "STOP"
        SetGridError("search", "operation_unavailable")
        return
    end if
    searchTask.control = "RUN"
end sub
sub OnSearchResp(event as Object)
    if not TakeOwnedSearchTask(event) then return
    raw = event.GetData()
    data = Api_ParseOp(raw)
    if Type(data) <> "roAssociativeArray"
        SetGridError("search", "invalid_response")
        return
    end if
    items = []
    resourceValid = AppendSearchRows(items, data.resourceResult, "resourceList")
    seriesValid = AppendSearchRows(items, data.seriesResult, "seriesList")
    malformedGroup = (data.DoesExist("resourceResult") and not resourceValid) or (data.DoesExist("seriesResult") and not seriesValid)
    if malformedGroup and items.Count() = 0
        SetGridError("search", "invalid_response")
        return
    end if
    m.rawItems = items
    m.gridIdx = 0
    m.rowOffset = 0
    ApplyVodFilter(false)
    RenderHeader() : RenderGrid()
end sub
function AppendSearchRows(items as Object, group as Dynamic, listField as String) as Boolean
    if Type(group) <> "roAssociativeArray" then return false
    rows = group[listField]
    if Type(rows) <> "roArray" then return false
    validGroup = rows.Count() = 0
    allowedRows = []
    for each row in rows
        if IsMergeableVodRow(row)
            validGroup = true
            if not IsLocked(row) then allowedRows.Push(row)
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
    if Api_LicenseGone(event.GetData()) then return
    SetGridError("search", event.GetData())
end sub
