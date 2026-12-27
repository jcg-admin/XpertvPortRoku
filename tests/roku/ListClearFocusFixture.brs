sub RenderRail()
    m.railRenders += 1
end sub

sub RenderHeader()
end sub

sub RenderGrid()
end sub

sub RefreshFavCategoryLabel()
end sub

sub ClosePlayer()
    m.player.visible = false
end sub

function IsFavCat(cat as Object) as Boolean
    return cat.isFav = true
end function

sub ConfigureList(section as String, region as String)
    m.region = region
    m.NAV = [{id: "home"}, {id: section}, {id: "settings"}]
    m.navIdx = 1
    m.navCursor = 2
    m.catIdx = 0
    m.categories = [{isFav: true}]
    m.items = [{name: "synthetic"}]
    m.gridIdx = 0
    m.rowOffset = 0
    m.gridState = "ready"
    m.player = {visible: false}
    m.railRenders = 0
end sub

sub Main()
    m.failures = 0
    ConfigureList("history", "grid")
    ClearHistoryMemory()
    check_value("Cleared History returns selection to rail", "nav", m.region)
    check_value("History rail highlights active section", 1, m.navCursor)
    check_value("History no longer has rows", 0, m.items.count())
    ConfigureList("favs", "grid_fav")
    ClearFavoritesMemory()
    check_value("Cleared Favorites returns selection to rail", "nav", m.region)
    check_value("Favorites no longer has rows", 0, m.items.count())
    ConfigureList("vivo", "cats")
    ClearFavoritesMemory()
    check_value("Live category selection stays usable", "cats", m.region)
    ConfigureList("history", "nav")
    ClearHistoryMemory()
    check_value("Existing rail choice remains unchanged", 2, m.navCursor)
    ConfigureList("movies", "grid")
    ClearHistoryMemory()
    check_value("Other grids retain content", 1, m.items.count())
    CheckClearedHistoryCache()
    print "FAILURES="; m.failures
end sub

function FinishedProbeNode() as Object
    return m.node
end function
function FinishedProbeValue() as Boolean
    return true
end function
function SameHistoryProbe(other as Object) as Boolean
    return m.identity = other.identity
end function
function ItemCode(item as Object) as String
    return item.contentId
end function
function SafeStr(value as Dynamic) as String
    if value = invalid then return ""
    return value
end function
function VodCodecForItem(item as Object) as String
    return "H.264/AVC"
end function
function CatalogViewportOffset(row as Integer, offset as Integer, visible as Integer) as Integer
    return offset
end function
function GRID_COLS() as Integer
    return 4
end function
function VisRows() as Integer
    return 2
end function
sub ScheduleGridCodecProbe()
    m.scheduledProbes += 1
end sub
sub CheckClearedHistoryCache()
    ConfigureList("history", "grid")
    m.rawItems = [{contentId:"cleared-history", name:"synthetic history row"}]
    m.items = m.rawItems
    m.vodFilter = "only_h264"
    m.codecProbeGen = 2
    m.codecProbeTask = {identity:"history",generation:2,IsSameNode:SameHistoryProbe}
    m.scheduledProbes = 0
    prior = m.codecProbeTask
    ClearHistoryMemory()
    check_value("Clearing History also clears its underlying rows", 0, m.rawItems.Count())
    OnGridCodecProbeDone({node:prior,GetRoSGNode:FinishedProbeNode,GetData:FinishedProbeValue})
    check_value("Late filter refresh cannot resurrect the cleared rows", true, m.items.Count() = 0 and m.gridState = "empty" and m.codecProbeTask = invalid and m.scheduledProbes = 0)
    ConfigureList("movies", "grid")
    m.rawItems = [{contentId:"current-catalog"}]
    ClearHistoryMemory()
    check_value("Clearing History elsewhere keeps the current catalog rows", true, m.rawItems.Count() = 1 and m.rawItems[0].contentId = "current-catalog")
end sub
