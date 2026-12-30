function CurrentWatchScope() as Dynamic
    return m.scope
end function
function SafeStr(value as Dynamic) as String
    if value = invalid then return ""
    return value.ToStr()
end function
function Tern(value as Boolean,yes as Dynamic,no as Dynamic) as Dynamic
    if value then return yes
    return no
end function
function RegistryExists(key as String) as Boolean
    return m.data.DoesExist(key)
end function
function RegistryRead(key as String) as String
    return m.data[key]
end function
function RegistryWrite(key as String,value as String) as Boolean
    if m.reject then return false
    m.data[key] = value
    return true
end function
function RegistryFlush() as Boolean
    return true
end function
function FixtureRegistry() as Object
    return m.reg
end function
function IsFavCat(item as Object) as Boolean
    return item.isFavCat = true
end function
sub RetireCatalogItemTask()
end sub
sub RenderHeader()
end sub
sub RenderCategories()
end sub
sub RenderGrid()
end sub
sub RenderRail()
end sub
sub MaybeEnterPending()
end sub
sub EnsureLiveChannelVisible()
end sub
sub FullCategoryLoaded()
end sub
sub ContinueLiveStartup()
end sub
sub ContinueLiveResume()
end sub
sub PlayLiveItem(index as Integer,fullscreen as Boolean)
    m.tunes++
end sub
sub OpenVodDetail(item as Object)
    m.opened = item
end sub
sub ClosePlayer(restoreFocus = true as Boolean)
    m.player.visible = false
end sub
sub ApplyVodFilter(keepSelection as Boolean)
    m.items = m.rawItems
    m.gridState = "empty"
    if m.items.Count() > 0 then m.gridState = "ready"
end sub
sub RefreshFavCategoryLabel()
end sub
sub ShowUiNotice(value as String)
    m.notice = value
end sub
function FixtureScene() as Object
    return m.scene
end function
function DialogMatches(other as Object) as Boolean
    return m.serial = other.serial
end function
function FixtureDialog() as Object
    if m.dialogSerial = invalid then m.dialogSerial = 3
    m.dialogSerial++
    return {serial:m.dialogSerial,IsSameNode:DialogMatches,ObserveField:ObserveDialog,UnobserveField:UnobserveDialog,close:false}
end function
function ObserveDialog(field as String,callback as String) as Boolean
    return true
end function
sub UnobserveDialog(field as String)
end sub
function EventNode() as Object
    return m.node
end function
function EventData() as Dynamic
    return m.value
end function
function EventField() as String
    return "buttonSelected"
end function
sub SelectFavoriteAction(dialog as Dynamic, selected = 1 as Integer)
    if dialog = invalid then return
    OnVodFavoriteChoice({node:dialog,value:selected,GetRoSGNode:EventNode,GetData:EventData,GetField:EventField})
end sub
sub CycleVodFilter()
    m.filters++
end sub
sub Main()
    m.failures = 0
    m.scope = "v1:aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa"
    other = "v1:bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb"
    m.reg = {data:{favoritesScopedV1:FormatJson([{scope:m.scope,items:[{channelCode:"same",name:"Channel"}],vodItems:[{contentId:"same",name:"Movie",_vodFavKind:"movie"},{contentId:"same",name:"Series",programType:"teleplay",_vodFavKind:"series"},{contentId:"locked",name:"Locked",isLock:true,_vodFavKind:"movie"}]},{scope:other,items:[{channelCode:"other"}]}])},Exists:RegistryExists,Read:RegistryRead,Write:RegistryWrite,Flush:RegistryFlush,reject:false}
    FavLoad(true)
    m.NAV = [{id:"favs",label:"Favoritos"},{id:"vod",label:"Películas"}]
    m.navIdx = 0 : m.catIdx = 0 : m.gridIdx = 0 : m.region = "nav" : m.items = []
    m.player = {visible:false,channelCode:""} : m.tunes = 0
    m.top = {visible:true,GetScene:FixtureScene,scene:{dialog:invalid}}
    LoadCategoriesForSection()
    check_value("Favorites exposes separate channels movies and series", true,m.categories.Count() = 3 and m.categories[1].favoriteKind = "movie" and m.categories[2].favoriteKind = "series")
    check_value("Opening Favorites never tunes a channel automatically", 0,m.tunes)
    OpenItem(0)
    check_value("Explicit channel selection alone tunes the favorite", true,m.tunes > 0)
    m.tunes = 0
    if m.categories.Count() > 1 then ChooseCat(1)
    check_value("Movie favorites expose only allowed exact kind", true,m.items.Count() = 1 and m.items[0].name = "Movie")
    if m.categories.Count() > 1 then OpenItem(0)
    check_value("Explicit movie choice opens detail instead of tuning", true,m.opened <> invalid and m.opened.name = "Movie" and m.tunes = 0)
    if m.categories.Count() > 2 then ChooseCat(2)
    check_value("Series with equal child ID is a distinct favorite", true,m.items.Count() = 1 and m.items[0].name = "Series")
    m.navIdx = 1 : m.region = "grid" : m.catIdx = 0 : m.gridIdx = 0
    m.vodDetailMode = ""
    m.player.visible = false
    m.categories = [{name:"Todas"}] : m.items = [{contentId:"new",name:"New movie"}] : m.gridState = "ready"
    if m.vodFavList <> invalid then HandleRemoteKey("options")
    dialog = m.vodFavoriteDialog
    check_value("Favorite requires explicit cancel-first dialog", true,dialog <> invalid and dialog.buttons[0] = "Cancelar")
    SelectFavoriteAction(dialog)
    check_value("Explicit favorite persists VOD without touching channel list", true,m.vodFavList <> invalid and m.vodFavList.Count() = 3 and m.favList.Count() = 1)
    m.top.scene.dialog = invalid
    m.items = [{contentId:"cancelled",name:"Cancel"}]
    ShowVodFavoriteOptions()
    cancelledDialog = m.vodFavoriteDialog
    SelectFavoriteAction(cancelledDialog,0)
    check_value("Cancel never stores a favorite", true,m.vodFavList.Count() = 3 and m.vodFavoriteDialog = invalid)
    m.top.scene.dialog = invalid
    ShowVodFavoriteOptions()
    fresh = m.vodFavoriteDialog
    SelectFavoriteAction(cancelledDialog)
    check_value("Retired dialog cannot authorize the replacement", true,m.vodFavoriteDialog <> invalid and m.vodFavoriteDialog.IsSameNode(fresh) and m.vodFavList.Count() = 3)
    m.items = [{contentId:"changed",name:"Changed"}]
    SelectFavoriteAction(fresh)
    check_value("Changed selected identity cannot save prior choice", 3,m.vodFavList.Count())
    m.top.scene.dialog = invalid
    m.items = [{contentId:"blocked",name:"Blocked",restricted:"1"}]
    ShowVodFavoriteOptions()
    check_value("Protected title offers no favorite action", invalid,m.vodFavoriteDialog)
    m.items = [{contentId:"failure",name:"Storage failure"}]
    m.reg.reject = true
    ShowVodFavoriteOptions()
    SelectFavoriteAction(m.vodFavoriteDialog)
    check_value("Failed persistence does not change visible favorite count", true,m.vodFavList.Count() = 3 and m.notice = "No se pudo guardar Favoritos")
    m.reg.reject = false
    FavSave()
    groups = ParseJson(m.reg.data.favoritesScopedV1)
    check_value("Live save retains same scoped movie and series collection", true,groups[0].vodItems <> invalid and groups[0].vodItems.Count() = 3)
    FavLoad(true)
    check_value("Cold re-entry restores VOD exact kinds", true,m.vodFavList <> invalid and m.vodFavList.Count() = 3)
    m.scope = other
    FavLoad(true)
    check_value("Other technical context cannot load prior VOD favorites", true,m.vodFavList <> invalid and m.vodFavList.Count() = 0 and m.favList.Count() = 1)
    check_value("No VOD or channel starts from favorite list restoration", 0,m.tunes)
end sub
