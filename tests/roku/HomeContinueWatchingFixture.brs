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
    check_value("Home exposes real continue and exploration choices", true, m.categories.Count() = 2 and m.categories[0].homeShelf = "continue" and m.categories[1].homeShelf = "explore")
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
    m.history = [] : m.progress = []
    LoadCategoriesForSection()
    check_value("Empty continuation remains understandable without fake recommendations", true,m.categories.Count() = 2 and m.catIdx = 1)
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
    m.history = [{_historyScope:m.scope,_historyKind:"vod",contentId:"same",name:"Episode",_historySeriesMode:true,_historySeriesContentId:"season"}]
    m.progress = [{scope:m.scope,contentId:"same",seriesId:"season",position:42}]
    m.items = HomeContinueWatchingRows()
    m.homeContinueScope = m.scope
    m.player = {visible:false} : m.region = "grid" : m.gridState = "ready" : m.gridIdx = 0
    m.vodDetailMode = "" : m.filterCycles = 0
    m.top = {visible:true,GetScene:RemoveFixtureScene}
    m.scene = {}
    HandleRemoteKey("options")
    dlg = m.scene.dialog
    check_value("Options on a real Continue episode offers cancel-first removal", true, dlg <> invalid and dlg.buttons[0] = "Cancelar" and dlg.buttons[1] = "Quitar progreso")
end sub
function RemoveFixtureScene() as Object
    return m.scene
end function
