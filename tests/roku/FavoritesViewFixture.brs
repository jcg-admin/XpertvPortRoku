sub RenderRail()
end sub
sub RenderHeader()
end sub
sub RenderCategories()
end sub
sub RenderGrid()
end sub
sub RefreshFavCategoryLabel()
end sub
sub ClosePlayer(restoreFocus = true as Boolean)
    m.player.visible = false
end sub
sub EnsureLiveChannelVisible()
end sub
function IsFavCat(cat as Object) as Boolean
    return cat.isFav = true
end function
function IsCatAdult(cat as Object) as Boolean
    return false
end function
function IsVodSection(navId as String) as Boolean
    return navId = "movies"
end function
function IsLocked(item as Object) as Boolean
    return false
end function
function SafeStr(value as Dynamic) as String
    if value = invalid then return ""
    return value
end function
function Tern(cond as Boolean, yes as String, no as String) as String
    if cond then return yes
    return no
end function
sub ShowUiNotice(message as String)
    m.lastNotice = message
end sub
function ToggleFavItem(item as Object) as Boolean
    if ItemCode(item) = "" then return false
    m.favList = []
    return false
end function
function FavItems() as Object
    return m.favList
end function
sub Configure(section as String, category as Integer, favorite as Boolean)
    m.NAV = [{id:section}]
    m.region = "grid"
    m.navIdx = 0
    m.navCursor = 0
    m.catIdx = category
    m.categories = [{isFav:favorite}]
    m.items = [{name:"synthetic", channelCode:"channel-1"}]
    m.favList = m.items
    m.gridIdx = 0
    m.rowOffset = 0
    m.gridState = "ready"
    m.player = {visible:false}
end sub
sub Exercise(section as String, category as Integer, favorite as Boolean, expectedCount as Integer, variant as String)
    Configure(section, category, favorite)
    ClearFavoritesMemory()
    check_value(variant + " clear", expectedCount, m.items.Count())
    Configure(section, category, favorite)
    ToggleFav()
    check_value(variant + " toggle", expectedCount, m.items.Count())
end sub
sub Main()
    m.failures = 0
    Exercise("favs", -1, false, 0, "Dedicated Favorites ignores live categories")
    Exercise("vivo", 0, true, 0, "Live Favorites replaces grid")
    Exercise("vivo", 0, false, 1, "Ordinary Live category preserves grid")
    Exercise("vivo", 7, true, 1, "Out-of-range category does not own Favorites")
    Exercise("history", 0, true, 1, "History does not inherit Live Favorites")
    for each fullscreen in [false, true]
        playerMode = "inline"
        if fullscreen then playerMode = "fullscreen"
        Configure("favs", -1, false)
        m.player.visible = true
        m.liveFullscreen = fullscreen
        m.gridIdx = 2 : m.rowOffset = 1
        ClearFavoritesMemory()
        check_value(playerMode + ": Clear resets viewport and returns to rail", true, m.gridIdx = 0 and m.rowOffset = 0 and m.region = "nav" and m.gridState = "empty")
        check_value(playerMode + ": Clear only closes an inline player", fullscreen, m.player.visible)
        Configure("favs", -1, false)
        m.player.visible = true
        m.liveFullscreen = fullscreen
        m.rowOffset = 1
        ToggleFav()
        check_value(playerMode + ": Last removal resets viewport and returns to rail", true, m.rowOffset = 0 and m.region = "nav" and m.gridState = "empty")
        check_value(playerMode + ": Last removal only closes an inline player", fullscreen, m.player.visible)
    end for
    if IncludeInlineRetired()
        for each state in ["loading", "error"]
            Configure("vivo", 0, false)
            m.gridState = state
            ToggleFav()
            check_value("Inline category in " + state + " cannot mutate a retained favorite", 1, m.favList.Count())
        end for
    end if
    if IncludeMissingFavoriteId()
        Configure("vivo", 0, false)
        m.items = [{name:"Unavailable source"}]
        m.lastNotice = ""
        ToggleFav()
        check_value("An unidentified channel does not announce a favorite removal", "", m.lastNotice)
    end if
    print "FAILURES="; m.failures
end sub
