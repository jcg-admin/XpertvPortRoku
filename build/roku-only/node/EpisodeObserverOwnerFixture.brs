function OwnFixtureNode(other as Dynamic) as Boolean
    if other = invalid then return false
    return m.token = other.token
end function
function ObserveFixture(name as String, callback as String) as Boolean
    if name = m.reject then return false
    m.observers[name] = callback
    return true
end function
sub UnobserveFixture(name as String)
    m.detached.Push(name)
    m.observers.Delete(name)
end sub
function Api_OpTask(op as String, args as Object) as Dynamic
    return m.offered
end function
function SafeStr(value as Dynamic) as String
    if value = invalid then return ""
    return value
end function
function FirstImageUrl(item as Object) as String
    return SafeStr(item.posterUrl)
end function
function Api_ParseOp(value as Object) as Object
    return value
end function
sub ApplyVodFilter(reset as Boolean)
    m.items = m.rawItems
end sub
sub RenderHeader()
end sub
sub RenderGrid()
end sub
sub SetGridError(scope as String, detail as Dynamic)
    m.gridState = "error"
    m.error = scope + ":" + detail
end sub
function EpisodeSender() as Object
    return m.sender
end function
function EpisodePayload() as Object
    return {assetData:{simpleProgramList:[{contentId:"episode"}]}}
end function
sub ResetEpisodes(reject as String)
    m.items = [{contentId:"old"}]
    m.rawItems = m.items
    m.sectionTitle = {text:"Previous grid"}
    m.gridIdx = 0
    m.rowOffset = 0
    m.error = ""
    m.activeItemCacheKey = "old"
    m.itemTask = {token:"retired", control:"RUN"}
    m.retired = m.itemTask
    m.offered = {token:"offered", control:"", reject:reject, observers:{}, detached:[], ObserveField:ObserveFixture, UnobserveField:UnobserveFixture, IsSameNode:OwnFixtureNode}
end sub
sub CheckRejectedEpisodeOwner(field as String)
    ResetEpisodes(field)
    OpenSeries({contentId:"series",name:"Series"})
    check_value("Rejected " + field + " cannot start an owner", true, m.itemTask = invalid and m.episodeErrorSeriesId = "" and m.offered.control = "STOP")
    check_value("Rejected " + field + " clears registrations and reports failure", true, m.offered.observers.Count() = 0 and m.offered.detached.Count() = 2 and m.error = "itemData:operation_unavailable" and m.gridState = "error")
    check_value("Previous task retired with prior grid preserved", true, m.retired.control = "STOP" and m.activeItemCacheKey = invalid and m.savedGrid.items[0].contentId = "old")
end sub
sub Main()
    m.failures = 0
    CheckRejectedEpisodeOwner("rawResp")
    CheckRejectedEpisodeOwner("error")
    ResetEpisodes("")
    OpenSeries({contentId:"series",name:"Series",posterUrl:"fixture-poster"})
    check_value("Both terminal callbacks admit the current episodes request", true, m.itemTask.token = "offered" and m.episodeErrorSeriesId = "series" and m.offered.control = "RUN" and m.offered.observers.rawResp = "OnEpisodesResp" and m.offered.observers.error = "OnItemsError")
    OnEpisodesResp({sender:m.retired, GetRoSGNode:EpisodeSender, GetData:EpisodePayload})
    check_value("Late previous series does not publish episodes or clear the current owner", true, m.itemTask.token = "offered" and m.rawItems[0].contentId = "old")
    OnEpisodesResp({sender:m.offered, GetRoSGNode:EpisodeSender, GetData:EpisodePayload})
    check_value("Current response publishes episodes and clears ownership", true, m.itemTask = invalid and m.episodeErrorSeriesId = "" and m.items[0].contentId = "episode" and m.items[0].posterUrl = "fixture-poster")
    print "FAILURES="; m.failures.ToStr()
end sub
