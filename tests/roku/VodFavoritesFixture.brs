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
    value = m.data[key]
    if m.replaceAfterRead <> invalid
        m.data[key] = m.replaceAfterRead
        m.replaceAfterRead = invalid
    end if
    return value
end function
function RegistryWrite(key as String,value as String) as Boolean
    if m.reject then return false
    if m.writes = invalid then m.writes = 0
    m.writes++
    m.data[key] = value
    if m.mutatingRejects <> invalid and m.mutatingRejects > 0
        m.mutatingRejects--
        return false
    end if
    if m.corruptWrite = true
        m.corruptWrite = false
        m.data[key] = "[]"
    end if
    return true
end function
function RegistryDelete(key as String) as Boolean
    m.data.Delete(key)
    return true
end function
function RegistryFlush() as Boolean
    if m.flushes = invalid then m.flushes = 0
    m.flushes++
    if m.replaceOnFlush <> invalid
        m.data["favoritesScopedV1"] = m.replaceOnFlush
        m.replaceOnFlush = invalid
    end if
    return m.rejectFlush <> true
end function
function FixtureRegistry() as Object
    return m.reg
end function
function CoerceInteger(value as Dynamic) as Integer
    if value = invalid then return 0
    return Val(SafeStr(value))
end function
function IsViewingFavorites(section as String) as Boolean
    return section = "favs"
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
    if m.captureOverviewRenderer = true
        if IsHomeShelf("overview")
            RenderHomeOverview()
        else
            ClearGridArea()
        end if
    end if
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
    if m.captureOverviewRenderer = true or m.captureOverviewRoute = true then m.player.visible=true
end sub
sub OpenVodDetail(item as Object)
    m.opened = item
    if m.captureOverviewRenderer = true or m.captureOverviewRoute = true then m.vodDetailMode="movie"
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
    if CheckFavoriteStorageOwnership()
        ExerciseFavoriteStorageOwnership()
        print "FAILURES="; m.failures
        return
    end if
    if CheckFavoriteStorage()
        ExerciseFavoriteStorage()
        print "FAILURES="; m.failures
        return
    end if
    if CheckOverviewFavoriteOptions()
        ExerciseOverviewFavoriteOptions()
        print "FAILURES=";m.failures
        return
    end if
    if CheckOverviewSingle()
        ExerciseOverviewSingle()
        print "FAILURES=";m.failures
        return
    end if
    if CheckOverviewFilter()
        ExerciseOverviewFilter()
        print "FAILURES=";m.failures
        return
    end if
    if CheckOverviewReads()
        ExerciseOverviewReads()
        print "FAILURES=";m.failures
        return
    end if
    if CheckOverviewFocus()
        ExerciseOverviewFocusOwnership()
        print "FAILURES=";m.failures
        return
    end if
    if CheckHomeOverview()
        ExerciseHomeOverview()
        print "FAILURES=";m.failures
        return
    end if
    if CheckDirectLiveKeys()
        ExerciseDirectLiveKeys()
        print "FAILURES="; m.failures
        return
    end if
    if CheckHomeRecentLive()
        ExerciseHomeRecentLive()
        print "FAILURES="; m.failures
        return
    end if
    if CheckHomeFavoriteShelves()
        ExerciseHomeFavoriteShelves()
        print "FAILURES="; m.failures
        return
    end if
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
    m.categories = [{name:"Todas"}] : m.items = [{contentId:"new",name:"New movie",_historyScope:m.scope,sourceUrl:"private-route",headers:{authorization:"private"},posterUrl:"https://fixture.invalid/art?private=1"}] : m.gridState = "ready"
    if m.vodFavList <> invalid then HandleRemoteKey("options")
    dialog = m.vodFavoriteDialog
    check_value("Favorite requires explicit cancel-first dialog", true,dialog <> invalid and dialog.buttons[0] = "Cancelar")
    SelectFavoriteAction(dialog)
    check_value("Explicit favorite persists VOD without touching channel list", true,m.vodFavList <> invalid and m.vodFavList.Count() = 3 and m.favList.Count() = 1)
    groups = ParseJson(m.reg.data.favoritesScopedV1)
    stored = invalid
    for each row in groups[0].vodItems
        if row.contentId = "new" then stored = row : exit for
    end for
    check_value("Typed descriptor omits redundant scope and private route fields", true,stored <> invalid and stored._historyScope = invalid and stored.sourceUrl = invalid and stored.headers = invalid and stored.posterUrl = invalid)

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
    check_value("Live save retains scoped VOD collection including hidden locked row", true,groups[0].vodItems <> invalid and groups[0].vodItems.Count() = 4)
    FavLoad(true)
    check_value("Cold re-entry restores VOD exact kinds", true,m.vodFavList <> invalid and m.vodFavList.Count() = 3)
    m.NAV = [{id:"vivo",label:"TV en vivo"}] : m.navIdx = 0 : m.catIdx = 0
    m.categories = [{id:10,name:"Canales"}] : m.gridIdx = 0 : m.region = "grid" : m.gridState = "ready"
    m.items = [{channelCode:"candidate",name:"Candidate"}]
    m.player = {visible:true,channelCode:"candidate",isFavorite:false}
    m.reg.reject = true
    ToggleFav()
    check_value("Live write failure cannot optimistically add a favorite", true,m.favList.Count() = 1 and m.favs.candidate = invalid and m.player.isFavorite = false and m.notice = "No se pudo guardar Favoritos")
    m.reg.reject = false
    m.items = [{channelCode:"same",name:"Channel"}]
    m.player.channelCode = "same" : m.player.isFavorite = true
    before = m.reg.data.favoritesScopedV1
    m.reg.rejectFlush = true
    ToggleFav()
    check_value("Live flush failure preserves row indicator and original bytes", true,m.favList.Count() = 1 and m.favs.same <> invalid and m.player.isFavorite = true and m.reg.data.favoritesScopedV1 = before)
    m.reg.rejectFlush = false
    m.scope = other
    outcome = ToggleFavItem({channelCode:"new-live",name:"Not owned"})
    check_value("Stale technical scope cannot mutate live collection", true,outcome = invalid and m.favList.Count() = 1 and m.favs["new-live"] = invalid)
    m.scope = "v1:aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa"
    m.items = [{channelCode:"same",name:"Channel"}]
    ToggleFav()
    check_value("Successful live removal preserves all private VOD rows", true,m.favList.Count() = 0 and m.player.isFavorite = false and ParseJson(m.reg.data.favoritesScopedV1)[0].vodItems.Count() = 4)
    m.scope = other
    FavLoad(true)
    check_value("Other technical context cannot load prior VOD favorites", true,m.vodFavList <> invalid and m.vodFavList.Count() = 0 and m.favList.Count() = 1)
    check_value("No VOD or channel starts from favorite list restoration", 0,m.tunes)
    if CheckLiveDescriptor()
        ExerciseLiveDescriptor(other)
    else
        ExerciseVodDescriptor(other)
        if CheckVodPreservation() then ExerciseVodPreservation(other)
    end if
end sub

sub ExerciseLiveDescriptor(other as String)
    m.scope="v1:aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa"
    legacy={channelCode:"old",name:"Old",sourceUrl:"https://fixture.invalid/media?private=1",headers:{authorization:"fixture-private"},posterUrl:"https://fixture.invalid/art.png?private=1"}
    foreign={channelCode:"foreign",name:"Other",opaque:{legacy:"preserve"}}
    original=FormatJson([{scope:m.scope,items:[legacy],vodItems:[{contentId:"movie",name:"Movie",_vodFavKind:"movie"}]},{scope:other,items:[foreign]}])
    m.reg.data.favoritesScopedV1=original
    FavLoad(true)
    check_value("Scoped legacy Live projection does not expose transport or signed artwork",true,m.favList.Count()=1 and m.favList[0].sourceUrl=invalid and m.favList[0].headers=invalid and m.favList[0].posterUrl=invalid)
    check_value("Reading legacy favorites does not rewrite stored bytes",original,m.reg.data.favoritesScopedV1)
    newItem={channelCode:"new",id:"api-id",name:"New",sourceUrl:"https://fixture.invalid/media?private=2",headers:{authorization:"fixture-private"},token:"fixture-token",showIconUrl:"https://fixture.invalid/safe.png",posterUrl:"http://fixture.invalid/unsafe.png",nested:{private:"fixture-private"}}
    m.categories=[{id:10,name:"Canales"}]
    m.catIdx=0
    added=ToggleFavItem(newItem)
    groups=ParseJson(m.reg.data.favoritesScopedV1)
    row=groups[0].items[0]
    check_value("Explicit Live addition persists only safe descriptor fields",true,added=true and row.channelCode="new" and row.id="api-id" and row.sourceUrl=invalid and row.headers=invalid and row.token=invalid and row.nested=invalid and row.posterUrl="https://fixture.invalid/safe.png")
    check_value("Authorized identity and column survive for a fresh license request",true,row._favColumnId=10 and row._favCategoryName="Canales" and m.favs.new.channelCode="new")
    check_value("Unrelated legacy and foreign records and VOD stay intact",true,FormatJson(groups[0].items[1])=FormatJson(legacy) and FormatJson(groups[1].items[0])=FormatJson(foreign) and groups[0].vodItems.Count()=1)
    if CheckLiveDescriptorMalformed()
        malformed={channelCode:"hidden",name:"Hidden",isLock:{nested:true},opaque:"retain"}
        groups[0].items.Push(malformed)
        m.reg.data.favoritesScopedV1=FormatJson(groups)
        before=m.reg.data.favoritesScopedV1
        FavLoad(true)
        check_value("Nested restriction is hidden without rewriting historical bytes",true,m.favs.hidden=invalid and m.reg.data.favoritesScopedV1=before)
        outcome=ToggleFavItem({channelCode:"blocked",name:"Blocked",restricted:{nested:true}})
        check_value("Ambiguous parental metadata cannot be newly persisted",true,outcome=invalid and m.reg.data.favoritesScopedV1=before)
        ToggleFavItem({channelCode:"third",name:"https://fixture.invalid/private?x=1",posterUrl:"https://fixture.invalid/media.mp4"})
        groups=ParseJson(m.reg.data.favoritesScopedV1)
        third=groups[0].items[0]
        check_value("URL label and media-looking artwork never appear in new row",true,third.channelCode="third" and third.name="Canal" and third.posterUrl=invalid)
        found=false
        for each row in groups[0].items
            if Type(row)="roAssociativeArray" and row.channelCode="hidden" then found=FormatJson(row)=FormatJson(malformed)
        end for
        check_value("Unrelated write preserves hidden malformed legacy row",true,found)
        ToggleFavItem({channelCode:"old"})
        check_value("Explicit removal removes only the admitted old identity",true,m.favs.old=invalid and m.favs.new<>invalid and m.favs.third<>invalid)
        m.scope=other
        FavLoad(true)
        check_value("Foreign context gets only its own safe descriptor",true,m.favList.Count()=1 and m.favList[0].channelCode="foreign" and m.favList[0].opaque=invalid)
    end if
end sub

sub ExerciseVodDescriptor(other as String)
    m.scope = "v1:aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa"
    FavLoad(true)
    before = m.reg.data.favoritesScopedV1
    check_value("URL label cannot create a favorite", "error", ToggleVodFavorite({contentId:"url-label",name:"https://fixture.invalid/video.mp4"}))
    oversized = String(513,"A")
    check_value("Oversized label cannot create a favorite", "error", ToggleVodFavorite({contentId:"long-label",name:oversized}))
    check_value("Control in label cannot create a favorite descriptor", invalid, ProjectVodFavoriteDescriptor({contentId:"control-label",name:"Film"+Chr(10)+"Other"}, "movie"))
    check_value("Rejected labels preserve registry bytes", before,m.reg.data.favoritesScopedV1)
    descriptor = ProjectVodFavoriteDescriptor({contentId:"safe",name:"https://fixture.invalid/secret",title:"  Real title  ",posterUrl:"https://fixture.invalid/video.m3u8",showIconUrl:"https://fixture.invalid/video.mp4",coverUrl:"https://fixture.invalid/cover.PNG",programType:"https://fixture.invalid"}, "movie")
    check_value("Unsafe labels fall through to valid trimmed title", "Real title", descriptor.name)
    check_value("Media URLs never substitute for image artwork", "https://fixture.invalid/cover.PNG", descriptor.posterUrl)
    check_value("Classification must not persist URL-like metadata", invalid, descriptor.programType)
    descriptor = ProjectVodFavoriteDescriptor({contentId:"safe",name:"Film",posterUrl:"https:///missing.jpg",showIconUrl:"https://fixture.invalid/"+Chr(1)+"cover.jpg",showPosterUrl:"https://.jpg",coverUrl:"https://fixture.invalid/path.jpg?access=private",imageUrl:"https://fixture.invalid/ok.webp"}, "movie")
    check_value("Malformed or credential-bearing artwork falls through", "https://fixture.invalid/ok.webp", descriptor.posterUrl)
    before = m.reg.data.favoritesScopedV1
    check_value("Foreign scope cannot store projected favorite", "error",ToggleVodFavorite({contentId:"foreign",name:"Foreign",_historyScope:other}))
    check_value("Foreign scope preserves registry bytes", before,m.reg.data.favoritesScopedV1)
    check_value("Valid image survives actual scoped persistence", "added", ToggleVodFavorite({contentId:"safe-art",name:"Safe art",posterUrl:"https://fixture.invalid/cover.jpeg"}))
    FavLoad(true)
    check_value("Cold reload preserves valid image only", "https://fixture.invalid/cover.jpeg", m.vodFavList[0].posterUrl)
end sub


sub ExerciseVodPreservation(other as String)
    m.scope = "v1:aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa"
    publicRow={contentId:"admitted",name:"Public",_vodFavKind:"movie",opaque:"retain"}
    locked={contentId:"admitted",name:"Locked duplicate",_vodFavKind:"movie",isLock:true,opaque:"retain"}
    unknown={contentId:"unknown",name:"Unknown restriction",_vodFavKind:"movie",restricted:"unknown"}
    wrongScope={contentId:"wrong",name:"Conflicting scope",_vodFavKind:"movie",_historyScope:m.scope,_homeContinueScope:other}
    wrongKind={contentId:"wrong-kind",name:"Wrong kind",_vodFavKind:"series"}
    hiddenKind={contentId:"wrong-history",name:"Wrong history",_vodFavKind:"movie",_historyKind:"live"}
    opaque={legacy:"retain",nested:{version:2}}
    foreign={contentId:"foreign",name:"Foreign",_vodFavKind:"movie"}
    rows=[publicRow,locked,unknown,wrongScope,wrongKind,hiddenKind,opaque,"legacy-row"]
    original=FormatJson([{scope:m.scope,items:[],vodItems:rows},{scope:other,items:[],vodItems:[foreign]}])
    m.reg.data.favoritesScopedV1=original
    FavLoad(true)
    check_value("Only admitted VOD rows are projected",true,m.vodFavList.Count()=1 and m.vodFavList[0].contentId="admitted" and m.vodFavList[0].opaque=invalid)
    check_value("Cold projection never rewrites raw rows",original,m.reg.data.favoritesScopedV1)
    check_value("Unknown restriction cannot toggle", "error",ToggleVodFavorite({contentId:"new",name:"New",restricted:"unknown"}))
    check_value("Malformed lock flag cannot toggle", "error",ToggleVodFavorite({contentId:"new",name:"New",isLock:"false"}))
    check_value("Conflicting continue scope cannot toggle", "error",ToggleVodFavorite({contentId:"new",name:"New",_historyScope:m.scope,_homeContinueScope:other}))
    check_value("Conflicting history kind cannot toggle", "error",ToggleVodFavorite({contentId:"new",name:"New",_historyKind:"live"}))
    check_value("Contradictory typed kind cannot toggle", "error",ToggleVodFavorite({contentId:"new",name:"New",_vodFavKind:"series"}))
    check_value("Malformed continue scope cannot toggle", "error",ToggleVodFavorite({contentId:"new",name:"New",_homeContinueScope:[m.scope]}))
    check_value("Rejected toggles preserve raw registry",original,m.reg.data.favoritesScopedV1)
    m.reg.data.favoritesScopedV1=original
    FavLoad(true)
    outcome=ToggleVodFavorite({contentId:"new",name:"New",restricted:0,isLock:false,sourceUrl:"fixture-private"})
    groups=ParseJson(m.reg.data.favoritesScopedV1)
    check_value("Explicit safe addition retains every raw prior row",true,outcome="added" and groups[0].vodItems.Count()=9)
    if groups[0].vodItems.Count()=9
        retained=[]
        for i=1 to groups[0].vodItems.Count()-1
            retained.Push(groups[0].vodItems[i])
        end for
        check_value("Raw previous row values and order are preserved",FormatJson(rows),FormatJson(retained))
    else
        check_value("Raw previous row values and order are preserved",true,false)
    end if
    check_value("New descriptor excludes private route",true,groups[0].vodItems[0].sourceUrl=invalid)
    outcome=ToggleVodFavorite({contentId:"admitted",name:"Public"})
    groups=ParseJson(m.reg.data.favoritesScopedV1)
    check_value("Explicit removal preserves opaque same-id locked duplicate",true,outcome="removed" and groups[0].vodItems.Count()=8 and m.vodFavList.Count()=1 and m.vodFavList[0].contentId="new")
    found=false
    for each row in groups[0].vodItems
        if FormatJson(row)=FormatJson(locked) then found=true
    end for
    check_value("Locked duplicate remains untouched and hidden",true,found)
    check_value("Other scope remains intact",FormatJson([foreign]),FormatJson(groups[1].vodItems))
end sub


' Catálogo de prueba: la única petición de exploración queda contada.
function HomeContinueWatchingRows() as Object
    if m.fixtureProgress = invalid then return []
    return ProjectHomeContinueWatching(HistoryItems(),ReadVodWatchSnapshot(),m.scope,IsAvailableVodSeasonRow)
end function
function RestoreVodPageCache(now as Integer) as Boolean
    return false
end function
sub LoadVodPage(page as Integer)
    m.remotePages++
end sub
function VodCodecForItem(row as Object) as String
    return ""
end function
sub EnsureRowVisible()
end sub

function FixtureHomeShelfIndex(shelf as String) as Integer
    for idx = 0 to m.categories.Count()-1
        if m.categories[idx].homeShelf = shelf then return idx
    end for
    return -1
end function
sub SelectHomeFavoriteFixtureShelf(shelf as String)
    idx = FixtureHomeShelfIndex(shelf)
    if idx < 0
        ' Permite reproducir la ruta inexistente sin inventar filas productivas.
        m.categories.Push({name:shelf,homeShelf:shelf,tag:""})
        idx = m.categories.Count()-1
    end if
    m.catIdx = idx
    LoadItemsForCurrentCategory()
end sub

sub ExerciseHomeFavoriteShelves()
    scope = "v1:aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa"
    other = "v1:bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb"
    m.scope = scope
    movie = {contentId:"same",name:"Movie",_vodFavKind:"movie"}
    second = {contentId:"second",name:"Second movie",_vodFavKind:"movie"}
    series = {contentId:"same",name:"Series",programType:"teleplay",_vodFavKind:"series"}
    locked = {contentId:"locked",name:"Locked",isLock:true,_vodFavKind:"movie"}
    foreign = {contentId:"foreign",name:"Other context",_vodFavKind:"movie"}
    m.reg = {data:{favoritesScopedV1:FormatJson([{scope:scope,items:[{channelCode:"live",name:"Channel"}],vodItems:[movie,second,series,locked]},{scope:other,items:[],vodItems:[foreign]}])},Exists:RegistryExists,Read:RegistryRead,Write:RegistryWrite,Flush:RegistryFlush,reject:false}
    FavLoad(true)
    m.NAV = [{id:"home",label:"Inicio",vodCol:76177}]
    m.navIdx = 0 : m.catIdx = 0 : m.gridIdx = 0 : m.rowOffset = 0 : m.region = "nav"
    m.items = [] : m.rawItems = [] : m.vodFilter = "all" : m.remotePages = 0 : m.tunes = 0
    m.player = {visible:false,channelCode:""}
    m.top = {visible:true,GetScene:FixtureScene,scene:{dialog:invalid}}
    LoadCategoriesForSection()
    check_value("Inicio exposes both real typed VOD favorite shelves",true,FixtureHomeShelfIndex("favorite-movie")>=0 and FixtureHomeShelfIndex("favorite-series")>=0)
    SelectHomeFavoriteFixtureShelf("explore")
    check_value("Explore still requests genuine catalog when explicitly selected",true,m.categories[m.catIdx].homeShelf="explore" and m.remotePages=1)
    remote = m.remotePages
    SelectHomeFavoriteFixtureShelf("favorite-movie")
    check_value("Movie shelf is local and projects only admitted movies",true,m.remotePages=remote and m.items.Count()=2)
    if m.items.Count()<>2 then m.items=FavoriteVodRows("movie") : m.rawItems=m.items : m.gridState="ready"
    check_value("Movie shelf never exposes locked or foreign descriptors",true,m.items.Count()=2 and m.items[0].name="Movie" and m.items[1].name="Second movie")
    remote = m.remotePages
    SelectHomeFavoriteFixtureShelf("favorite-series")
    check_value("Series shelf is local and distinguishes the same child ID",true,m.remotePages=remote and m.items.Count()=1 and m.items[0].name="Series")
    if m.items.Count()<>1 then m.items=FavoriteVodRows("series") : m.rawItems=m.items : m.gridState="ready"
    OpenItem(0)
    check_value("Explicit Series choice opens detail instead of tuning",true,m.opened<>invalid and m.opened.name="Series" and m.tunes=0)
    SelectHomeFavoriteFixtureShelf("favorite-movie")
    if m.items.Count()<>2 then m.items=FavoriteVodRows("movie") : m.rawItems=m.items : m.gridState="ready"
    m.gridIdx=1
    reordered=m.vodFavList.Shift()
    m.vodFavList.Push(reordered)
    LoadItemsForCurrentCategory()
    chosen=invalid
    if m.gridIdx>=0 and m.gridIdx<m.items.Count() then chosen=m.items[m.gridIdx]
    check_value("Returning to the local shelf preserves the selected content ID",true,chosen<>invalid and chosen.contentId="second")
    if m.items.Count()<>2 then m.items=FavoriteVodRows("movie") : m.rawItems=m.items : m.gridState="ready"
    m.gridIdx=0 : m.region="grid"
    removedId=m.items[0].contentId
    m.top.scene.dialog=invalid
    ShowVodFavoriteOptions()
    dlg=m.vodFavoriteDialog
    check_value("Home favorite options are explicit and cancel-first",true,dlg<>invalid and dlg.buttons[0]="Cancelar" and dlg.buttons[1]="Quitar de Favoritos")
    SelectFavoriteAction(dlg,0)
    check_value("Cancel retains the favorite and no playback begins",true,FavoriteVodRows("movie").Count()=2 and m.tunes=0)
    m.top.scene.dialog=invalid
    ShowVodFavoriteOptions()
    SelectFavoriteAction(m.vodFavoriteDialog)
    stillVisible=false
    for each row in m.items
        if row.contentId=removedId then stillVisible=true
    end for
    check_value("Successful removal refreshes the visible Home favorite shelf",true,m.items.Count()=1 and not stillVisible)
    groups=ParseJson(m.reg.data.favoritesScopedV1)
    check_value("Removal preserves series, Live and foreign context",true,FavoriteVodRows("series").Count()=1 and m.favList.Count()=1 and groups[1].vodItems[0].contentId="foreign")
    if m.items.Count()<>1 then m.items=FavoriteVodRows("movie") : m.rawItems=m.items : m.gridState="ready"
    m.scope=other : m.opened=invalid : m.gridIdx=0
    OpenItem(0)
    check_value("Local scope switch cannot open the previously visible favorite",invalid,m.opened)
    check_value("Scope switch refreshes only the current context favorite rows",true,m.items.Count()=1 and m.items[0].contentId="foreign")
    FavLoad(true)
    LoadCategoriesForSection()
    check_value("No empty Series shelf is invented for this context",true,FixtureHomeShelfIndex("favorite-series")<0 and m.tunes=0)
end sub

function HistoryItems() as Object
    if m.countOverviewReads then m.overviewHistoryReads++
    if m.fixtureHistory = invalid then return []
    return m.fixtureHistory
end function
function ReadVodWatchSnapshot() as Object
    if m.fixtureProgress=invalid then return []
    return m.fixtureProgress
end function
sub ExerciseHomeRecentLive()
    scope="v1:aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa"
    other="v1:bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb"
    m.scope=scope
    m.NAV=[{id:"home",label:"Inicio",vodCol:76177}]
    m.navIdx=0 : m.catIdx=0 : m.gridIdx=0 : m.rowOffset=0 : m.region="nav"
    m.items=[] : m.rawItems=[] : m.vodFilter="all" : m.remotePages=0 : m.tunes=0
    m.player={visible:false,channelCode:""}
    m.top={visible:true,GetScene:FixtureScene,scene:{dialog:invalid}}
    m.fixtureHistory=[
       {_historyScope:scope,_historyKind:"live",_historyLiveConfirmed:true,channelCode:"a",name:"Canal A",_historyColumnId:7},
       {_historyScope:scope,_historyKind:"live",channelCode:"unconfirmed",name:"Attempt",_historyColumnId:7},
       {_historyScope:scope,_historyKind:"live",_historyLiveConfirmed:true,channelCode:"b",name:"Canal B",_historyColumnId:8},
       {_historyScope:scope,_historyKind:"live",_historyLiveConfirmed:"true",channelCode:"wrong",name:"Wrong type",_historyColumnId:7},
       {_historyScope:scope,_historyKind:"live",_historyLiveConfirmed:true,channelCode:"locked",name:"Locked",_historyColumnId:7,isLock:true},
       {_historyScope:other,_historyKind:"live",_historyLiveConfirmed:true,channelCode:"foreign",name:"Foreign",_historyColumnId:7}]
    LoadCategoriesForSection()
    check_value("Home shows real recently viewed channels shelf",true,FixtureHomeShelfIndex("recent-live")>=0)
    before=m.remotePages
    SelectHomeFavoriteFixtureShelf("recent-live")
    check_value("Recent Live shelf is local; no tuning or requests",true,m.remotePages=before and m.tunes=0 and m.items.Count()=2)
    valid=false
    if m.items.Count()=2 then valid=m.items[0].channelCode="a" and m.items[1].channelCode="b"
    check_value("Only confirmed and public current scope channels are shown",true,valid)
    m.gridIdx=0
    OpenItem(0)
    check_value("Explicit selection tunes native route rather than opening VOD",1,m.tunes)
    m.scope=other
    OpenItem(0)
    check_value("Stale previous scope selection does not tune",1,m.tunes)
    valid=false
    if m.items.Count()=1 then valid=m.items[0].channelCode="foreign"
    check_value("New scope reloads only its confirmed channel",true,valid)
    m.fixtureHistory=[]
    LoadCategoriesForSection()
    check_value("No fabricated empty channel shelf is added",true,FixtureHomeShelfIndex("recent-live")<0)
    m.fixtureHistory=[{_historyScope:other,_historyKind:"live",_historyLiveConfirmed:true,channelCode:"duplicate",name:"One",_historyColumnId:7},{_historyScope:other,_historyKind:"live",_historyLiveConfirmed:true,channelCode:"duplicate",name:"Two",_historyColumnId:8}]
    check_value("Ambiguous confirmed identity cannot be offered",0,HomeRecentLiveRows().Count())
    m.fixtureHistory=[{_historyScope:other,_historyKind:"live",_historyLiveConfirmed:true,channelCode:"actual",name:"Real channel",_historyColumnId:7,channelUrl:"https://fixture.invalid/secret?token=private"}]
    rows=HomeRecentLiveRows()
    check_value("Projected row excludes transport and retains exact real channel",true,rows.Count()=1 and rows[0].channelCode="actual" and rows[0].channelUrl=invalid)
    m.homeRecentLiveStorageUncertain=true
    check_value("Uncertain storage refuses all recent Live rows",0,HomeRecentLiveRows().Count())
end sub

function CaptureDirectMenu(name as String, value as Dynamic) as Boolean
    m.calls.Push(name + ":" + SafeStr(value))
    return name <> "HandleVodControlKey"
end function
function TryReturnVodDetailPaused() as Boolean
    m.retainedCalls++
    return false
end function
sub ArrangeDirectKeys(section as String)
    scope="v1:aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa"
    m.scope=scope
    m.NAV=[{id:section,label:section}]
    m.navIdx=0 : m.categories=[{homeShelf:"recent-live"}] : m.catIdx=0
    m.homeRecentLiveScope=scope : m.historyRenderScope=scope
    m.items=[{channelCode:"other",_historyKind:"live"},{channelCode:"owned",_historyKind:"live"}]
    m.gridIdx=1 : m.rowOffset=0 : m.region="grid" : m.tunes=0
    m.liveFullscreen=true : m.recoveryGeneration=7
    m.livePreviewOwner={item:m.items[1],scope:scope,generation:7,directSelection:true}
    m.player={visible:true,channelCode:"owned",calls:[],CallFunc:CaptureDirectMenu,requestGeneration:7,stateGeneration:7,menuOpen:false}
    m.vodRetainedPauseObserver=true : m.retainedCalls=0 : m.top={visible:true}
end sub
sub ExerciseDirectLiveKeys()
    ArrangeDirectKeys("home")
    HandleRemoteKey("OK")
    check_value("Home direct Live opens its own menu without VOD dispatch",true,m.player.calls.Count()=1 and m.player.calls[0]="OpenPlayerMenu:live-direct")
    HandleRemoteKey("right")
    HandleRemoteKey("left")
    HandleRemoteKey("up")
    HandleRemoteKey("down")
    HandleRemoteKey("rewind")
    HandleRemoteKey("fastforward")
    check_value("Directional and seek keys preserve selected direct channel",true,m.player.calls.Count()=1 and m.player.transport=invalid and m.tunes=0 and m.gridIdx=1)
    HandleRemoteKey("back")
    check_value("Back returns original Home focus without retained VOD pause",true,not m.player.visible and m.retainedCalls=0 and m.gridIdx=1 and m.region="grid")
    ArrangeDirectKeys("history")
    HandleRemoteKey("options")
    check_value("History direct Live opens the same supported menu",true,m.player.calls.Count()=1 and m.player.calls[0]="OpenPlayerMenu:live-direct")
    ArrangeDirectKeys("home")
    m.livePreviewOwner.generation=6
    HandleRemoteKey("OK")
    check_value("Retired direct ownership does not open VOD or Live menu",0,m.player.calls.Count())
    ArrangeDirectKeys("home")
    m.livePreviewOwner.item={channelCode:"wrong"}
    HandleRemoteKey("OK")
    check_value("Contradictory channel owner cannot open menu",0,m.player.calls.Count())
end sub


sub ExerciseFavoriteStorage()
    a = "v1:aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa"
    b = "v1:bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb"
    m.scope = a
    prior = FormatJson([{scope:a,items:[{channelCode:"a",name:"A"}],vodItems:[{contentId:"movie",name:"Movie",_vodFavKind:"movie"}]},{scope:b,items:[{channelCode:"b",name:"B"}]}])
    m.reg = {data:{favoritesScopedV1:prior},Exists:RegistryExists,Read:RegistryRead,Write:RegistryWrite,Delete:RegistryDelete,Flush:RegistryFlush,reject:false,mutatingRejects:0,flushes:0}
    m.categories = [{id:10,name:"Canales"}]
    m.catIdx = 0
    FavLoad(true)
    check_value("Initial scoped collections are admitted",true,m.favList.Count()=1 and m.vodFavList.Count()=1)
    m.reg.mutatingRejects=1
    m.reg.flushes=0
    outcome=ToggleFavItem({channelCode:"new",name:"New"})
    check_value("Rejected Live write restores exact prior bytes",true,outcome=invalid and m.reg.data.favoritesScopedV1=prior)
    check_value("Rejected Live write flushes only exact restoration",1,m.reg.flushes)
    FavLoad(true)
    check_value("Reload after rejected Live save cannot expose candidate",true,m.favList.Count()=1 and m.favs.new=invalid)
    m.reg.data.favoritesScopedV1=prior
    FavLoad(true)
    m.reg.mutatingRejects=1
    m.reg.flushes=0
    vod=ToggleVodFavorite({contentId:"candidate",name:"Candidate"})
    check_value("Rejected VOD write restores both context collections",true,vod="error" and m.reg.data.favoritesScopedV1=prior)
    check_value("Rejected VOD write flushes only restored raw",1,m.reg.flushes)
    FavLoad(true)
    check_value("Reload after rejected VOD save cannot expose candidate",1,m.vodFavList.Count())
    m.reg.data.favoritesScopedV1=prior
    FavLoad(true)
    m.reg.mutatingRejects=2
    m.reg.flushes=0
    outcome=ToggleFavItem({channelCode:"new",name:"New"})
    check_value("Unconfirmed restoration never intentionally flushes",0,m.reg.flushes)
    m.scope=b
    FavLoad(true)
    check_value("Other scope does not consume unsettled shared collection",true,m.favoritesPersistenceSuspended=true and m.favList.Count()=0 and m.reg.flushes=0)
    m.scope=a
    FavLoad(true)
    check_value("Same scope can verify restoration before loading old favorites",true,m.favoritesPersistenceSuspended=false and m.favList.Count()=1 and m.vodFavList.Count()=1 and m.reg.data.favoritesScopedV1=prior)
    m.reg.corruptWrite=true
    m.reg.flushes=0
    vod=ToggleVodFavorite({contentId:"candidate",name:"Candidate"})
    if CheckFavoriteStorageLegacyBaseline()
        check_value("Inconsistent successful write is rejected and restored",true,vod="error" and m.reg.data.favoritesScopedV1=prior and m.reg.flushes=1)
    else
        check_value("Inconsistent write is rejected and unknown bytes are not overwritten",true,vod="error" and m.reg.data.favoritesScopedV1="[]" and m.reg.flushes=0 and m.favoritesPersistenceSuspended=true)
        ' Simular recuperación en frío con el original restituido fuera de este runtime.
        m.favoriteStorageRecovery=invalid
    end if
    m.reg.data={}
    FavLoad(true)
    m.reg.mutatingRejects=1
    outcome=ToggleFavItem({channelCode:"new",name:"New"})
    check_value("Rejected initial write restores absent collection",true,outcome=invalid and not m.reg.Exists("favoritesScopedV1"))
    m.reg.data.favoritesScopedV1=prior
    FavLoad(true)
    m.reg.rejectFlush=true
    vod=ToggleVodFavorite({contentId:"candidate",name:"Candidate"})
    check_value("Rejected flush cannot confirm new VOD favorite",true,vod="error" and m.reg.data.favoritesScopedV1=prior)
    beforeWrites=m.reg.writes
    beforeFlushes=m.reg.flushes
    outcome=ToggleFavItem({channelCode:"new",name:"New"})
    check_value("Unconfirmed rollback blocks next write while retrying only restoration",true,outcome=invalid and m.reg.writes=beforeWrites and m.reg.flushes=beforeFlushes+1 and m.reg.data.favoritesScopedV1=prior)
    m.reg.rejectFlush=false
    outcome=ToggleFavItem({channelCode:"new",name:"New"})
    check_value("Verified same-scope restoration permits explicitly retried favorite",true,outcome=true and m.favs.new<>invalid and m.vodFavList.Count()=1)
end sub

sub ExerciseFavoriteStorageOwnership()
    a = "v1:aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa"
    b = "v1:bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb"
    prior = FormatJson([{scope:a,items:[{channelCode:"a",name:"A"}]},{scope:b,items:[{channelCode:"old",name:"Old B"}]}])
    concurrent = FormatJson([{scope:a,items:[{channelCode:"a",name:"A"}]},{scope:b,items:[{channelCode:"current",name:"New B"}]}])
    for each kind in ["live","vod"]
        m.scope = a
        m.favoriteStorageRecovery = invalid
        m.reg = {data:{favoritesScopedV1:prior},Exists:RegistryExists,Read:RegistryRead,Write:RegistryWrite,Delete:RegistryDelete,Flush:RegistryFlush,reject:false,writes:0,flushes:0}
        m.categories = [{id:10,name:"Canales"}]
        m.catIdx = 0
        FavLoad(true)
        m.reg.replaceAfterRead = concurrent
        if kind = "live"
            rejected = ToggleFavItem({channelCode:"new",name:"New"}) = invalid
        else
            rejected = ToggleVodFavorite({contentId:"new",name:"New"}) = "error"
        end if
        check_value("Stale read rejects "+kind,true,rejected)
        check_value("Stale read preserves concurrent bytes "+kind,true,m.reg.data.favoritesScopedV1=concurrent and m.reg.writes=0 and m.reg.flushes=0)

        m.reg.data.favoritesScopedV1=prior
        FavLoad(true)
        m.reg.writes=0
        m.reg.flushes=0
        m.reg.replaceOnFlush=concurrent
        if kind = "live"
            rejected=ToggleFavItem({channelCode:"new",name:"New"})=invalid
        else
            rejected=ToggleVodFavorite({contentId:"new",name:"New"})="error"
        end if
        check_value("Post-flush replacement rejects "+kind,true,rejected)
        check_value("Post-flush replacement preserves owner bytes "+kind,true,m.reg.data.favoritesScopedV1=concurrent and m.reg.writes=1 and m.reg.flushes=1)
        FavLoad(true)
        check_value("Reload cannot recover over foreign bytes "+kind,true,m.favoritesPersistenceSuspended=true and m.reg.data.favoritesScopedV1=concurrent)
        m.scope=b
        FavLoad(true)
        check_value("Other owner does not consume pending snapshot "+kind,true,m.favoritesPersistenceSuspended=true and m.favList.Count()=0)
        m.scope=a
        FavLoad(true)
        check_value("Original owner cannot overwrite conflict on retry "+kind,true,m.favoritesPersistenceSuspended=true and m.reg.data.favoritesScopedV1=concurrent)
        m.favoriteStorageRecovery=invalid
        m.scope=b
        FavLoad(true)
        check_value("Fresh runtime reads only replacement owner's favorite "+kind,true,m.favoritesPersistenceSuspended=false and m.favList.Count()=1 and m.favList[0].channelCode="current")
    end for
end sub

function OverviewVisual(kind as String) as Object
    return {kind:kind,children:[],CreateChild:CreateOverviewVisual}
end function
function CreateOverviewVisual(kind as String) as Object
    child=OverviewVisual(kind)
    m.children.Push(child)
    return child
end function
sub ClearGridArea()
    m.gridArea.children=[]
    m.homeOverviewRenderStamp=invalid
    m.homeOverviewRendered=invalid
    m.overviewClears++
end sub
sub SetupGridPoster(node as Object,item as Object,w as Integer,h as Integer,mode as String,container=invalid as Dynamic,retireOnHide=true as Boolean)
    node.width=w : node.height=h
    node.fixturePosterUrl=item.posterUrl
    m.overviewPosters++
end sub
function ThemeFont(size as Integer,bold as Boolean) as String
    return ""
end function
function OverviewVisibleFrameCount(node as Object) as Integer
    count=0
    for each child in node.children
        if child.kind="FocusFrame" and child.visible=true then count++
        count+=OverviewVisibleFrameCount(child)
    end for
    return count
end function
sub ExerciseHomeOverview()
    scope="v1:aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa"
    other="v1:bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb"
    m.scope=scope
    movie={contentId:"movie",name:"Movie",_vodFavKind:"movie"}
    show={contentId:"series",name:"Series",programType:"teleplay",_vodFavKind:"series"}
    m.reg={data:{favoritesScopedV1:FormatJson([{scope:scope,items:[],vodItems:[movie,show]},{scope:other,items:[],vodItems:[]}])},Exists:RegistryExists,Read:RegistryRead,Write:RegistryWrite,Flush:RegistryFlush,reject:false}
    FavLoad(true)
    for i=1 to 7
        m.vodFavList.Push({contentId:"favorite-"+i.ToStr(),name:"Favorite "+i.ToStr(),_vodFavKind:"movie"})
    end for
    m.NAV=[{id:"home",label:"Inicio",vodCol:76177}]
    m.navIdx=0 : m.catIdx=0 : m.gridIdx=0 : m.rowOffset=0 : m.region="grid"
    m.items=[] : m.rawItems=[] : m.vodFilter="all" : m.remotePages=0 : m.tunes=0
    m.captureOverviewRenderer=true : m.overviewClears=0 : m.overviewPosters=0
    m.gridArea=OverviewVisual("Group") : m.player={visible:false,channelCode:""} : m.top={visible:true,GetScene:FixtureScene,scene:{dialog:invalid}}
    m.vodDetailMode=""
    m.fixtureHistory=[
      {_historyScope:scope,_historyKind:"vod",contentId:"chapter",_historySeriesMode:true,_historySeriesContentId:"season",name:"Chapter"},
      {_historyScope:scope,_historyKind:"vod",contentId:"other",name:"Other"},
      {_historyScope:scope,_historyKind:"live",_historyLiveConfirmed:true,channelCode:"a",name:"Canal A",_historyColumnId:7},
      {_historyScope:scope,_historyKind:"live",channelCode:"attempt",name:"Attempt",_historyColumnId:7}]
    m.fixtureProgress=[{scope:scope,contentId:"chapter",seriesId:"season",position:90,duration:180},{scope:scope,contentId:"other",seriesId:"",position:45}]
    LoadCategoriesForSection()
    overview=IsHomeShelf("overview")
    check_value("Home starts with actual overview when multiple real rows exist",true,overview)
    valid=false
    if overview then valid=m.homeOverview.rows.Count()=5 and m.homeOverview.rows[0].kind="continue" and m.homeOverview.rows[4].kind="recent-live"
    check_value("Overview composes real typed rows without fake recent channels",true,valid)
    check_value("Initial overview requests no catalog or playback",true,m.remotePages=0 and m.tunes=0)
    valid=false
    if overview then valid=m.gridArea.children.Count()=2 and m.overviewPosters<=10 and OverviewVisibleFrameCount(m.gridArea)=1
    check_value("Actual renderer presents two bounded rows and one focus",true,valid)
    if CheckOverviewHero() and overview
        heroTitle=invalid : heroArtwork=invalid
        for each visual in m.gridArea.children[0].children
            if visual.id="homeOverviewHeroTitle" then heroTitle=visual
            if visual.id="homeOverviewHeroArtwork" then heroArtwork=visual
        end for
        heroValid=false
        if heroTitle<>invalid then heroValid=heroTitle.text="Chapter"
        check_value("Home hero presents the first actual continuing title",true,heroValid)
        heroValid=false
        if heroArtwork<>invalid then heroValid=heroArtwork.width=368 and heroArtwork.height=207 and heroArtwork.width*9=heroArtwork.height*16
        check_value("Home hero uses exact 16:9 artwork within the presentation band",true,heroValid)
        check_value("Home hero reserves its band before actionable rows",true,m.gridArea.children[1].translation[1]>=515 and OverviewVisibleFrameCount(m.gridArea)=1)
        bottom=0
        for each group in m.gridArea.children
            for each tile in group.children
                if tile.kind="Group"
                    for each node in tile.children
                        if node.kind="FocusFrame"
                            extent=group.translation[1]+tile.translation[1]+node.translation[1]+node.frameHeight
                            if extent>bottom then bottom=extent
                        end if
                    end for
                end if
            end for
        end for
        check_value("Both visible rows including focus remain above the logical safe edge",true,bottom>0 and 250+bottom<=1040)
        bars=[]
        for each group in m.gridArea.children
            for each tile in group.children
                if tile.kind="Group"
                    for each visual in tile.children
                        if visual.id="homeOverviewProgressFill" then bars.Push(visual)
                    end for
                end if
            end for
        end for
        check_value("Only the exact unfinished record with known duration shows progress",1,bars.Count())
        half=false
        if bars.Count()=1 then half=bars[0].width=Int(TILE_W()/2) and bars[0].translation[1]=CH_TILE_H()-6
        check_value("Confirmed 90 of 180 seconds renders a half-width bounded progress bar",true,half)
    end if
    valid=false
    if overview
        before=m.overviewPosters
        HandleRemoteKey("down")
        valid=m.homeOverview.rowIndex=1 and m.overviewPosters=before and OverviewVisibleFrameCount(m.gridArea)=1
    end if
    check_value("Moving between visible rows does not recreate artwork",true,valid)
    valid=false
    if overview
        HandleRemoteKey("right")
        key=m.homeOverview.selections.recent
        HandleRemoteKey("up")
        HandleRemoteKey("down")
        valid=m.homeOverview.cardIndex=1 and m.homeOverview.selections.recent=key and m.tunes=0
    end if
    check_value("Row focus restores its own exact card identity without playback",true,valid)
    valid=false
    if overview
        HandleRemoteKey("OK")
        valid=m.opened<>invalid and m.opened.contentId="other" and IsHomeShelf("recent") and m.homeOverviewReturn<>invalid
    end if
    check_value("Explicit selected overview card enters existing scoped shelf/detail",true,valid)
    check_value("Retained detail cannot prematurely restore overview owner",true,not RestoreHomeOverview() and m.homeOverviewReturn<>invalid)
    valid=false
    if overview
        m.vodDetailMode=""
        valid=RestoreHomeOverview() and IsHomeShelf("overview") and m.homeOverview.rowIndex=1 and m.homeOverview.cardIndex=1 and m.gridArea.children.Count()=2 and OverviewVisibleFrameCount(m.gridArea)=1
    end if
    check_value("Final close restores exact overview origin and selected card",true,valid)
    HandleRemoteKey("down")
    for i=1 to 10
        HandleRemoteKey("right")
    end for
    check_value("Horizontal window reaches last actual card without wrapping or retuning",true,m.homeOverview.rowIndex=2 and m.homeOverview.cardIndex=7 and m.tunes=0 and m.homeOverviewRendered.Count()<=10)
    key=m.homeOverview.selections["favorite-movie"]
    HandleRemoteKey("down")
    HandleRemoteKey("up")
    check_value("Returning to row retains offscreen card identity",true,m.homeOverview.rowIndex=2 and m.homeOverview.cardIndex=7 and m.homeOverview.selections["favorite-movie"]=key)
    m.railExtraContentWidth=148
    RenderGrid()
    safe=true
    for each rowGroup in m.gridArea.children
        for each cardGroup in rowGroup.children
            if cardGroup.kind="Group"
                if cardGroup.translation[0] < 0 or cardGroup.translation[0]+TILE_W()+4 > 1680 or rowGroup.translation[1]+cardGroup.translation[1]+CH_TILE_H()+TILE_LABEL_H()+4 > 776 then safe=false
            end if
        end for
    end for
    check_value("Compact rail geometry keeps cards bounded with one focus",true,safe and OverviewVisibleFrameCount(m.gridArea)=1)
    if CheckOverviewHero()
        m.catCache={vivo:[{id:7,name:"News"}]}
        m.itemCache={"vivo:7":[{channelCode:"a",id:"a",posterUrl:"https://fixture.invalid/live.png"}]}
        m.liveCatalogCacheStamps={"categories:vivo":{scope:scope,catalogContext:"fixture",at:1000},"items:vivo:7":{scope:scope,catalogContext:"fixture",at:1000}}
    end if
    HandleRemoteKey("down")
    HandleRemoteKey("down")
    check_value("Down browses to last real Live row without tuning",true,m.homeOverview.rowIndex=4 and m.tunes=0)
    if CheckOverviewHero()
        liveLogo=false
        for each rowGroup in m.gridArea.children
            for each tile in rowGroup.children
                if tile.kind="Group"
                    for each visual in tile.children
                        if visual.kind="Poster" and visual.fixturePosterUrl="https://fixture.invalid/live.png" then liveLogo=true
                    end for
                end if
            end for
        end for
        check_value("Fresh exact Live cache supplies the actual recent channel logo without persistence",true,liveLogo and m.homeOverview.rows[4].cards[0].item.posterUrl=invalid and m.tunes=0)
        row=m.homeOverview.rows[4].cards[0].item
        snapshot=FormatJson(m.itemCache)
        m.liveCatalogCacheStamps["items:vivo:7"].scope=other
        check_value("Foreign cache scope cannot hydrate recent Live artwork",invalid,HomeOverviewLiveArtwork(row).posterUrl)
        m.liveCatalogCacheStamps["items:vivo:7"].scope=scope
        m.liveCatalogCacheStamps["items:vivo:7"].at=880
        check_value("Expired cache cannot hydrate recent Live artwork",invalid,HomeOverviewLiveArtwork(row).posterUrl)
        RenderGrid()
        noLogo=true
        for each rowGroup in m.gridArea.children
            for each tile in rowGroup.children
                if tile.kind="Group"
                    for each visual in tile.children
                        if visual.kind="Poster" and visual.fixturePosterUrl="https://fixture.invalid/live.png" then noLogo=false
                    end for
                end if
            end for
        end for
        check_value("Next render removes previously displayed expired artwork",true,noLogo and OverviewVisibleFrameCount(m.gridArea)=1)
        m.itemCache=ParseJson(snapshot)
        m.liveCatalogCacheStamps["items:vivo:7"]={scope:scope,catalogContext:"fixture",at:1000}
        m.itemCache["vivo:7"][0].posterUrl="https://fixture.invalid/live.png?sig=synthetic"
        check_value("Signed URL cannot escape public cache art policy",invalid,HomeOverviewLiveArtwork(row).posterUrl)
        m.itemCache=ParseJson(snapshot)
        m.catCache.vivo[0].restricted=true
        check_value("Protected category cannot hydrate recent Live artwork",invalid,HomeOverviewLiveArtwork(row).posterUrl)
        m.catCache.vivo[0].restricted=false
        m.itemCache["vivo:7"].Push({channelCode:"a",id:"duplicate",posterUrl:"https://fixture.invalid/other.png"})
        check_value("Contradictory matching channel cannot hydrate artwork",invalid,HomeOverviewLiveArtwork(row).posterUrl)
    end if
    if CheckOverviewHero()
        heroTitle=invalid
        for each visual in m.gridArea.children[0].children
            if visual.id="homeOverviewHeroTitle" then heroTitle=visual
        end for
        heroValid=false
        if heroTitle<>invalid then heroValid=heroTitle.text=SafeStr(m.homeOverview.rows[m.homeOverview.topRow].cards[0].item.name)
        check_value("Scrolling updates hero to the current visible row without tuning",true,heroValid and m.tunes=0)
        noAction=true
        for each visual in m.gridArea.children[0].children
            if visual.id="homeOverviewHeroAction" then noAction=false
        end for
        check_value("Scrolled editorial hero exposes no unreachable action",true,noAction)
    end if
    HandleRemoteKey("OK")
    check_value("Explicit overview Live selection enters existing native shelf only once",true,m.tunes=1 and m.player.visible and IsHomeShelf("recent-live") and m.homeOverviewReturn<>invalid)
    check_value("Active direct Live preserves overview return owner",true,not RestoreHomeOverview() and m.homeOverviewReturn<>invalid)
    m.player.visible=false
    check_value("Direct Live exit restores its exact row focus",true,RestoreHomeOverview() and m.homeOverview.rowIndex=4 and m.homeOverview.cardIndex=0)
    for i=1 to 4
        HandleRemoteKey("up")
    end for
    if CheckOverviewHero()
        heroAction=invalid
        for each node in m.gridArea.children[0].children
            if node.id="homeOverviewHeroAction" then heroAction=node
        end for
        check_value("Top hero has a real information action",true,heroAction<>invalid and heroAction.text="Ver información")
        HandleRemoteKey("up")
        check_value("Up enters hero action with exactly one visible focus",true,m.homeOverviewHeroFocused=true and OverviewVisibleFrameCount(m.gridArea)=1 and m.tunes=1)
        if m.homeOverviewHeroFocused=true
            HandleRemoteKey("down")
            check_value("Down returns to the same first-row card",true,m.homeOverviewHeroFocused<>true and m.homeOverview.cardIndex=0 and OverviewVisibleFrameCount(m.gridArea)=1)
            HandleRemoteKey("up")
            m.opened=invalid
            HandleRemoteKey("OK")
            check_value("Hero opens precise real VOD detail without tuning",true,m.opened<>invalid and m.opened.contentId="chapter" and m.tunes=1)
            m.vodDetailMode=""
            check_value("Returning from hero restores its action, not a different card",true,RestoreHomeOverview() and m.homeOverviewHeroFocused=true and OverviewVisibleFrameCount(m.gridArea)=1)
            HandleRemoteKey("down")
        else
            check_value("Down returns to the same first-row card",true,false)
            check_value("Hero opens precise real VOD detail without tuning",true,false)
            check_value("Returning from hero restores its action, not a different card",true,false)
            if m.region="cats" then HandleRemoteKey("down")
        end if
    end if
    HandleRemoteKey("right")
    selectedKey=m.homeOverview.selections.continue
    HandleRemoteKey("up")
    if CheckOverviewHero() and m.homeOverviewHeroFocused=true then HandleRemoteKey("up")
    check_value("Overview Up leaves the first row for its category controls",true,m.region="cats" and m.homeOverview.cardIndex=1)
    HandleRemoteKey("down")
    check_value("Category return restores the same selected card and logical index",true,m.region="grid" and m.homeOverview.cardIndex=1 and m.gridIdx=1 and m.homeOverview.selections.continue=selectedKey)
    m.opened=invalid
    HandleRemoteKey("OK")
    check_value("OK after category return opens the visible content",true,m.opened<>invalid and m.opened.contentId="other")
    if m.homeOverviewReturn<>invalid
        m.vodDetailMode=""
        m.player.visible=false
        RestoreHomeOverview()
    end if
    valid=false
    if overview
        if CheckOverviewHero()
            HandleRemoteKey("up")
            check_value("Hero scope guard starts with a visible action",true,m.homeOverviewHeroFocused=true and OverviewVisibleFrameCount(m.gridArea)=1)
        end if
        m.scope=other
        m.opened=invalid
        OpenItem(m.gridIdx)
        valid=m.opened=invalid and m.tunes=1
    end if
    check_value("Retired overview scope never opens prior content",true,valid)
    if CheckOverviewHero()
        check_value("Empty replacement scope removes previous hero and focus",true,m.gridArea.children.Count()=0 and m.region="cats" and m.homeOverviewHeroFocused<>true)
        ExerciseOverviewPanorama()
    end if
end sub

function CurrentOverviewHeroArtwork() as Dynamic
    if m.gridArea.children.Count() = 0 then return invalid
    for each visual in m.gridArea.children[0].children
        if visual.id="homeOverviewHeroArtwork" then return visual.fixturePosterUrl
    end for
    return invalid
end function

sub ExerciseOverviewPanorama()
    scope="v1:aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa"
    other="v1:bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb"
    m.scope=scope : m.region="grid" : m.homeOverview=invalid
    portrait="https://fixture.invalid/portrait.png"
    panorama="https://fixture.invalid/panorama.png"
    m.fixtureHistory=[{_historyScope:scope,_historyKind:"vod",contentId:"film",name:"Film",posterUrl:portrait}]
    m.fixtureProgress=[{scope:scope,contentId:"film",seriesId:"",position:12}]
    LoadCategoriesForSection()
    item=m.homeOverview.rows[0].cards[0].item
    key=VodMetadataCacheKey("detail",item,"film","1")
    now=CreateObject("roDateTime").AsSeconds()
    detail={contentId:"film",backdropUrl:panorama,posterUrl:portrait}
    m.vodMetadataCache=[{scope:scope,key:key,at:now,data:FormatJson(detail)}]
    RenderGrid()
    check_value("Hero uses an explicit panoramic field from the exact fresh detail",panorama,CurrentOverviewHeroArtwork())
    check_value("Panorama never alters the navigable card or saved history",true,item.posterUrl=portrait and m.fixtureHistory[0].posterUrl=portrait and m.tunes=1)
    m.vodMetadataCache[0].scope=other
    RenderGrid()
    check_value("Foreign detail cache falls back to its own portrait",portrait,CurrentOverviewHeroArtwork())
    m.vodMetadataCache[0].scope=scope
    m.vodMetadataCache[0].at=now-121
    RenderGrid()
    check_value("Expired hero panorama returns to its own portrait",portrait,CurrentOverviewHeroArtwork())
    m.vodMetadataCache[0].at=now
    detail.contentId="different"
    m.vodMetadataCache[0].data=FormatJson(detail)
    RenderGrid()
    check_value("Contradictory detail identity cannot supply the hero",portrait,CurrentOverviewHeroArtwork())
    detail.contentId="film"
    detail.backdropUrl=panorama+"?sig=synthetic"
    m.vodMetadataCache[0].data=FormatJson(detail)
    RenderGrid()
    check_value("Signed panorama is not reused as homepage artwork",portrait,CurrentOverviewHeroArtwork())
    detail.backdropUrl=panorama
    detail.restricted=true
    m.vodMetadataCache[0].data=FormatJson(detail)
    RenderGrid()
    check_value("Protected detail cannot supply homepage art",portrait,CurrentOverviewHeroArtwork())
end sub

sub ExerciseOverviewReads()
    scope="v1:aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa"
    m.scope=scope : m.countOverviewReads=true : m.overviewHistoryReads=0
    m.captureOverviewRoute=true
    m.NAV=[{id:"home",label:"Inicio",vodCol:76177}]
    m.navIdx=0 : m.catIdx=0 : m.gridIdx=0 : m.rowOffset=0 : m.region="grid"
    m.items=[] : m.rawItems=[] : m.vodFilter="all" : m.remotePages=0 : m.tunes=0
    m.player={visible:false,channelCode:""} : m.vodDetailMode=""
    m.fixtureHistory=[
      {_historyScope:scope,_historyKind:"vod",contentId:"episode",name:"Chapter",_historySeriesMode:true,_historySeriesContentId:"season"},
      {_historyScope:scope,_historyKind:"vod",contentId:"movie",name:"Movie"}]
    m.fixtureProgress=[{scope:scope,contentId:"episode",seriesId:"season",position:42}]
    LoadCategoriesForSection()
    check_value("One scoped history snapshot feeds all overview rows",1,m.overviewHistoryReads)
    MoveHomeOverview("down")
    before=m.overviewHistoryReads
    OpenItem(m.gridIdx)
    check_value("Explicit selection revalidates only its real source before route",true,m.overviewHistoryReads-before<=3 and m.opened<>invalid)
end sub

sub ExerciseOverviewFilter()
    scope="v1:aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa"
    m.scope=scope : m.vodFilter="only_h264"
    m.fixtureHistory=[{_historyScope:scope,_historyKind:"vod",contentId:"unknown",name:"Unknown codec"},{_historyScope:scope,_historyKind:"live",_historyLiveConfirmed:true,channelCode:"a",name:"Canal A",_historyColumnId:7}]
    m.fixtureProgress=[]
    rows=BuildHomeOverviewRows()
    check_value("Explicit video filter hides unknown VOD but not confirmed Live",true,rows.Count()=1 and rows[0].kind="recent-live")
    m.vodFilter="all"
    rows=BuildHomeOverviewRows()
    check_value("All-content preference restores real VOD and Live",true,rows.Count()=2 and rows[0].kind="recent" and rows[1].kind="recent-live")
end sub

sub ExerciseOverviewSingle()
    scope="v1:aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa"
    m.scope=scope : m.captureOverviewRoute=true
    m.NAV=[{id:"home",label:"Inicio",vodCol:76177}]
    m.navIdx=0 : m.catIdx=0 : m.gridIdx=0 : m.rowOffset=0 : m.region="grid"
    m.items=[] : m.rawItems=[] : m.vodFilter="all" : m.remotePages=0 : m.tunes=0
    m.player={visible:false,channelCode:""} : m.vodDetailMode=""
    m.fixtureHistory=[{_historyScope:scope,_historyKind:"live",_historyLiveConfirmed:true,channelCode:"a",name:"Canal A",_historyColumnId:7}]
    m.fixtureProgress=[]
    LoadCategoriesForSection()
    valid=false
    if IsHomeShelf("overview") then valid=m.homeOverview.rows.Count()=1 and m.homeOverview.rows[0].kind="recent-live"
    check_value("A single genuine local row is shown by default",true,valid)
    check_value("One local row needs no remote catalog or automatic tune",true,m.remotePages=0 and m.tunes=0)
    OpenItem(m.gridIdx)
    check_value("Explicit single-row card uses actual native Live route",true,m.tunes=1 and IsHomeShelf("recent-live"))
    m.fixtureHistory=[] : m.player.visible=false : m.homeOverviewReturn=invalid : m.remotePages=0
    LoadCategoriesForSection()
    check_value("No genuine rows still falls back to real exploration",true,IsHomeShelf("explore") and m.remotePages=1)
end sub

sub ExerciseOverviewFavoriteOptions()
    scope="v1:aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa"
    m.scope=scope
    original=FormatJson([{scope:scope,items:[],vodItems:[{contentId:"movie",name:"Real movie",_vodFavKind:"movie"}]}])
    m.reg={data:{favoritesScopedV1:original},Exists:RegistryExists,Read:RegistryRead,Write:RegistryWrite,Delete:RegistryDelete,Flush:RegistryFlush,reject:false,mutatingRejects:0,flushes:0}
    FavLoad(true)
    m.NAV=[{id:"home",label:"Inicio",vodCol:76177}]
    m.navIdx=0 : m.catIdx=0 : m.gridIdx=0 : m.rowOffset=0 : m.region="grid"
    m.items=[] : m.rawItems=[] : m.vodFilter="all" : m.remotePages=0 : m.tunes=0
    m.player={visible:false,channelCode:""} : m.vodDetailMode=""
    m.top={visible:true,GetScene:FixtureScene,scene:{dialog:invalid}}
    m.fixtureHistory=[{_historyScope:scope,_historyKind:"live",_historyLiveConfirmed:true,channelCode:"a",name:"Canal A",_historyColumnId:7}]
    m.fixtureProgress=[]
    LoadCategoriesForSection()
    HandleRemoteKey("options")
    dlg=m.vodFavoriteDialog
    check_value("Options on overview favorite opens existing cancel-first action",true,dlg<>invalid and dlg.buttons[0]="Cancelar" and dlg.buttons[1]="Quitar de Favoritos")
    if dlg<>invalid then SelectFavoriteAction(dlg,0)
    check_value("Canceled favorite returns exact overview card without writing",true,dlg<>invalid and IsHomeShelf("overview") and m.homeOverview.rowIndex=0 and m.reg.data.favoritesScopedV1=original)
    m.top.scene.dialog=invalid
    HandleRemoteKey("options")
    dlg=m.vodFavoriteDialog
    if dlg<>invalid then SelectFavoriteAction(dlg,1)
    check_value("Removing favorite recomposes remaining genuine Live row",true,dlg<>invalid and FavoriteVodRows("movie").Count()=0 and IsHomeShelf("overview") and m.homeOverview.rows.Count()=1 and m.homeOverview.rows[0].kind="recent-live")
    m.top.scene.dialog=invalid
    if IsHomeShelf("overview") and m.homeOverview.rows.Count()=1 then HandleRemoteKey("options")
    check_value("Explicit Live context option toggles actual favorite without tuning",true,m.favs.a<>invalid and m.tunes=0 and IsHomeShelf("overview"))
    check_value("No contextual option starts playback or requests remote catalog",true,m.tunes=0 and m.remotePages=0)
    if not CheckOverviewFavoriteOptionsExtended() then return
    m.reg.data.favoritesScopedV1=original
    FavLoad(true)
    m.homeOverview=invalid
    LoadCategoriesForSection()
    m.top.scene.dialog=invalid
    HandleRemoteKey("options")
    dlg=m.vodFavoriteDialog
    if dlg<>invalid then OnVodFavoriteChoice({node:dlg,GetRoSGNode:EventNode,GetField:OverviewDialogClosed})
    check_value("Back close restores favorite overview without mutation",true,dlg<>invalid and IsHomeShelf("overview") and m.reg.data.favoritesScopedV1=original)
    m.top.scene.dialog=invalid
    HandleRemoteKey("options")
    fresh=m.vodFavoriteDialog
    if dlg<>invalid then SelectFavoriteAction(dlg,1)
    check_value("Retired dialog cannot consume or restore a replacement",true,fresh<>invalid and m.vodFavoriteDialog<>invalid and m.vodFavoriteDialog.serial=fresh.serial and m.homeOverviewReturn<>invalid and m.reg.data.favoritesScopedV1=original)
    m.scope="v1:bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb"
    if fresh<>invalid then SelectFavoriteAction(fresh,1)
    check_value("Changed scope rejects old favorite action and abandons return",true,m.vodFavoriteDialog=invalid and m.homeOverviewReturn=invalid and IsHomeShelf("overview") and m.items.Count()=0 and m.reg.data.favoritesScopedV1=original)
    check_value("Empty favorite overview returns category focus without tuning or requesting data",true,m.region="cats" and m.gridState="empty" and m.remotePages=0 and m.tunes=0)
end sub

function OverviewDialogClosed() as String
    return "wasClosed"
end function

sub ExerciseOverviewFocusOwnership()
    scope="v1:aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa"
    other="v1:bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb"
    m.scope=scope
    first={contentId:"first",name:"Uno"}
    second={contentId:"second",name:"Dos"}
    row={scope:scope,kind:"recent",cards:[{key:"first",item:first},{key:"second",item:second}]}
    prior={scope:scope,rows:[row],rowIndex:0,cardIndex:0,topRow:0,selections:{recent:"first"}}
    m.homeOverview=prior
    m.items=[first] : m.rawItems=m.items : m.gridIdx=0 : m.rowOffset=0
    SetHomeOverviewFocus(0,1)
    check_value("Owned overview card commits exact grid projection",true,m.homeOverview.cardIndex=1 and m.gridIdx=1 and m.items.Count()=2 and m.items[1].contentId="second")
    check_value("Prior overview value is unchanged when successor selection commits",true,prior.cardIndex=0 and prior.selections.recent="first")
    SetHomeOverviewFocus(0,5)
    check_value("Invalid card index preserves current projection",true,m.homeOverview.cardIndex=1 and m.gridIdx=1 and m.items[1].contentId="second")
    m.scope=other
    replacement={contentId:"replacement"}
    m.items=[replacement] : m.rawItems=m.items : m.gridIdx=0 : m.rowOffset=3
    SetHomeOverviewFocus(0,0)
    check_value("Retired scope cannot overwrite replacement grid or selection",true,m.homeOverview.cardIndex=1 and m.homeOverview.selections.recent="second" and m.items.Count()=1 and m.items[0].contentId="replacement" and m.gridIdx=0 and m.rowOffset=3)
    m.scope=scope
    m.homeOverview={scope:scope,rows:[{scope:other,kind:"recent",cards:row.cards}],rowIndex:0,cardIndex:0,topRow:0,selections:{recent:"first"}}
    m.items=[replacement] : m.rawItems=m.items : m.gridIdx=0 : m.rowOffset=3
    SetHomeOverviewFocus(0,1)
    check_value("Foreign row within current owner cannot project cards",true,m.homeOverview.cardIndex=0 and m.items.Count()=1 and m.items[0].contentId="replacement" and m.rowOffset=3)
end sub
