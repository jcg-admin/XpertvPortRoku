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
    print "FAILURES="; m.failures
end sub
