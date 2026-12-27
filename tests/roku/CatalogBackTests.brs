sub RenderRail()
    m.renders.Push("rail")
end sub
sub RenderCategories()
    m.renders.Push("categories")
end sub
sub RenderGrid()
    m.renders.Push("grid")
end sub
sub ExitSeries()
    m.exitedSeries = true
end sub
sub TestBack(sectionId as String, region as String, target as String, handled as Boolean, renders as String, series as Boolean)
    m.NAV = [{id:sectionId}]
    m.navIdx = 0
    m.region = region
    m.catIdx = 3
    m.liveCatCursor = 1
    m.seriesMode = series
    m.exitedSeries = false
    m.renders = []
    result = MoveBack()
    correctFocus = m.region = target and (region <> "cats" or sectionId <> "vivo" or m.liveCatCursor = 3)
    correctEffects = m.renders.Join(",") = renders and m.exitedSeries = series
    check_value(sectionId + ":" + region + ":" + series.ToStr(), true, result = handled and correctFocus and correctEffects)
end sub
sub Main()
    m.failures = 0
    renderAll = "rail,categories,grid"
    TestBack("home", "grid", "nav", true, renderAll, false)
    TestBack("history", "grid", "nav", true, renderAll, false)
    TestBack("search", "grid", "nav", true, renderAll, false)
    TestBack("vivo", "grid", "nav", true, renderAll, false)
    TestBack("movies", "grid", "cats", true, renderAll, false)
    TestBack("series", "grid", "grid", true, "", true)
    TestBack("vivo", "cats", "grid", true, renderAll, false)
    TestBack("movies", "cats", "nav", true, renderAll, false)
    TestBack("vivo", "grid_fav", "grid", true, "grid", false)
    TestBack("vivo", "preview", "nav", true, renderAll, false)
    TestBack("home", "nav", "nav", false, "", false)
    print "FAILURES="; m.failures
end sub
