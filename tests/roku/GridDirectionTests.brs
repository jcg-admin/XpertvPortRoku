sub RenderRail()
end sub
sub RenderCategories()
end sub
sub RenderGrid()
    m.renders += 1
end sub
sub EnsureRowVisible()
    m.scrolls += 1
end sub
function MoveBack() as Boolean
    m.backs += 1
    return true
end function
sub Configure(index as Integer)
    m.NAV = [{id:"vod"}]
    m.navIdx = 0
    m.region = "grid"
    m.gridState = "ready"
    m.gridIdx = index
    m.items = [0,1,2,3,4,5,6,7]
    m.renders = 0
    m.scrolls = 0
    m.backs = 0
end sub
sub Verify(key as String, start as Integer, expected as Integer, redraw as Integer, backs as Integer, label as String)
    Configure(start)
    Move(key)
    check_value(label, true, m.gridIdx = expected and m.renders = redraw and m.scrolls = redraw and m.backs = backs)
end sub
sub EnterContent()
    m.entered += 1
end sub
sub PreparePendingRail()
    m.NAV = [{id:"home"}, {id:"movies"}]
    m.navIdx = 1
    m.navCursor = 1
    m.region = "nav"
    m.gridState = "loading"
    m.pendingEnter = true
    m.entered = 0
end sub
sub CheckPendingRailIntent()
    PreparePendingRail()
    Move("up")
    Move("down")
    m.gridState = "ready"
    MaybeEnterPending()
    check_value("Leaving and returning to the rail item cancels the old entry", true, m.navCursor = 1 and m.entered = 0)
    PreparePendingRail()
    Move("down")
    m.gridState = "ready"
    MaybeEnterPending()
    check_value("A blocked edge move keeps the active entry", 1, m.entered)
end sub
sub Main()
    m.failures = 0
    Verify("left", 0, 0, 0, 1, "Left at first column retains Back path")
    Verify("left", 6, 5, 1, 0, "Left within row selects adjacent tile")
    Verify("right", 2, 3, 1, 0, "Right within row selects adjacent tile")
    Verify("right", 4, 4, 0, 0, "Right never wraps to another row")
    Verify("right", 7, 7, 0, 0, "Right at incomplete row end is inert")
    Verify("up", 7, 2, 1, 0, "Up keeps the same column")
    Verify("up", 2, 2, 0, 0, "Up at top row is inert")
    Verify("down", 2, 7, 1, 0, "Down keeps column in incomplete row")
    Verify("down", 3, 3, 0, 0, "Down ignores absent tile in incomplete row")
    if CheckRailIntent() then CheckPendingRailIntent()
    print "FAILURES="; m.failures
end sub
