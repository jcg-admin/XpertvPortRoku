sub RenderRail()
end sub
sub RenderCategories()
end sub
sub RenderGrid()
end sub
sub SetSection(index as Integer)
    m.sectionStarts.Push(index)
    m.navIdx = index
    m.navCursor = index
    m.gridState = "loading"
end sub
sub PrepareRail()
    m.NAV = [{id:"history"}, {id:"home"}, {id:"vod"}]
    m.navIdx = 0
    m.navCursor = 1
    m.region = "nav"
    m.pendingEnter = false
    m.gridState = "ready"
    m.gridIdx = 0
    m.items = [{name:"fixture"}]
    m.sectionStarts = []
end sub
sub Main()
    m.failures = 0
    PrepareRail()
    EnterContent()
    check_value("Explicit selection starts only the intended catalog", true, m.navIdx = 1 and m.pendingEnter and FormatJson(m.sectionStarts) = "[1]")
    Move("down")
    check_value("Moving the rail highlight does not select a new route", true, m.navCursor = 2 and m.navIdx = 1 and FormatJson(m.sectionStarts) = "[1]")
    m.gridState = "ready"
    MaybeEnterPending()
    check_value("Old completion does not open the newly highlighted route", true, m.navIdx = 1 and m.navCursor = 2 and m.region = "nav" and not m.pendingEnter and FormatJson(m.sectionStarts) = "[1]")
    PrepareRail()
    EnterContent()
    MaybeEnterPending()
    check_value("Unchanged highlight keeps the request pending while loading", true, m.pendingEnter and m.region = "nav")
    m.gridState = "ready"
    MaybeEnterPending()
    check_value("Unchanged explicit selection enters its own ready catalog", true, not m.pendingEnter and m.navIdx = 1 and m.region = "grid" and FormatJson(m.sectionStarts) = "[1]")
    if IncludeHistoryReturn() then CheckHistoryReturn()
    print "FAILURES="; m.failures.ToStr()
end sub

sub CheckHistoryReturn()
    PrepareRail()
    m.navCursor = 0
    m.region = "grid"
    m.seriesMode = false
    m.gridIdx = 2
    m.rowOffset = 1
    m.items = [{name:"first"}, {name:"second"}, {name:"selected movie"}]
    moved = MoveBack()
    check_value("Back returns focus to the active History rail", true, moved and m.region = "nav" and m.navCursor = m.navIdx)
    EnterContent()
    check_value("Reentering the same History grid keeps its row and viewport", true, m.region = "grid" and m.gridIdx = 2 and m.rowOffset = 1 and m.items[m.gridIdx].name = "selected movie")
end sub
