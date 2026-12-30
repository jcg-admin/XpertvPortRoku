function FixtureTask(id as String) as Object
    return {id:id, control:"RUN", IsSameNode:SameTask, ObserveField:ObserveTask, UnobserveField:UnobserveTask}
end function
function SameTask(other as Object) as Boolean
    return m.id = other.id
end function
function ObserveTask(field as String, observer as String) as Boolean
    return m.deniedField <> field
end function
sub UnobserveTask(field as String)
    if m.removed = invalid then m.removed = []
    m.removed.Push(field)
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
    m.lastRequestArgs = args
    m.startedTask = FixtureTask("retry")
    m.startedTask.control = "INIT"
    m.startedTask.deniedField = m.deniedField
    return m.startedTask
end function
sub RenderVodDetail()
    m.errorDuringRender = m.vodErrorActive
    m.renders += 1
end sub
function FirstImageUrl(item as Object) as String
    return ""
end function
sub BuildVodSeasons(episodes as Object)
    m.capturedEpisodes = episodes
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
    m.NAV = [{id:"movies"}] : m.navIdx = 0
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
    m.deniedField = ""
    m.startedTask = invalid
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
    CheckSeriesResponseShape()
    if IncludeDetailErrorCase() then VerifyNewDetailDoesNotInheritError()
    CheckSearchSeriesDetailKind()
    CheckHistoryEpisodeContext()
    CheckEpisodeAdmission()
    if IncludeObserverCase() then CheckObserverFailureSettlesDetail()
    print "FAILURES="; m.failures
end sub

sub ResetSeries()
    ResetDetail()
    m.vodDetailMode = "series"
    m.vodDetailSeries = {contentId:"synthetic-series"}
    m.vodDetailEpisodes = []
    m.vodDetailSeasons = []
    m.capturedEpisodes = []
end sub
sub CheckSeriesResponseShape()
    ResetSeries()
    mixed = {assetData:{title:"Series",simpleProgramList:[{contentId:"A"},17,{contentId:"B"}]}}
    OnVodDetailResp(DetailEvent(m.detailTask, mixed))
    check_value("A mixed episode list settles loading and consumes its task", true, not m.vodDetailLoading and m.detailTask = invalid and m.renders = 1)
    check_value("Valid episodes retain order despite a malformed sibling", true, m.capturedEpisodes.Count() = 2 and m.capturedEpisodes[0].contentId = "A" and m.capturedEpisodes[1].contentId = "B")
    ResetSeries()
    broken = {assetData:{title:"Series",simpleProgramList:{unexpected:"not an array"}}}
    OnVodDetailResp(DetailEvent(m.detailTask, broken))
    check_value("Malformed episode container keeps series data but no episode rows", true, not m.vodDetailLoading and m.detailTask = invalid and m.vodDetailData.title = "Series" and m.capturedEpisodes.Count() = 0)
    ResetSeries()
    OnVodDetailResp(DetailEvent(m.detailTask, {assetData:4}))
    check_value("Malformed nested series cannot replace the current detail with a scalar", true, not m.vodDetailLoading and m.vodDetailData.title = "current")
end sub

sub ProbeDetailItemCodec(item as Object, seriesMode as Boolean, seriesId as String)
end sub

sub VerifyNewDetailDoesNotInheritError()
    m.detailTask = invalid
    m.vodErrorActive = true
    m.lastVodPlaybackItem = {contentId:"old"}
    m.content = {visible:true}
    m.rail = {visible:true}
    m.vodDetailOverlay = {visible:false}
    OpenVodDetail({contentId:"new", programType:"movie"})
    check_value("New detail cannot render the previous playback error", true, not m.errorDuringRender and not m.vodErrorActive)
    check_value("New detail opens the intended title", true, m.vodDetailItem.contentId = "new" and m.vodDetailMode = "movie")
end sub

sub StartVodPlayback(item as Object, seriesMode as Boolean, seriesId as String, retry = invalid as Dynamic)
    m.played = {item:item, seriesMode:seriesMode, seriesId:seriesId}
end sub
sub CheckHistoryEpisodeContext()
    m.NAV = [{id:"history"},{id:"vod"}]
    m.navIdx = 0
    m.vodDetailMode = "movie"
    m.vodDetailItem = {contentId:"ep-2", _historySeriesMode:true, _historySeriesContentId:"series-1"}
    m.vodDetailOverlay = {visible:true}
    m.gridIdx = 2
    StartVodDetailPlayback()
    check_value("History reopens a saved episode with its original series", true, m.played.seriesMode and m.played.seriesId = "series-1" and m.played.item.contentId = "ep-2" and m.gridIdx = 2)
    m.navIdx = 1
    StartVodDetailPlayback()
    check_value("Regular movie details do not use history-only metadata", true, not m.played.seriesMode and m.played.seriesId = "")
end sub

sub CheckEpisodeAdmission()
    ResetSeries()
    mixed = {assetData:{title:"Synthetic series",simpleProgramList:[{name:"Missing"}, {contentId:"  "}, {contentId:{value:"nested"}}, {contentId:"first-ok"}, {contentId:false}, {contentId:37}]}}
    OnVodDetailResp(DetailEvent(m.detailTask, mixed))
    check_value("Only episodes with playable identity are shown in the season", true, m.capturedEpisodes.Count() = 2 and m.capturedEpisodes[0].contentId = "first-ok" and m.capturedEpisodes[1].contentId = 37)
    check_value("Dropping unusable rows does not leave the detail loading", true, m.detailTask = invalid and not m.vodDetailLoading and m.renders = 1)
end sub

sub CheckObserverFailureSettlesDetail()
    for each entry in ["open", "error_retry", "type_retry"]
        for each deniedField in ["rawResp", "error"]
            ResetDetail()
            m.deniedField = deniedField
            if entry = "open"
                m.content = {visible:true}
                m.rail = {visible:true}
                m.vodDetailOverlay = {visible:false}
                OpenVodDetail({contentId:"synthetic", programType:"movie"})
                expectedRenders = 2
            else if entry = "error_retry"
                OnVodDetailError(DetailEvent(m.detailTask, invalid))
                expectedRenders = 1
            else
                OnVodDetailResp(DetailEvent(m.detailTask, invalid))
                expectedRenders = 1
            end if
            check_value(entry + " settles after " + deniedField + " registration fails", true, not m.vodDetailLoading and m.renders = expectedRenders)
            check_value(entry + " retires task after " + deniedField + " registration fails", true, m.detailTask = invalid and m.startedTask.control = "STOP")
            removed = m.startedTask.removed
            check_value(entry + " detaches callbacks after " + deniedField + " registration fails", true, removed <> invalid and removed.Count() = 2)
        end for
    end for
end sub

sub CheckSearchSeriesDetailKind()
    m.deniedField = "" : m.retries = 0
    OpenVodDetail({contentId:"same-id", title:"Series result", _searchResultKind:"seriesList"})
    check_value("Search series group without program type requests a series detail", true, m.vodDetailMode = "series" and m.vodDetailRegion = "seasons" and m.lastRequestArgs.itemType = "0" and m.lastRequestArgs.contentId = "same-id")
    OpenVodDetail({contentId:"same-id", title:"Movie result", _searchResultKind:"resourceList"})
    check_value("Homonymous resource result retains the movie route", true, m.vodDetailMode = "movie" and m.lastRequestArgs.itemType = "1")
    OpenVodDetail({contentId:"explicit-series", programType:"teleplay"})
    check_value("Explicit series program type is unchanged", true, m.vodDetailMode = "series" and m.lastRequestArgs.itemType = "0")
    OpenVodDetail({contentId:"explicit-movie", programType:"movie", _searchResultKind:"seriesList"})
    check_value("Search fallback never overrides an explicit program type", true, m.vodDetailMode = "movie" and m.lastRequestArgs.itemType = "1")
end sub

function CurrentWatchScope() as Dynamic
    return invalid
end function
