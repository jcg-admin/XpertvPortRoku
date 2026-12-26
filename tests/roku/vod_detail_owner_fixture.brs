function FixtureTask(id as String) as Object
    return {id:id, control:"RUN", IsSameNode:SameTask, ObserveField:ObserveTask, UnobserveField:UnobserveTask}
end function
function SameTask(other as Object) as Boolean
    return m.id = other.id
end function
sub ObserveTask(field as String, observer as String)
end sub
sub UnobserveTask(field as String)
end sub
function EventNode() as Object
    return m.source
end function
function EventData() as Dynamic
    return m.data
end function
function DetailEvent(task as Object, data as Dynamic) as Object
    return {source:task, data:data, GetRoSGNode:EventNode, GetData:EventData}
end function
function Api_ParseOp(data as Dynamic) as Dynamic
    m.parses += 1
    return data
end function
function Api_OpTask(op as String, args as Object) as Object
    m.retries += 1
    return FixtureTask("retry")
end function
sub RenderVodDetail()
    m.renders += 1
end sub
function FirstImageUrl(item as Object) as String
    return ""
end function
sub BuildVodSeasons(episodes as Object)
end sub
function SafeStr(value as Dynamic) as String
    if value = invalid then return ""
    return value
end function
function Tern(c as Boolean, yes as String, no as String) as String
    if c then return yes
    return no
end function
sub ResetDetail()
    m.detailTask = FixtureTask("current")
    m.vodDetailData = {title:"current"}
    m.vodDetailItem = {contentId:"current"}
    m.vodDetailMode = "movie"
    m.vodDetailLoading = true
    m.vodDetailTypeFlipped = false
    m.vodDetailRetried = false
    m.vodDetailReqType = "1"
    m.parses = 0
    m.retries = 0
    m.renders = 0
end sub
sub Main()
    m.failures = 0
    ResetDetail()
    retired = FixtureTask("prior")
    current = m.detailTask
    OnVodDetailResp(DetailEvent(retired, {title:"prior"}))
    check_value("Retired result is not parsed", 0, m.parses)
    check_value("Retired result cannot repaint current title", "current", m.vodDetailData.title)
    check_value("Current title keeps loading", true, m.vodDetailLoading)
    OnVodDetailError(DetailEvent(retired, invalid))
    check_value("Retired error cannot retry or stop current task", true, m.retries = 0 and current.control = "RUN")
    ResetDetail()
    current = m.detailTask
    OnVodDetailResp(DetailEvent(current, {title:"fresh"}))
    check_value("Current result renders the new title", "fresh", m.vodDetailData.title)
    check_value("Current result consumes the owner", true, m.detailTask = invalid)
    OnVodDetailResp(DetailEvent(current, {title:"duplicate"}))
    check_value("Duplicate result cannot repaint title", "fresh", m.vodDetailData.title)
    ResetDetail()
    OnVodDetailError(DetailEvent(m.detailTask, invalid))
    check_value("Current error preserves the existing retry", 1, m.retries)
    print "FAILURES="; m.failures
end sub
