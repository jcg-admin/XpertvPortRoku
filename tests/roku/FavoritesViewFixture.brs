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
sub ClosePlayer()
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
end sub
function ToggleFavItem(item as Object) as Boolean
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
    m.items = [{name:"synthetic"}]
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
    print "FAILURES="; m.failures
end sub
