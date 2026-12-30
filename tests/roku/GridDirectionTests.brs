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
    m.NAV = [{id:"history"}]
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
    m.NAV = [{id:"home"}, {id:"vod"}]
    m.navIdx = 1
    m.navCursor = 1
    m.region = "nav"
    m.gridState = "loading"
    m.pendingEnter = true
    m.railToggleFocused = false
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
    if CheckCompactRail()
        check_value("Catalog last row selects explicit menu toggle and cancels pending entry",true,m.railToggleFocused and m.navCursor=1 and m.entered=0)
        PreparePendingRail()
        m.NAV[1].id = "vivo"
        Move("down")
        m.gridState = "ready"
        MaybeEnterPending()
        check_value("Live fixed rail blocks last-row move and keeps active entry",true,not m.railToggleFocused and m.entered=1)
    else
        check_value("A blocked edge move keeps the active entry", 1, m.entered)
    end if
end sub
sub LoadVodPage(page as Integer)
    m.pages.Push(page)
    m.vodLoadingMore = true
end sub
sub VerifyTrailingPage()
    Configure(0)
    m.NAV = [{id:"vod"}]
    m.pages = []
    m.items = [{contentId:"one"}]
    m.rawItems = m.items
    m.vodPage = 2
    m.vodTotal = 3
    m.vodFilter = "all"
    m.seriesMode = false
    m.vodLoadingMore = false
    Move("down")
    Move("down")
    check_value("Down at last loaded row requests the next page once", "[3]", FormatJson(m.pages))
    check_value("Pending page does not change focus or redraw the grid", true, m.gridIdx = 0 and m.renders = 0)
    m.vodLoadingMore = false
    m.vodTotal = 1
    Move("down")
    check_value("Down on a fully loaded catalog starts no request", true, not m.vodLoadingMore)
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
    if CheckTrailingPage() then VerifyTrailingPage()
    if CheckEmbeddedPreview() then VerifyEmbeddedPreview()
    print "FAILURES="; m.failures
end sub

sub EnsureLiveChannelVisible()
    m.scrolls += 1
end sub
sub OpenItem(index as Integer)
    m.tuned.Push(m.items[index].channelCode)
    m.player.channelCode = m.items[index].channelCode
end sub
sub VerifyEmbeddedPreview()
    Configure(1)
    m.NAV = [{id:"vivo"}]
    m.items = [{channelCode:"first"}, {channelCode:"active"}, {channelCode:"candidate"}]
    m.player = {visible:true,menuOpen:false,channelCode:"active"}
    m.liveFullscreen = false
    m.vodDetailMode = ""
    m.liveSearch = invalid
    m.categories = [{columnId:10}]
    m.catIdx = 0 : m.rowOffset = 0
    m.region = "preview"
    m.previewBtnIdx = 2
    m.tuned = []
    handled = HandleRemoteKey("down")
    check_value("Down on Categorías keeps preview focus and channel selection", true, handled and m.region = "preview" and m.previewBtnIdx = 2 and m.gridIdx = 1 and m.player.channelCode = "active" and m.tuned.Count() = 0)
    m.gridIdx = 1
    handled = HandleRemoteKey("up")
    check_value("Up on Categorías keeps preview focus and channel selection", true, handled and m.region = "preview" and m.previewBtnIdx = 2 and m.gridIdx = 1 and m.player.channelCode = "active" and m.tuned.Count() = 0)
    m.gridIdx = 1
    HandleRemoteKey("right")
    HandleRemoteKey("down")
    check_value("Right enters the list and Down browses without tuning", true, m.region = "grid" and m.gridIdx = 2 and m.player.channelCode = "active" and m.tuned.Count() = 0)
    HandleRemoteKey("OK")
    check_value("OK in the channel list explicitly tunes its selected row", true, m.tuned.Count() = 1 and m.player.channelCode = "candidate")
end sub

function CurrentWatchScope() as Dynamic
    return "v1:aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa"
end function
