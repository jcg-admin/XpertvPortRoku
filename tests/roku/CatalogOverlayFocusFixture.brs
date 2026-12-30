function Datum() as Boolean
    return true
end function
sub CountFocus(value as Boolean)
    m.focusCount += 1
end sub
sub RecoveryCancel()
end sub
sub RenderGrid()
end sub
sub RenderVodDetail()
end sub
function IsCatAdult(category as Object) as Boolean
    return false
end function
sub RenderRail()
end sub
sub RenderHeader()
end sub
sub RefreshFavCategoryLabel()
end sub
function IsFavCat(category as Object) as Boolean
    return false
end function
sub Main()
    m.failures = 0
    m.top = {focusCount:0, SetFocus:CountFocus}
    overlay = {focusCount:0, SetFocus:CountFocus}
    m.player = {visible:true}
    m.closingPlayer = false
    m.liveCatOverlay = {}
    m.content = {} : m.rail = {} : m.vodDetailMode = "" : m.catIdx = 0 : m.categories = []
    ShowOverlayFromHome(m.top, overlay)
    if not overlay.visible or overlay.focusCount <> 1 then stop
    OnHalt({GetData:Datum})
    if m.player.visible or m.player.control <> "stop" then stop
    print "Home focus requests after overlay claim:"; m.top.focusCount
    check_value("Delayed halt does not steal overlay focus", 0, m.top.focusCount)
    ReturnFromOverlay(overlay, m.top)
    check_value("Closing overlay returns Home focus", 1, m.top.focusCount)
    m.player.visible = true
    ClosePlayer()
    check_value("Ordinary player close returns Home focus", 2, m.top.focusCount)
    m.player.visible = true
    m.liveFullscreen = false
    m.NAV = [{id:"favs"}] : m.navIdx = 0 : m.region = "preview"
    m.items = ["retained favorite"] : m.gridIdx = 1 : m.rowOffset = 1
    ShowOverlayFromHome(m.top, overlay)
    ClearFavoritesMemory()
    check_value("Clearing favorites does not take focus from Settings", 2, m.top.focusCount)
    check_value("Clearing favorites retires preview and resets the view", true, not m.player.visible and m.player.control = "stop" and m.items.Count() = 0 and m.gridState = "empty" and m.region = "nav")
end sub
