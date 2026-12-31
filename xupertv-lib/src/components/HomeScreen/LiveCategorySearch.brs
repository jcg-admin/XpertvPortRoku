' El filtro conserva índices del catálogo original; no cambia su propietario
' ni los índices que utiliza el reproductor para sintonizar.
function LiveCategorySearchOwner() as Dynamic
    if m.NAV[m.navIdx].id <> "vivo" or m.gridState <> "ready" then return invalid
    if m.catIdx < 0 or m.catIdx >= m.categories.Count() then return invalid
    provider = CurrentPortalCatalogContext()
    if provider = invalid then return invalid
    ' La búsqueda es local y efímera; no exige identidad de persistencia.
    scope = CurrentWatchScope()
    if not IsWatchScope(scope) then scope = invalid
    return FormatJson([provider,scope,GetCatId(m.categories[m.catIdx])])
end function

function LiveCategorySearchActive() as Boolean
    if m.liveSearch = invalid then return false
    owner = LiveCategorySearchOwner()
    return owner <> invalid and m.liveSearch.owner = owner and m.liveSearch.query <> ""
end function

function LiveCategorySearchProjection() as Object
    rows = []
    indices = []
    cursor = -1
    query = ""
    if LiveCategorySearchActive() then query = m.liveSearch.query
    for i = 0 to m.items.Count() - 1
        row = m.items[i]
        if query = "" or Instr(1,LCase(SafeStr(row.name)),LCase(query)) > 0
            if i = m.gridIdx then cursor = rows.Count()
            rows.Push(row)
            indices.Push(i)
        end if
    end for
    offset = m.rowOffset
    if query <> ""
        offset = 0
        if cursor >= 0 then offset = CatalogViewportOffset(cursor,m.liveSearch.offset,11)
    end if
    return {rows:rows,indices:indices,cursor:cursor,offset:offset,query:query}
end function

function LiveCategorySearchFocus(region as String, result as Object) as Boolean
    if region = "live_search" then return true
    return (region = "grid" or region = "grid_fav") and result.query <> "" and result.cursor < 0
end function

sub ClearLiveCategoryFilter()
    if LiveCategorySearchActive()
        original = m.liveSearch.original
        found = -1
        for i = 0 to m.items.Count() - 1
            if SafeStr(m.items[i].channelCode) = original
                if found >= 0 then found = -1 : exit for
                found = i
            end if
        end for
        if found >= 0
            m.gridIdx = found
            m.rowOffset = CatalogViewportOffset(found,m.liveSearch.originalOffset,11)
        end if
        m.liveSearch.lastQuery = m.liveSearch.query
        m.liveSearch.query = ""
    end if
    m.region = "grid"
end sub

sub ApplyLiveCategorySearch(term as String)
    owner = LiveCategorySearchOwner()
    if owner = invalid then return
    term = Left(term.Trim(),128)
    if term = ""
        ClearLiveCategoryFilter()
        RenderGrid()
        return
    end if
    if not LiveCategorySearchActive()
        original = ""
        if m.gridIdx >= 0 and m.gridIdx < m.items.Count() then original = SafeStr(m.items[m.gridIdx].channelCode)
        m.liveSearch = {owner:owner,original:original,originalOffset:m.rowOffset,offset:0}
    end if
    m.liveSearch.query = term
    m.liveSearch.lastQuery = term
    result = LiveCategorySearchProjection()
    m.region = "live_search"
    if result.indices.Count() > 0
        if result.cursor < 0 then m.gridIdx = result.indices[0]
        m.liveSearch.offset = 0
        m.region = "grid"
    end if
    RenderGrid()
end sub

sub ShowLiveCategorySearch()
    owner = LiveCategorySearchOwner()
    if owner = invalid or m.liveSearchDialog <> invalid then return
    dlg = CreateObject("roSGNode","KeyboardDialog")
    if dlg = invalid then return
    dlg.title = "Buscar canales en esta categoría"
    dlg.buttons = ["Buscar","Cancelar"]
    if m.liveSearch <> invalid and m.liveSearch.owner = owner
        dlg.text = SafeStr(m.liveSearch.lastQuery)
    end if
    buttonObserved = dlg.ObserveField("buttonSelected","OnLiveCategorySearchButton")
    closeObserved = dlg.ObserveField("wasClosed","OnLiveCategorySearchClosed")
    if buttonObserved <> true or closeObserved <> true
        dlg.UnobserveField("buttonSelected")
        dlg.UnobserveField("wasClosed")
        return
    end if
    m.liveSearchDialog = {node:dlg,owner:owner,accepted:false}
    m.top.GetScene().dialog = dlg
end sub

sub OnLiveCategorySearchButton(event as Object)
    owner = m.liveSearchDialog
    if owner = invalid then return
    node = event.GetRoSGNode()
    if node = invalid or not owner.node.IsSameNode(node) then return
    button = event.GetData()
    if button <> 0 and button <> 1 then return
    owner.accepted = button = 0
    node.close = true
end sub

sub OnLiveCategorySearchClosed(event as Object)
    if event.GetData() <> true then return
    owner = m.liveSearchDialog
    if owner = invalid then return
    node = event.GetRoSGNode()
    if node = invalid or not owner.node.IsSameNode(node) then return
    m.liveSearchDialog = invalid
    node.UnobserveField("buttonSelected")
    node.UnobserveField("wasClosed")
    scene = m.top.GetScene()
    if scene = invalid then return
    if scene.dialog <> invalid and not node.IsSameNode(scene.dialog) then return
    if owner.owner <> LiveCategorySearchOwner() then return
    m.top.SetFocus(true)
    if owner.accepted then ApplyLiveCategorySearch(SafeStr(node.text))
end sub

sub RetireLiveCategorySearchDialog()
    owner = m.liveSearchDialog
    m.liveSearchDialog = invalid
    if owner <> invalid
        owner.node.UnobserveField("buttonSelected")
        owner.node.UnobserveField("wasClosed")
        owner.node.close = true
    end if
end sub

function HandleLiveCategorySearchKey(key as String) as Boolean
    if m.region <> "grid" and m.region <> "grid_fav" and m.region <> "live_search" then return false
    active = LiveCategorySearchActive()
    if m.region = "live_search" or active
        result = LiveCategorySearchProjection()
    else
        result = {query:"",cursor:m.gridIdx}
    end if
    if LiveCategorySearchFocus(m.region,result)
        if key = "OK"
            ShowLiveCategorySearch()
        else if key = "back" or key = "left"
            ClearLiveCategoryFilter()
            RenderGrid()
        else if key = "down"
            if result.indices.Count() > 0
                if result.cursor < 0 then m.gridIdx = result.indices[0]
                m.region = "grid"
                RenderGrid()
            end if
        end if
        return true
    end if
    if not active and key <> "up" then return false
    if LiveCategorySearchOwner() = invalid then return false
    if not active then result = LiveCategorySearchProjection()
    if key = "up" and (result.cursor <= 0)
        m.region = "live_search"
        RenderGrid()
        return true
    end if
    if not active then return false
    if key = "back"
        ClearLiveCategoryFilter()
        RenderGrid()
        return true
    end if
    if key = "up" or key = "down"
        nextIndex = result.cursor
        if key = "down" then nextIndex++
        if key = "up" then nextIndex--
        if nextIndex >= 0 and nextIndex < result.indices.Count()
            m.gridIdx = result.indices[nextIndex]
            m.liveSearch.offset = CatalogViewportOffset(nextIndex,result.offset,11)
            RenderGrid()
        end if
        return true
    end if
    return false
end function
