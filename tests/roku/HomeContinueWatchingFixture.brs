function CurrentWatchScope() as Dynamic
    return m.scope
end function
function HistoryItems() as Object
    return m.history
end function
function ReadVodWatchSnapshot() as Object
    return m.progress
end function
function SafeStr(value as Dynamic) as String
    if value = invalid then return ""
    return value.ToStr()
end function
function Tern(value as Boolean, yes as Dynamic, no as Dynamic) as Dynamic
    if value then return yes
    return no
end function
function IsFavCat(cat as Object) as Boolean
    return false
end function
sub RetireCatalogItemTask()
    m.itemTask = invalid
end sub
function RestoreVodPageCache(now as Integer) as Boolean
    return false
end function
sub LoadVodPage(page as Integer)
    m.remotePages++
end sub
sub RenderHeader()
end sub
sub RenderCategories()
end sub
sub RenderGrid()
end sub
sub MaybeEnterPending()
end sub
sub EnsureRowVisible()
end sub
function IsVodFilterContext() as Boolean
    return true
end function
function VodCodecForItem(row as Object) as String
    return ""
end function
sub OpenVodDetail(item as Object)
    m.opened = item
    m.vodDetailItem = item
    m.vodDetailMode = "movie"
end sub
function OfferVodResumeChoice(contentId as String, seriesId as String) as Dynamic
    m.offered = [contentId,seriesId]
    return true
end function
sub StartVodPlayback(it as Object, seriesMode as Boolean, seriesId as String, retry = invalid as Dynamic)
    m.started = {contentId:it.contentId,seriesId:seriesId,retry:retry}
end sub
sub Main()
    m.failures = 0
    if IncludeOverviewOptions()
        CheckOverviewContinueOptions()
        return
    end if
    if IncludeLegacyDescriptor()
        CheckLegacyContinueDescriptor()
        return
    end if
    if IncludeOverviewReturn()
        CheckOverviewActualClose()
        return
    end if
    if IncludeRemoveProgress()
        CheckRemoveProgress()
        return
    end if
    m.scope = "v1:aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa"
    other = "v1:bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb"
    m.history = [
       {_historyScope:m.scope,_historyKind:"vod",contentId:"same",name:"Episode",_historySeriesMode:true,_historySeriesContentId:"season"},
       {_historyScope:m.scope,_historyKind:"vod",contentId:"same",name:"Movie",_historySeriesMode:false},
       {_historyScope:m.scope,_historyKind:"vod",contentId:"done",name:"Completed"},
       {_historyScope:m.scope,_historyKind:"vod",contentId:"locked",name:"Locked",isLock:true},
       {_historyScope:other,_historyKind:"vod",contentId:"foreign",name:"Foreign"},
       {_historyScope:m.scope,_historyKind:"vod",contentId:"ambiguous",name:"Duplicate A"},
       {_historyScope:m.scope,_historyKind:"vod",contentId:"ambiguous",name:"Duplicate B"},
       {_historyScope:m.scope,_historyKind:"vod",contentId:"repeat",name:"Duplicate progress"},
       {_historyScope:m.scope,_historyKind:"live",contentId:"live",name:"Live"},
       {_historyScope:m.scope,_historyKind:"vod",contentId:"badparent",name:"No parent",_historySeriesMode:true}
    ]
    m.progress = [
       {scope:m.scope,contentId:"same",seriesId:"season",position:42,duration:100},
       {scope:m.scope,contentId:"same",seriesId:"",position:15},
       {scope:m.scope,contentId:"done",seriesId:"",position:99,duration:100,completed:true},
       {scope:m.scope,contentId:"locked",seriesId:"",position:20},
       {scope:other,contentId:"foreign",seriesId:"",position:20},
       {scope:m.scope,contentId:"ambiguous",seriesId:"",position:20},
       {scope:m.scope,contentId:"repeat",seriesId:"",position:20},
       {scope:m.scope,contentId:"repeat",seriesId:"",position:21},
       {scope:m.scope,contentId:"live",seriesId:"",position:20},
       {scope:m.scope,contentId:"badparent",seriesId:"",position:20}
    ]
    m.NAV = [{id:"home",vodCol:76177,label:"Inicio"}]
    m.VOD_GENRES = [{name:"Todas",tag:""}]
    m.navIdx = 0 : m.catIdx = 0 : m.gridIdx = 0 : m.rowOffset = 0
    m.region = "nav" : m.vodFilter = "all"
    m.items = [] : m.rawItems = []
    m.remotePages = 0 : m.player = {visible:false}
    m.vodDetailOverlay = {visible:true}
    LoadCategoriesForSection()
    if IncludeContinueJourney()
        check_value("Home exposes overview plus existing real continue and exploration choices", true, m.categories.Count() = 4 and m.categories[0].homeShelf = "continue" and m.categories[1].homeShelf = "explore" and m.categories[2].homeShelf = "recent" and m.categories[3].homeShelf = "overview")
        m.catIdx=0
        LoadItemsForCurrentCategory()
        check_value("Continue uses exact scoped incomplete unique history and progress", true, m.items.Count() = 2 and m.items[0].name = "Episode" and m.items[1].name = "Movie")
        check_value("Local shelf does not request catalog pages", 0,m.remotePages)
        check_value("Continuation progress is not fabricated", true, m.items.Count() = 2 and m.items[0]._homeWatchPosition = 42 and m.items[1]._homeWatchPosition = 15)
        OpenItem(0)
        check_value("Explicit selection enters actual detail for exact episode", true,m.opened <> invalid and m.opened._historySeriesContentId = "season")
        if m.opened <> invalid then StartVodDetailPlayback("choose")
        check_value("Detail offers resume for actual episode parent", true,m.offered <> invalid and m.offered[0] = "same" and m.offered[1] = "season")
        check_value("No playback starts before explicit resume", invalid,m.started)
        if m.opened <> invalid then StartVodDetailPlayback("resume",{mode:"resume",scope:m.scope,contentId:"same",seriesId:"season",position:42})
        check_value("Accepted resume hands off exact scoped episode and position", true,m.started <> invalid and m.started.contentId = "same" and m.started.seriesId = "season" and m.started.retry.position = 42)
        m.opened = invalid
        m.scope = other
        OpenItem(0)
        check_value("Account context change rejects previously visible row", invalid,m.opened)
        check_value("Namespace change exposes only the new scoped row", true,m.items.Count() = 1 and m.items[0].name = "Foreign")
        m.scope = "v1:aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa"
        m.catIdx = 1
        if m.categories.Count() > 1 then LoadItemsForCurrentCategory()
        check_value("Exploration still requests genuine catalog", 1,m.remotePages)
        return
    end if
    ' La ruta de recientes parte de una exploración real, sin depender del ejercicio de reanudación.
    m.catIdx = 1
    if m.categories.Count() > 1 then LoadItemsForCurrentCategory()
    LoadCategoriesForSection()
    m.opened = invalid : m.started = invalid : m.offered = invalid
    if m.categories.Count() >= 3
        m.catIdx = 2
        LoadItemsForCurrentCategory()
    end if
    check_value("Recent VOD reads real unique admitted local history", true, m.items.Count() = 4 and m.items[0].name = "Episode" and m.items[2].name = "Completed" and m.items[3].name = "Duplicate progress")
    check_value("Local recent shelf has no fabricated progress", true, m.items.Count() > 2 and m.items[2]._homeWatchPosition = invalid)
    check_value("Recent shelf loads without catalog request", 1,m.remotePages)
    check_value("Recent shelf does not start playback", invalid,m.started)
    if m.categories.Count() >= 3 and m.items.Count() > 0
        OpenItem(0)
        if m.opened <> invalid then StartVodDetailPlayback("choose")
    end if
    check_value("Recent episode chooses exact historical parent without autoplay",true,m.offered <> invalid and m.offered[1] = "season" and m.started = invalid)
    m.content = {visible:false} : m.rail = {visible:false}
    m.region = "grid" : m.gridIdx = 0
    m.top = {SetFocus:RecentFixtureFocus,visible:true,focused:false}
    m.vodDetailOverlay = {visible:true,GetChildren:RecentFixtureChildren,RemoveChildren:RecentFixtureRemove}
    first = m.history.Shift()
    m.history.Push(first)
    if m.categories.Count() >= 3 and m.opened <> invalid then CloseVodDetail()
    check_value("Closing actual detail returns to original local shelf and focus", true,m.top.focused and m.catIdx = 2 and m.region = "grid" and m.content.visible and m.rail.visible and not m.vodDetailOverlay.visible)
    selected = m.items[m.gridIdx]
    check_value("Return preserves exact episode when history ordering changes", true,selected <> invalid and selected.contentId = "same" and selected._historySeriesContentId = "season")
    m.scope = other : m.opened = invalid
    if m.categories.Count() >= 3 then OpenItem(m.gridIdx)
    check_value("Recent old scope rejects playback and refreshes own rows",true,m.opened = invalid and m.items.Count() = 1 and m.items[0].name = "Foreign")
    m.scope = "v1:aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa"
    m.history = [] : m.progress = []
    LoadCategoriesForSection()
    check_value("Empty continuation remains understandable without fake recommendations", true,m.categories.Count() = 3 and m.catIdx = 1)
    check_value("Empty continuation does not fabricate rows", 0,m.items.Count())
end sub

sub CycleVodFilter()
    m.filterCycles++
end sub
sub ShowVodFavoriteOptions()
end sub
sub CheckRemoveProgress()
    m.scope = "v1:aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa"
    m.NAV = [{id:"home",vodCol:76177,label:"Inicio"}] : m.navIdx = 0 : m.catIdx = 0
    m.categories = [{homeShelf:"continue",tag:""}]
    other = "v1:bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb"
    m.history = [{_historyScope:m.scope,_historyKind:"vod",contentId:"same",name:"Episode",_historySeriesMode:true,_historySeriesContentId:"season"},{_historyScope:m.scope,_historyKind:"vod",contentId:"same",name:"Movie"},{_historyScope:m.scope,_historyKind:"vod",contentId:"same",name:"Other episode",_historySeriesMode:true,_historySeriesContentId:"other-season"}]
    m.progress = [{scope:m.scope,contentId:"same",seriesId:"season",position:42},{scope:m.scope,contentId:"same",seriesId:"",position:10},{scope:m.scope,contentId:"same",seriesId:"other-season",position:22},{scope:other,contentId:"same",seriesId:"season",position:19},{contentId:"legacy",seriesId:"",position:5},"malformed"]
    m.reg = {data:{watchProgress:FormatJson(m.progress),historyScopedV1:"history-unchanged",favoritesScopedV1:"favorites-unchanged"},Exists:RemoveRegistryExists,Read:RemoveRegistryRead,Write:RemoveRegistryWrite,Flush:RemoveRegistryFlush}
    m.items = HomeContinueWatchingRows()
    m.homeContinueScope = m.scope
    m.player = {visible:false} : m.region = "grid" : m.gridState = "ready" : m.gridIdx = 0
    m.rawItems = m.items : m.rowOffset = 0 : m.vodFilter = "all"
    m.vodDetailMode = "" : m.filterCycles = 0
    m.scene = {}
    m.top = {visible:true,GetScene:RemoveFixtureScene,scene:m.scene}
    if IncludeRemovalRejections()
        HandleRemoteKey("options")
        dlg = m.scene.dialog
        check_value("Options on a real Continue episode offers cancel-first removal", true, dlg <> invalid and dlg.buttons[0] = "Cancelar" and dlg.buttons[1] = "Quitar progreso")
        original = m.reg.data.watchProgress
        OnHomeContinueOptions(RemoveEvent(dlg,"buttonSelected",0))
        check_value("Cancel closes the prompt without editing progress", true, dlg.close and m.homeContinueDialog = invalid and m.reg.data.watchProgress = original)
        dlg = OpenRemoveFixture()
        OnHomeContinueOptions(RemoveEvent(dlg,"wasClosed",invalid))
        check_value("Closing dialog without choosing cannot remove progress", original, m.reg.data.watchProgress)
        dlg = OpenRemoveFixture()
        m.gridIdx = 1
        OnHomeContinueOptions(RemoveEvent(dlg,"buttonSelected",1))
        check_value("Changing selected row rejects earlier confirmation", original, m.reg.data.watchProgress)
        m.gridIdx = 0
        dlg = OpenRemoveFixture()
        m.scope = other
        OnHomeContinueOptions(RemoveEvent(dlg,"buttonSelected",1))
        check_value("Scope change rejects earlier confirmation", original, m.reg.data.watchProgress)
        m.scope = m.homeContinueScope
        dlg = OpenRemoveFixture()
        m.reg.rejectWrite = true
        OnHomeContinueOptions(RemoveEvent(dlg,"buttonSelected",1))
        check_value("Write failure keeps progress and visible card", true, m.reg.data.watchProgress = original and m.items.Count() = 3 and m.notice = "No se pudo quitar el progreso")
        m.reg.rejectWrite = false
        dlg = OpenRemoveFixture()
        m.reg.rejectWriteAfterMutation = true
        OnHomeContinueOptions(RemoveEvent(dlg,"buttonSelected",1))
        check_value("An unconfirmed write mutation is rolled back to owned prior bytes", true, m.reg.data.watchProgress = original and m.items.Count() = 3)
        dlg = OpenRemoveFixture()
        m.reg.rejectFlush = true
        OnHomeContinueOptions(RemoveEvent(dlg,"buttonSelected",1))
        check_value("Flush failure restores previous bytes and keeps the card", true, m.reg.data.watchProgress = original and m.items.Count() = 3 and m.notice = "No se pudo quitar el progreso")
        m.reg.rejectFlush = false
        dlg = OpenRemoveFixture()
        newer = ParseJson(original)
        newer[0].position = 43
        m.reg.data.watchProgress = FormatJson(newer)
        OnHomeContinueOptions(RemoveEvent(dlg,"buttonSelected",1))
        check_value("A changed position is not removed by an old prompt", FormatJson(newer), m.reg.data.watchProgress)
        m.reg.data.watchProgress = original
        dlg = OpenRemoveFixture()
        duplicate = ParseJson(original)
        duplicate.Push(ParseJson(FormatJson(duplicate[0])))
        m.reg.data.watchProgress = FormatJson(duplicate)
        OnHomeContinueOptions(RemoveEvent(dlg,"buttonSelected",1))
        check_value("Ambiguous records cannot be removed by a stale prompt", FormatJson(duplicate), m.reg.data.watchProgress)
        m.reg.data.watchProgress = original
        return
    end if
    ' Los rechazos y la eliminación son escenarios independientes; la cadena destructiva permanece unida.
    original = m.reg.data.watchProgress
    dlg = OpenRemoveFixture()
    OnHomeContinueOptions(RemoveEvent(dlg,"buttonSelected",1))
    expected = ParseJson(original)
    expected.Shift()
    check_value("Confirmation removes only selected scoped child and parent", FormatJson(expected), m.reg.data.watchProgress)
    check_value("Actual shelf refresh keeps movie and other season", true, m.items.Count() = 2 and m.items[0].name = "Movie" and m.items[1].name = "Other episode")
    check_value("History and favorites are unchanged and no playback starts", true, m.reg.data.historyScopedV1 = "history-unchanged" and m.reg.data.favoritesScopedV1 = "favorites-unchanged" and m.started = invalid)
    check_value("Successful removal reports truthful outcome", "Progreso eliminado", m.notice)
    OnHomeContinueOptions(RemoveEvent(dlg,"buttonSelected",1))
    check_value("Duplicate confirmation cannot remove a second entry", FormatJson(expected), m.reg.data.watchProgress)
    m.favoritesScope = m.scope
    m.gridIdx = 0
    dlg = OpenRemoveFixture()
    check_value("Movie keeps existing favorite and filter choices", true, dlg.buttons.Count() = 4 and dlg.buttons[2] = "Cambiar filtro" and dlg.buttons[3] = "Agregar a Favoritos")
    OnHomeContinueOptions(RemoveEvent(dlg,"buttonSelected",2))
    check_value("Filter remains independent from destructive removal", true, m.filterCycles = 1 and m.reg.data.watchProgress = FormatJson(expected))
    dlg = OpenRemoveFixture()
    m.top.visible = false
    OnHomeContinueOptions(RemoveEvent(dlg,"buttonSelected",1))
    check_value("Hidden screen cannot apply an earlier confirmation", FormatJson(expected), m.reg.data.watchProgress)
    m.top.visible = true
    dlg = OpenRemoveFixture()
    OnHomeContinueOptions(RemoveEvent(dlg,"buttonSelected",1))
    expected.Shift()
    check_value("Movie removal uses empty parent without deleting episode", true, m.reg.data.watchProgress = FormatJson(expected) and m.items.Count() = 1 and m.items[0].name = "Other episode")
    m.gridIdx = 0
    dlg = OpenRemoveFixture()
    OnHomeContinueOptions(RemoveEvent(dlg,"buttonSelected",1))
    expected.Shift()
    check_value("Removing the last eligible card leaves a truthful empty shelf", true, m.reg.data.watchProgress = FormatJson(expected) and m.items.Count() = 0 and m.gridState = "empty" and m.started = invalid)
end sub
function RemoveFixtureScene() as Object
    return m.scene
end function

function RemoveRegistryExists(key as String) as Boolean
    return m.data.DoesExist(key)
end function
function RemoveRegistryRead(key as String) as String
    return m.data[key]
end function
function RemoveRegistryWrite(key as String,value as String) as Boolean
    if m.rejectWrite = true then return false
    m.data[key] = value
    if m.rejectWriteAfterMutation = true
        m.rejectWriteAfterMutation = false
        return false
    end if
    return true
end function
function RemoveRegistryFlush() as Boolean
    return m.rejectFlush <> true
end function
function RemoveFixtureRegistry() as Object
    return m.reg
end function
function RemoveDialogSame(other as Object) as Boolean
    return m.serial = other.serial
end function
function RemoveFixtureDialog() as Object
    if m.dialogSerial = invalid then m.dialogSerial = 0
    m.dialogSerial++
    return {serial:m.dialogSerial,IsSameNode:RemoveDialogSame,ObserveField:RemoveObserveDialog,UnobserveField:RemoveUnobserveDialog,close:false}
end function
function RemoveObserveDialog(field as String,callback as String) as Boolean
    return true
end function
sub RemoveUnobserveDialog(field as String)
end sub
sub ShowUiNotice(text as String)
    m.notice = text
end sub


function OpenRemoveFixture() as Dynamic
    m.scene.dialog = invalid
    HandleRemoteKey("options")
    return m.scene.dialog
end function
function RemoveEvent(dlg as Object, field as String,value as Dynamic) as Object
    return {node:dlg,field:field,value:value,GetRoSGNode:RemoveEventNode,GetField:RemoveEventField,GetData:RemoveEventValue}
end function
function RemoveEventNode() as Object
    return m.node
end function
function RemoveEventField() as String
    return m.field
end function
function RemoveEventValue() as Dynamic
    return m.value
end function

function VodCacheArtwork(value as Dynamic) as Boolean
    return false
end function

sub RecentFixtureFocus(value as Boolean)
    m.focused = value
end sub
function RecentFixtureChildren(count as Integer, index as Integer) as Object
    return []
end function
sub RecentFixtureRemove(rows as Object)
end sub
sub RetireEpisodePosterArtwork()
end sub
sub RetireVodDetailPoster()
end sub
sub RetireVodDetailWarning()
end sub
sub RetireVodDetailTask()
end sub
sub RetireVodDetailProbe()
end sub

sub CheckOverviewActualClose()
    m.scope = "v1:aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa"
    m.history=[{_historyScope:m.scope,_historyKind:"vod",contentId:"episode",name:"Chapter",_historySeriesMode:true,_historySeriesContentId:"season"},{_historyScope:m.scope,_historyKind:"vod",contentId:"movie",name:"Movie"}]
    m.progress=[{scope:m.scope,contentId:"episode",seriesId:"season",position:42}]
    m.NAV=[{id:"home",vodCol:76177,label:"Inicio"}]
    m.navIdx=0 : m.catIdx=0 : m.gridIdx=0 : m.rowOffset=0 : m.region="grid"
    m.items=[] : m.rawItems=[] : m.remotePages=0 : m.vodFilter="all"
    m.player={visible:false}
    m.top={SetFocus:RecentFixtureFocus,visible:true,focused:false}
    m.content={visible:true} : m.rail={visible:true}
    m.vodDetailOverlay={visible:false,GetChildren:RecentFixtureChildren,RemoveChildren:RecentFixtureRemove}
    m.vodDetailMode=""
    LoadCategoriesForSection()
    check_value("Actual Home dispatch exposes overview for two real rows",true,IsHomeShelf("overview") and m.homeOverview.rows.Count()=2)
    OpenItem(m.gridIdx)
    check_value("Overview detail enters existing Continue route with exact origin",true,m.opened<>invalid and m.opened.contentId="episode" and IsHomeShelf() and m.homeOverviewReturn<>invalid and m.homeOverviewReturn.kind="continue")
    CloseVodDetail()
    check_value("Actual final CloseVodDetail returns to overview focus",true,IsHomeShelf("overview") and m.homeOverviewReturn=invalid and m.homeOverview.rowIndex=0 and m.homeOverview.cardIndex=0 and m.top.focused)
end sub

sub CheckLegacyContinueDescriptor()
    m.scope="v1:aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa"
    m.history=[{_historyScope:m.scope,_historyKind:"vod",contentId:"episode",name:"Real episode",_historySeriesMode:true,_historySeriesContentId:"season",posterUrl:"https://fixture.invalid/private.jpg?token=private",showPosterUrl:"https://fixture.invalid/public.jpg",vodUrl:"https://fixture.invalid/media.mp4?auth=private",channelUrl:"https://fixture.invalid/live.m3u8",headers:{Authorization:"private"},sessionToken:"private"}]
    m.progress=[{scope:m.scope,contentId:"episode",seriesId:"season",position:42}]
    rows=HomeContinueWatchingRows()
    valid=false
    if rows.Count()=1 then valid=rows[0].name="Real episode" and rows[0].contentId="episode" and rows[0]._historySeriesContentId="season" and rows[0]._homeWatchPosition=42 and rows[0]._homeContinueScope=m.scope
    check_value("Continue retains factual title parent scope and playback position",true,valid)
    valid=false
    if rows.Count()=1 then valid=rows[0].posterUrl="https://fixture.invalid/public.jpg" and rows[0].showPosterUrl=invalid
    check_value("Continue retains valid public artwork instead of private signed URL",true,valid)
    valid=false
    if rows.Count()=1 then valid=rows[0].vodUrl=invalid and rows[0].channelUrl=invalid and rows[0].headers=invalid and rows[0].sessionToken=invalid
    check_value("Legacy history transport and authorization fields never reach the Continue projection",true,valid)
    m.history[0].showPosterUrl="https://fixture.invalid/invalid.jpg?token=private"
    rows=HomeContinueWatchingRows()
    check_value("Without vetted artwork the descriptor omits image URLs",true,rows.Count()=1 and rows[0].posterUrl=invalid and rows[0].showPosterUrl=invalid)
    m.history[0].name="https://fixture.invalid/private?token=secret"
    m.history[0].title="Real title alias"
    rows=HomeContinueWatchingRows()
    check_value("Safe title alias survives a legacy URL name",true,rows.Count()=1 and rows[0].name="Real title alias")
    m.history[0].title="https://fixture.invalid/private?token=another"
    check_value("Without real label a legacy row is not offered",0,HomeContinueWatchingRows().Count())
    m.history[0].Delete("name")
    m.history[0].title="Title only"
    rows=HomeContinueWatchingRows()
    check_value("A real title alias remains usable when name is absent",true,rows.Count()=1 and rows[0].name="Title only")

end sub

sub CheckOverviewContinueOptions()
    scope="v1:aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa"
    m.scope=scope
    m.history=[{_historyScope:scope,_historyKind:"vod",contentId:"episode",name:"Episode",_historySeriesMode:true,_historySeriesContentId:"season"},{_historyScope:scope,_historyKind:"vod",contentId:"movie",name:"Movie"}]
    original=FormatJson([{scope:scope,contentId:"episode",seriesId:"season",position:42}])
    m.reg={data:{watchProgress:original,historyScopedV1:"history-unchanged",favoritesScopedV1:"favorites-unchanged"},Exists:RemoveRegistryExists,Read:RemoveRegistryRead,Write:RemoveRegistryWrite,Flush:RemoveRegistryFlush}
    m.NAV=[{id:"home",vodCol:76177,label:"Inicio"}]
    m.navIdx=0 : m.catIdx=0 : m.gridIdx=0 : m.rowOffset=0 : m.region="grid"
    m.items=[] : m.rawItems=[] : m.remotePages=0 : m.vodFilter="all"
    m.player={visible:false} : m.vodDetailMode=""
    m.scene={dialog:invalid} : m.top={visible:true,GetScene:RemoveFixtureScene,scene:m.scene}
    LoadCategoriesForSection()
    dlg=OpenRemoveFixture()
    check_value("Options on visible Continue overview opens existing cancel-first prompt",true,dlg<>invalid and dlg.buttons[0]="Cancelar" and dlg.buttons[1]="Quitar progreso")
    if dlg<>invalid then OnHomeContinueOptions(RemoveEvent(dlg,"buttonSelected",0))
    check_value("Cancel restores exact overview focus and preserves progress",true,dlg<>invalid and IsHomeShelf("overview") and m.homeOverview.rowIndex=0 and m.homeOverview.cardIndex=0 and m.reg.data.watchProgress=original)
    dlg=OpenRemoveFixture()
    if dlg<>invalid then OnHomeContinueOptions(RemoveEvent(dlg,"buttonSelected",1))
    check_value("Confirmed progress removal recomposes remaining real recent row",true,dlg<>invalid and m.reg.data.watchProgress="[]" and IsHomeShelf("overview") and m.homeOverview.rows.Count()=1 and m.homeOverview.rows[0].kind="recent")
    check_value("Overview option mutation cannot remove history or favorites or start playback",true,m.reg.data.historyScopedV1="history-unchanged" and m.reg.data.favoritesScopedV1="favorites-unchanged" and m.started=invalid and m.remotePages=0)
    if not IncludeOverviewOptionsExtended() then return
    m.reg.data.watchProgress=original
    m.homeOverview=invalid
    LoadCategoriesForSection()
    dlg=OpenRemoveFixture()
    if dlg<>invalid then OnHomeContinueOptions(RemoveEvent(dlg,"wasClosed",invalid))
    check_value("Back closes Continue dialog and restores original focus",true,dlg<>invalid and IsHomeShelf("overview") and m.homeOverview.rowIndex=0 and m.reg.data.watchProgress=original)
    fresh=OpenRemoveFixture()
    if dlg<>invalid then OnHomeContinueOptions(RemoveEvent(dlg,"buttonSelected",1))
    check_value("Late closed dialog cannot consume or restore newer owner",true,fresh<>invalid and m.homeContinueDialog<>invalid and m.homeContinueDialog.serial=fresh.serial and m.homeOverviewReturn<>invalid and m.reg.data.watchProgress=original)
    m.scope="v1:bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb"
    if fresh<>invalid then OnHomeContinueOptions(RemoveEvent(fresh,"buttonSelected",1))
    check_value("Changed scope rejects progress mutation and discards return",true,m.homeContinueDialog=invalid and m.homeOverviewReturn=invalid and IsHomeShelf("overview") and m.items.Count()=0 and m.reg.data.watchProgress=original)
    check_value("Empty overview restores reachable category focus without loading or playback",true,m.region="cats" and m.gridState="empty" and m.remotePages=0 and m.started=invalid)
end sub
