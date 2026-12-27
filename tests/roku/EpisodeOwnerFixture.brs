function SameTask(other as Object) as Boolean
    return other.id = m.id
end function
function TaskOf() as Object
    return m.task
end function
function BodyOf() as String
    return m.body
end function
function EpisodeEvent(task as Object, tag as String) as Object
    return {task:task,body:FormatJson({simpleProgramList:[{id:tag}]}),GetRoSGNode:TaskOf,GetData:BodyOf}
end function
function Api_ParseOp(value as String) as Dynamic
    return ParseJson(value)
end function
function Api_LicenseGone(value as Dynamic) as Boolean
    return false
end function
function TryNextStartupCategory() as Boolean
    return false
end function
function FirstImageUrl(item as Object) as String
    return ""
end function
sub ApplyVodFilter(keep as Boolean)
end sub
sub RenderHeader()
end sub
sub RenderGrid()
end sub
sub RenderFullLivePanel()
end sub
sub SetGridError(context as String, detail as Dynamic)
    m.errors = m.errors + 1
end sub
sub Main()
    m.failures = 0
    m.errors = 0
    m.NAV = [{id:"vod"}]
    m.navIdx = 0
    m.categories = [{id:10}]
    m.catIdx = 0
    m.itemTask = {id:2,IsSameNode:SameTask}
    owned = m.itemTask
    old = {id:1,IsSameNode:SameTask}
    m.activeItemCacheKey = ""
    m.episodeErrorSeriesId = "series-a"
    m.seriesContentId = "series-a"
    m.seriesMode = true
    m.rawItems = [{id:"before"}]
    OnEpisodesResp(EpisodeEvent(old,"retired"))
    check_value("Retired task cannot install episodes", "before", m.rawItems[0].id)
    m.rawItems = [{id:"before"}]
    m.seriesContentId = "series-b"
    OnEpisodesResp(EpisodeEvent(owned,"other"))
    check_value("Other series cannot install episodes", "before", m.rawItems[0].id)
    m.seriesContentId = "series-a"
    OnEpisodesResp(EpisodeEvent(owned,"current"))
    check_value("Current task installs episodes", "current", m.rawItems[0].id)
    OnItemsError(EpisodeEvent(owned,"late-error"))
    check_value("Consumed task cannot emit a later error", 0, m.errors)
    OnEpisodesResp(EpisodeEvent(owned,"duplicate"))
    check_value("Consumed task cannot replace current episodes", "current", m.rawItems[0].id)
    print "FAILURES="; m.failures.ToStr()
end sub
