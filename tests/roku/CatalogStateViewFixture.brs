function CurrentWatchScope() as Dynamic
    return invalid
end function

function NewVisual(kind as String) as Object
    return {kind:kind, children:[], CreateChild:CreateVisual, GetChildren:VisualChildren, RemoveChildren:RemoveVisuals, CallFunc:RecordCall}
end function
function CreateVisual(kind as String) as Object
    child = NewVisual(kind)
    m.children.Push(child)
    return child
end function
function VisualChildren(count as Integer, start as Integer) as Object
    return m.children
end function
sub RemoveVisuals(children as Object)
    m.children = []
end sub
sub RecordCall(name as String, config as Object)
    m.called = name
    m.config = config
end sub
function ThemeFont(size as Integer, bold as Boolean) as String
    return "fixture-font"
end function
function VisRows() as Integer
    return 2
end function
function IsFavCat(category as Object) as Boolean
    return false
end function
sub RenderHeader()
end sub
sub MakeTileGrid(isPoster as Boolean)
    m.readyProjection = isPoster
end sub
function CanRetainLivePreview() as Boolean
    return false
end function
function HasRetainedLiveCategoryStatus() as Boolean
    return false
end function
sub MakeLiveBrowser(categoryStatus = "" as String)
end sub
sub MakeLockedState()
end sub
sub MakeNoHevcState()
end sub
function HasCatalogModel(state as String) as Boolean
    if m.gridArea.children.Count() <> 1 then return false
    view = m.gridArea.children[0]
    return view.kind = "CatalogStateView" and view.called = "PresentCatalogState" and view.config <> invalid and view.config.state = state
end function
function HasLabel(group as Object, text as String) as Boolean
    for each node in group.children
        if node.text = text or HasLabel(node, text) then return true
    end for
    return false
end function
sub Main()
    m.failures = 0
    m.NAV = [{id:"vod"}]
    m.navIdx = 0
    m.catIdx = 0
    m.categories = []
    m.gridArea = NewVisual("Group")
    m.items = [{contentId:"retained"}]
    m.rawItems = m.items
    m.gridIdx = 0
    m.rowOffset = 2
    m.errorDetail = "Synthetic error"
    for each state in ["loading", "empty", "error"]
        m.gridState = state
        RenderGrid()
        check_value("Catalog renderer delegates state: " + state, true, HasCatalogModel(state))
    end for
    check_value("Partial presentation does not erase rows or change focus", true, m.items[0].contentId = "retained" and m.rawItems.Count() = 1 and m.gridIdx = 0 and m.rowOffset = 2)
    m.gridState = "ready"
    RenderGrid()
    check_value("Ready VOD still uses the existing grid renderer", true, m.readyProjection)
    m.top = NewVisual("CatalogStateView")
    PresentCatalogState({state:"error", isLive:false, errorDetail:"Synthetic error"})
    check_value("Error view retains the detail and explicit retry labels", true, HasLabel(m.top, "Synthetic error") and HasLabel(m.top, "Reintentar  .  OK"))
    m.top = NewVisual("CatalogStateView")
    PresentCatalogState({state:"loading", tileHeight:POSTER_TILE_H(), visibleRows:2})
    check_value("Loading view retains skeletons and a loading label", true, m.top.children.Count() = GRID_COLS() * 2 + 1 and HasLabel(m.top, "Cargando..."))
    PresentCatalogState({state:"empty", isFavorites:true, isHistory:false})
    check_value("Reusing the view replaces the previous loading visuals", false, HasLabel(m.top, "Cargando..."))
    check_value("Empty Favorites keeps its own instructions", true, HasLabel(m.top, "Tu lista de Favoritos está vacía"))
    if IncludeFilterEntry()
        CheckFilteredCatalogCopy()
        CheckSearchTypeEmptyCopy()
        CheckLiveLoadingLayout()
        if IncludeViewportEntry() then CheckEffectiveCatalogViewport()
    end if
    print "FAILURES=";m.failures
end sub

function SafeStr(value as Dynamic) as String
    if value = invalid then return ""
    return value.ToStr()
end function
function VodCodecForItem(item as Object) as String
    return item.fixtureCodec
end function
sub VodFilterPref_Save(filter as String)
end sub
sub ShowUiNotice(message as String)
end sub
function VodFilterLabel() as String
    return m.vodFilter
end function
sub EnsureRowVisible()
end sub
sub MaybeLoadMoreVod()
end sub
sub CheckFilteredCatalogCopy()
    m.NAV = [{id:"search"}]
    m.navIdx = 0
    m.player = {visible:false}
    m.vodDetailMode = ""
    m.vodFilter = "all"
    m.region = "grid"
    m.gridState = "ready"
    m.rawItems = [{contentId:"retained", fixtureCodec:"H.265/HEVC"}]
    m.items = m.rawItems
    HandleRemoteKey("options")
    check_value("Options keeps results behind a filter that hides all rows", true, m.gridState = "empty" and m.items.Count() = 0 and m.rawItems.Count() = 1 and m.region = "grid")
    m.top = NewVisual("CatalogStateView")
    PresentCatalogState(m.gridArea.children[0].config)
    if IncludeSearchCodecRecovery()
        check_value("Filtered empty search is not announced as an empty catalog", true, HasLabel(m.top, "Sin coincidencias con el filtro de códec") and HasLabel(m.top, "Presiona OK para cambiar el filtro global de códec a Todas.") and not HasLabel(m.top, "Sin contenido por aquí"))
    else
        check_value("Filtered empty search is not announced as an empty catalog", true, HasLabel(m.top, "Sin coincidencias con el filtro actual") and not HasLabel(m.top, "Sin contenido por aquí"))
    end if
    HandleRemoteKey("options")
    HandleRemoteKey("options")
    check_value("Returning to all codecs restores retained rows and grid focus", true, m.gridState = "ready" and m.region = "grid" and m.items[m.gridIdx].contentId = "retained")
end sub


sub CheckLiveLoadingLayout()
    m.top = NewVisual("CatalogStateView")
    PresentCatalogState({state:"loading", isLive:true})
    panel = m.top.children[0]
    background = panel.children[0]
    layout = panel.children[1]
    centered = false
    bounded = false
    if layout.kind = "LayoutGroup"
        centered = layout.layoutDirection = "horiz" and layout.horizAlignment = "center" and layout.vertAlignment = "center" and layout.translation[0] * 2 = background.width and layout.translation[1] * 2 = background.height
        if layout.children.Count() = 2
            bounded = layout.children[0].kind = "LoadingIndicator" and layout.children[1].text = "Cargando canales…" and layout.children[1].width < background.width / 2
        end if
    end if
    check_value("Live loading row centered in its own panel", true, centered)
    check_value("Live loading spinner and message share one bounded row", true, bounded)
    spinner = m.liveLoadingIndicator
    check_value("Live loading spinner starts", "start", spinner.control)
    PresentCatalogState({state:"empty", isFavorites:true, isHistory:false})
    check_value("Live loading spinner retires on state replacement", true, spinner.control = "stop" and m.liveLoadingIndicator = invalid and not HasLabel(m.top, "Cargando canales…"))
end sub

sub CheckSearchTypeEmptyCopy()
    m.NAV = [{id:"search"}] : m.navIdx = 0
    m.searchQuery = "synthetic query"
    m.searchTypeFilter = "series"
    m.rawItems = [{contentId:"movie",_searchResultKind:"resourceList"}]
    m.items = [] : m.gridState = "empty"
    RenderGrid()
    m.top = NewVisual("CatalogStateView")
    PresentCatalogState(m.gridArea.children[0].config)
    check_value("Type-filtered search keeps an actionable distinct empty state", true, HasLabel(m.top, "Sin coincidencias con el tipo actual") and HasLabel(m.top, "Presiona Arriba para cambiar el tipo de resultado."))
    m.rawItems = [{contentId:"series",_searchResultKind:"seriesList"}]
    m.vodFilter = "only_h264"
    RenderGrid()
    m.top = NewVisual("CatalogStateView")
    PresentCatalogState(m.gridArea.children[0].config)
    if IncludeSearchCodecRecovery()
        check_value("Codec-hidden matching type retains the codec-specific empty explanation", true, HasLabel(m.top, "Sin coincidencias con el filtro de códec") and HasLabel(m.top, "Presiona OK para cambiar el filtro global de códec a Todas.") and not HasLabel(m.top, "Sin coincidencias con el tipo actual"))
    else
        check_value("Codec-hidden matching type retains the codec-specific empty explanation", true, HasLabel(m.top, "Sin coincidencias con el filtro actual") and not HasLabel(m.top, "Sin coincidencias con el tipo actual"))
    end if
    m.vodFilter = "all"
    m.rawItems = []
    RenderGrid()
    m.top = NewVisual("CatalogStateView")
    PresentCatalogState(m.gridArea.children[0].config)
    check_value("No returned search rows are not mislabeled as type-filtered", true, HasLabel(m.top, "Sin resultados de búsqueda") and not HasLabel(m.top, "Sin coincidencias con el tipo actual"))
    m.searchTypeFilter = "all"
    if IncludeSearchCodecRecovery()
        m.top = NewVisual("CatalogStateView")
        PresentCatalogState({state:"empty",isFilteredEmpty:true,isSearch:false})
        check_value("Generic catalog filtering retains its distinct explanation without search action", true, HasLabel(m.top, "Sin coincidencias con el filtro actual") and HasLabel(m.top, "Cambia el filtro de códec para ver los títulos disponibles.") and not HasLabel(m.top, "Presiona OK para cambiar el filtro global de códec a Todas."))
    end if
end sub

sub CheckEffectiveCatalogViewport()
    m.NAV = [{id:"vod"}] : m.navIdx = 0
    m.gridState = "empty" : m.rawItems = []
    m.gridArea.translation = [40, 250]
    m.railLayoutWidth = 300
    RenderGrid()
    config = m.gridArea.children[0].config
    check_value("Expanded rail provides exact safe content dimensions", true, config.viewportWidth = 1540 and config.viewportHeight = 790)
    m.railLayoutWidth = 152
    RenderGrid()
    config = m.gridArea.children[0].config
    check_value("Compact rail provides its expanded content width", true, config.viewportWidth = 1688 and config.viewportHeight = 790)
    for each width in [1540, 1688]
        m.top = NewVisual("CatalogStateView")
        PresentCatalogState({state:"empty", viewportWidth:width, viewportHeight:790, isHistory:false, isFavorites:false})
        group = m.top.children[0]
        check_value("Empty title and badge use the effective viewport center", true, group.children[2].width = width and group.children[0].translation[0] * 2 + group.children[0].width = width)
        PresentCatalogState({state:"error", viewportWidth:width, viewportHeight:790, isLive:false,errorDetail:"Synthetic error"})
        group = m.top.children[0]
        check_value("Error and retry use the effective viewport center", true, group.children[2].width = width and group.children[6].translation[0] * 2 + group.children[6].width = width)
    end for
    m.gridState = "loading"
    RenderGrid()
    owner = m.gridArea.children[0]
    ClearGridArea()
    check_value("Non-Live loading retires its owner before removing the grid", true, owner.config.state = "clear")
    m.top = NewVisual("CatalogStateView")
    PresentCatalogState({state:"loading", viewportWidth:1540, viewportHeight:790,tileHeight:POSTER_TILE_H(),visibleRows:2})
    row = m.top.children[GRID_COLS() * 2]
    spinner = m.liveLoadingIndicator
    lastSkeleton = m.top.children[GRID_COLS() * 2 - 1]
    check_value("Catalog loading centers on its viewport and bounds the last skeleton", true, row.translation[0] = 770 and row.translation[1] = 395 and lastSkeleton.translation[0] + lastSkeleton.width <= 1540 and lastSkeleton.translation[1] + lastSkeleton.height <= 790)
    PresentCatalogState({state:"clear"})
    check_value("Catalog clear stops the owned spinner", true, spinner.control = "stop" and m.top.children.Count() = 0)
    m.top = NewVisual("CatalogStateView")
    PresentCatalogState({state:"loading", isLive:true, viewportWidth:1580, viewportHeight:1040})
    panel = m.top.children[0]
    row = panel.children[1]
    check_value("Live loading centers in the actual preview video footprint", true, row.translation[0] = 522 and row.translation[1] = 294 and panel.translation[0] = 40 and panel.translation[1] = 146)
    check_value("Live loading uses a bounded spinner, without an opaque loading bar", true, row.children[0].spinnerSize = 48 and panel.children[0].color = "0x00000000")
end sub
