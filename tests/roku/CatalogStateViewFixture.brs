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
sub MakeLiveBrowser()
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
    print "FAILURES=";m.failures
end sub
