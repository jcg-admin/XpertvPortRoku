function SameNode(other as Object) as Boolean
    return m.fixtureId = other.fixtureId
end function
function EventSource() as Object
    return m.owner
end function
function EventData() as Object
    return m.payload
end function
function Api_ParseOp(raw as Object) as Object
    return raw
end function
function FirstImageUrl(item as Dynamic) as String
    if Type(item) = "roAssociativeArray" then return ""
    return "fixture-nonempty"
end function
sub ApplyVodFilter(preserve as Boolean)
    m.items = m.rawItems
end sub
sub RenderHeader()
end sub
sub RenderGrid()
end sub
sub Main()
    m.failures = 0
    m.seriesMode = true
    m.seriesContentId = "fixture-series"
    m.episodeErrorSeriesId = "fixture-series"
    m.seriesPoster = "fixture-poster"
    task = {fixtureId:1, IsSameNode:SameNode}
    m.itemTask = task
    payload = {assetData:{simpleProgramList:[{name:"First"}, 17, {name:"Second"}, "noise"]}}
    OnEpisodesResp({GetRoSGNode:EventSource,GetData:EventData,owner:task,payload:payload})
    check_value("Episode rows cannot contain scalar payload entries", 2, m.items.Count())
    check_value("First episode still inherits its series poster", "fixture-poster", m.items[0].posterUrl)
    check_value("Terminal response consumes owned task", true, m.itemTask = invalid)
    print "FAILURES=";m.failures
end sub
