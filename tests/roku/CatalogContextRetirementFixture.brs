function SameOwner(other as Object) as Boolean
    return m.id = other.id
end function
sub RemoveOwner(field as String)
    m.removed.Push(field)
end sub
function OwnedTask(id as String) as Object
    return {id:id,control:"RUN",removed:[],IsSameNode:SameOwner,UnobserveField:RemoveOwner}
end function
function ReplyNode() as Object
    return m.task
end function
function ReplyData() as Object
    return {recommendList:[]}
end function
function Reply(task as Object) as Object
    return {task:task,GetRoSGNode:ReplyNode,GetData:ReplyData}
end function
function Api_ParseOp(data as Dynamic) as Dynamic
    m.parses++
    return data
end function
sub ApplyVodFilter(preserve as Boolean)
end sub
sub RenderHeader()
end sub
sub RenderGrid()
end sub
sub Main()
    m.failures = 0
    m.started = true
    m.NAV = [{id:"home"},{id:"vivo"},{id:"history"},{id:"search"}]
    m.navIdx = 1
    m.catTask = OwnedTask("columns")
    m.itemTask = OwnedTask("items")
    m.vodPageRequestOwner = OwnedTask("page")
    page = m.vodPageRequestOwner
    m.searchTask = OwnedTask("search")
    m.searchDlg = OwnedTask("dialog")
    m.codecProbeTask = OwnedTask("codec")
    m.codecResultOwner = m.codecProbeTask
    m.codecProbeTimer = OwnedTask("timer")
    m.codecProbeGen = 1
    columns = m.catTask
    items = m.itemTask
    search = m.searchTask
    dialog = m.searchDlg
    codec = m.codecProbeTask
    timer = m.codecProbeTimer
    m.catCache = {vivo:[{id:1}]}
    m.itemCache = {old:[{id:"old"}]}
    m.catCacheOrder = ["vivo"]
    m.itemCacheOrder = ["old"]
    m.vodPageCache = {old:{rowsJson:"[]"}}
    m.vodPageCacheOrder = ["old"]
    m.items = [{id:"old"}]
    m.rawItems = m.items
    m.categories = [{id:1}]
    m.searchQuery = "old query"
    m.lastSearch = "old query"
    m.liveSessionChannelId = "old channel"
    m.startupRecord = {channelId:"old"}
    m.parses = 0
    m.favList = [{channelCode:"legacy"}]
    m.favs = {legacy:true}
    m.registryAccesses = 0
    RetireCatalogContext()
    check_value("All exact catalog task owners revoked and stopped", true, m.catTask = invalid and m.itemTask = invalid and m.searchTask = invalid and m.vodPageRequestOwner=invalid and page.control="STOP" and columns.control="STOP" and items.control="STOP" and search.control="STOP")
    check_value("Both observations are detached per catalog task", true, columns.removed.Count()=2 and items.removed.Count()=2 and search.removed.Count()=2 and page.removed.Count()=2)
    check_value("Search dialog callback owner retired", true, m.searchDlg=invalid and dialog.removed.Count()=3 and dialog.close=true and m.searchQuery="" and m.lastSearch=invalid)
    check_value("Grid codec owners and timer retired", true, m.codecProbeTask=invalid and m.codecResultOwner=invalid and m.codecProbeTimer=invalid and codec.control="STOP" and timer.control="stop")
    check_value("Previous account catalog caches and rows cleared", true, m.catCache.Count()=0 and m.itemCache.Count()=0 and m.catCacheOrder.Count()=0 and m.itemCacheOrder.Count()=0 and m.vodPageCache=invalid and m.vodPageCacheOrder.Count()=0 and m.items.Count()=0 and m.rawItems.Count()=0 and m.categories.Count()=0)
    check_value("Old Live identity cannot auto restore under new account", true, m.liveSessionChannelId="" and m.startupRecord=invalid)
    check_value("New account selects safe Home and needs reload", true, m.navIdx=0 and m.catalogContextNeedsReload=true)
    OnVodItemsResp(Reply(items))
    check_value("Queued legacy VOD response cannot parse after context retirement", 0, m.parses)
    m.navIdx = 1
    m.catTask = OwnedTask("new-columns")
    m.itemTask = OwnedTask("new-items")
    OnCategoriesResp(Reply(columns))
    OnItemsResp(Reply(items))
    check_value("Queued prior category and item responses cannot consume successors", true, m.parses=0 and m.catTask.id="new-columns" and m.itemTask.id="new-items")
    m.navIdx = 3
    m.searchTask = OwnedTask("new-search")
    check_value("Queued prior search response cannot consume successor", true, not TakeOwnedSearchTask(Reply(search)) and m.searchTask.id="new-search")
    check_value("Unscoped favorite cache is suspended without registry access", true, m.favList.Count()=0 and m.favoritesPersistenceSuspended and m.registryAccesses=0)
    FavLoad()
    m.favList = [{channelCode:"new"}]
    FavSave()
    check_value("Later favorite reload or write cannot overwrite legacy persistent data", 0, m.registryAccesses)
    m.started = false
    m.favList = [{channelCode:"cold-legacy"}]
    m.favs = {legacy:true}
    RetireCatalogContext()
    check_value("Cold context retirement also removes unverified favorite cache", true, m.favList.Count()=0 and m.favoritesPersistenceSuspended=true and m.favoritesScope=invalid)
    print "FAILURES=";m.failures
end sub

function FakeFavoriteRegistry() as Dynamic
    m.registryAccesses++
    return invalid
end function
