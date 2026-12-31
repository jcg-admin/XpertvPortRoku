' Los únicos dobles son transporte, persistencia y render.
sub RenderHeader()
end sub
sub RenderRail()
end sub
sub RenderCategories()
end sub
sub RenderGrid()
end sub
sub EnsureRowVisible()
end sub
function IsVodFilterContext() as Boolean
    return true
end function
function VodCodecForItem(row as Object) as String
    return ""
end function
sub SetGridError(scope as String, reason as Dynamic)
    m.gridState = "error"
end sub

sub CheckSearchDetailComposite()
    m.compositeRequests = []
    m.NAV = [{id:"search"}] : m.navIdx = 0 : m.region = "grid"
    m.catIdx = 0 : m.gridIdx = 0 : m.sectionTitle = {}
    m.vodFilter = "all" : m.rawItems = [] : m.items = []
    m.player = {visible:false}
    m.top = {SetFocus:SetFocus}
    m.content = {visible:true} : m.rail = {visible:true}
    m.vodDetailOverlay = {visible:false,GetChildren:Children,RemoveChildren:RemoveChildren}
    RunSearch("fixture query")
    pageOne = m.searchTask
    film = {contentId:"shared",title:"Fixture film"}
    series = {contentId:"shared",title:"Fixture series"}
    OnSearchResp(Reply(pageOne,{resourceResult:{resourceList:[film,{contentId:"film-alt",title:"Fixture film"}]},seriesResult:{seriesList:[series]}}))
    check_value("Initial query admits distinct IDs and same ID across result kinds",true,m.items.Count() = 3 and m.searchPage = 1 and m.gridState = "ready")
    RequestMoreSearchResults()
    pageTwo = m.searchTask
    Select_()
    movie = m.vodDetailRequestOwner
    check_value("Ready movie opens real detail while another page is pending",true,m.vodDetailMode = "movie" and m.vodDetailItem.contentId = "shared" and movie <> invalid and m.searchTask.IsSameNode(pageTwo) and m.compositeRequests.Peek().args.itemType = "1")
    OnSearchResp(Reply(pageTwo,{resourceResult:{resourceList:[film,{contentId:"extra",title:"Fixture extra"}]},seriesResult:"invalid"}))
    check_value("Partial late page preserves open movie and exact focused identity",true,m.vodDetailMode = "movie" and movie.IsSameNode(m.vodDetailRequestOwner) and m.items.Count() = 4 and m.items[m.gridIdx]._searchResultKind = "resourceList" and m.searchPageFailed and m.searchPage = 1)
    OnVodDetailResp(Reply(movie,{assetData:{contentId:"shared",description:"Fixture description"}}))
    HandleVodDetailKey("back")
    check_value("Movie Back returns to same search query and focused resource",true,m.vodDetailMode = "" and m.searchQuery = "fixture query" and m.items[m.gridIdx].contentId = "shared" and m.items[m.gridIdx]._searchResultKind = "resourceList" and m.content.visible and m.rail.visible)
    m.gridIdx = 2
    Select_()
    seriesTask = m.vodDetailRequestOwner
    check_value("Same-ID series opens a separate itemData type without autoplay",true,m.vodDetailMode = "series" and seriesTask <> invalid and m.compositeRequests.Peek().args.itemType = "0" and m.played = invalid)
    OnVodDetailResp(Reply(seriesTask,{assetData:{contentId:"shared",simpleProgramList:[{contentId:"episode-one",seasonNumber:1,seriesNumber:1}],sameSeasonSeriesList:[{contentId:"shared",seasonNumber:1}]}}))
    HandleVodDetailKey("OK")
    HandleVodDetailKey("OK")
    check_value("Series season and episode route retains real parent and chapter",true,m.vodDetailMode = "episode" and m.vodDetailItem.contentId = "episode-one" and m.vodEpisodeParentId = "shared" and m.played = invalid)
    HandleVodDetailKey("back")
    HandleVodDetailKey("back")
    check_value("Returning from episode and series restores the exact series result",true,m.vodDetailMode = "" and m.items[m.gridIdx]._searchResultKind = "seriesList" and m.items[m.gridIdx].contentId = "shared" and m.searchPageFailed)
    RequestMoreSearchResults()
    retry = m.searchTask
    check_value("Explicit continuation retries failed page and original query",true,retry <> invalid and m.compositeRequests.Peek().args.page = 2 and m.compositeRequests.Peek().args.value = "fixture query")
    OnSearchResp(Reply(retry,{resourceResult:{resourceList:[film,{contentId:"extra",title:"Fixture extra"}]},seriesResult:{seriesList:[series,{contentId:"series-alt",title:"Fixture series"}]}}))
    check_value("Recovered page adds unique identity without reordering current series",true,m.items.Count() = 5 and m.items[m.gridIdx].contentId = "shared" and m.items[m.gridIdx]._searchResultKind = "seriesList" and m.searchPage = 2 and not m.searchPageFailed)
end sub
