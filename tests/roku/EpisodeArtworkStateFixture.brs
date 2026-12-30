function SameEpisodeNode(other as Object) as Boolean
    return m.identifier = other.identifier
end function
sub AddEpisodeField(name as String, kind as String, alwaysNotify as Boolean)
end sub
function ObserveEpisodeNode(field as String, callback as String) as Boolean
    m.observed = callback
    return m.denied <> true
end function
sub UnobserveEpisodeNode(field as String)
    m.observed = invalid
end sub
function EpisodeChild(kind as String) as Object
    m.serial++
    child = {visible:false}
    if kind = "BusySpinner"
        child.poster = {}
        m.spinner = child
    else if kind = "Label"
        m.label = child
    end if
    return child
end function
function EpisodeNode(identifier as String) as Object
    return {identifier:identifier,visible:true,serial:0,IsSameNode:SameEpisodeNode,AddField:AddEpisodeField,ObserveField:ObserveEpisodeNode,UnobserveField:UnobserveEpisodeNode,CreateChild:EpisodeChild}
end function
function EpisodeGroupChild(kind as String) as Object
    m.serial++
    child = EpisodeNode("node-" + m.serial.ToStr())
    child.kind = kind
    if kind = "Poster" then child.denied = m.denyPosterObserver
    m.children.Push(child)
    return child
end function
function EpisodeGroupChildren(count as Integer,start as Integer) as Object
    return m.children
end function
sub RemoveEpisodeGroupChildren(nodes as Object)
    m.children = []
end sub
function EpisodeGroup() as Object
    return {identifier:"overlay",visible:true,children:[],serial:0,CreateChild:EpisodeGroupChild,GetChildren:EpisodeGroupChildren,RemoveChildren:RemoveEpisodeGroupChildren,IsSameNode:SameEpisodeNode,ObserveField:ObserveEpisodeNode,UnobserveField:UnobserveEpisodeNode}
end function
function FakeEpisodeTimer() as Dynamic
    if m.timerAttempts = invalid then m.timerAttempts = 0
    m.timerAttempts++
    if m.denyTimerAllocation = true then return invalid
    if m.timerSerial = invalid then m.timerSerial = 0
    m.timerSerial++
    timer = EpisodeNode("timer-" + m.timerSerial.ToStr())
    timer.denied = m.denyTimerObserver
    m.lastTimer = timer
    return timer
end function
function EpisodeNoticeNode() as Object
    return m.node
end function
function EpisodeNoticeValue() as Dynamic
    return m.value
end function
function EpisodeNotice(node as Object,value as Dynamic) as Object
    return {node:node,value:value,GetRoSGNode:EpisodeNoticeNode,GetData:EpisodeNoticeValue}
end function
sub EpisodeStatus(node as Object,state as String,callback as String)
    node.loadStatus = state
    notice = EpisodeNotice(node,state)
    if callback = "OnEpisodePosterLoadStatus"
        OnEpisodePosterLoadStatus(notice)
    else
        OnPosterLoadStatus(notice)
    end if
end sub
function EpisodeThumbNodes() as Object
    rows = []
    for each child in m.vodDetailOverlay.children
        if child.kind = "Poster" and child.width = 288 then rows.Push(child)
    end for
    return rows
end function
function ThemeFont(size as Integer,bold as Boolean) as String
    return ""
end function
function VodSynopsis(item as Object,data as Dynamic) as String
    return ""
end function
sub AddVodTechnicalTags(g as Object,item as Object,data as Dynamic,x as Integer,y as Integer)
end sub
function ReadVodWatchSnapshot() as Object
    return []
end function
function FindVodWatchPosition(records as Object,contentId as Dynamic,seriesId as Dynamic) as Dynamic
    return invalid
end function
function VodCodecForItem(item as Object) as String
    return ""
end function
sub RenderVodDetailArtwork(g as Object,layout as Object)
end sub
sub RenderVodPlayableDetail(g as Object)
end sub
sub RenderVodMiniBackdrop(g as Object,rect as Object)
end sub
sub RenderVodErrorPanel(g as Object)
end sub
sub Main()
    m.failures = 0
    m.workingImageHosts = [] : m.workingImageHostSet = {} : m.deadImageHosts = {}
    m.vodDetailOverlay = EpisodeGroup()
    m.content = {} : m.rail = {}
    m.vodDetailSeries = {contentId:"series",name:"Series"} : m.vodDetailItem = m.vodDetailSeries
    m.vodDetailMode = "series" : m.vodDetailRegion = "episodes"
    m.vodDetailLoading = false : m.vodErrorActive = false : m.vodSynopsisExpanded = false
    m.vodDetailSeasonIdx = 0 : m.vodDetailEpisodeIdx = 1
    m.vodDetailSeasons = [{key:"1",seasonId:"season-a",episodes:[{contentId:"missing",name:"Missing"},{contentId:"active",name:"Active",posterUrl:"https://old.invalid/first.jpg"},{contentId:"other",name:"Other",posterUrl:"https://old.invalid/second.jpg"}]},{key:"2",seasonId:"season-b",episodes:[{contentId:"replacement",name:"Replacement",posterUrl:"https://new.invalid/art.jpg"}]}]
    RenderVodDetail()
    thumbs = EpisodeThumbNodes()
    missing = thumbs[0] : active = thumbs[1]
    check_value("Episode without art shows a static regional absence state", true, missing.label <> invalid and missing.label.visible and missing.label.text = "Sin imagen")
    check_value("Visible episode thumbs have their own shared bounded loading owner", true, m.episodeArtworkOwners <> invalid and m.episodeArtworkTimer <> invalid and active.spinner <> invalid and active.spinner.visible and active.observed = "OnEpisodePosterLoadStatus")
    oldCallback = active.observed
    oldTimer = m.episodeArtworkTimer
    m.vodDetailSeasonIdx = 1 : m.vodDetailEpisodeIdx = 0
    RenderVodDetail()
    check_value("Changing season retires old pending thumbnails before replacing rows", true, active.observed = invalid and active.uri = "" and not active.spinner.visible)
    EpisodeStatus(active,"ready",oldCallback)
    check_value("Queued thumbnail result from retired season cannot mark its host working", 0, m.workingImageHosts.Count())
    replacement = EpisodeThumbNodes()[0]
    nextTimer = m.episodeArtworkTimer
    OnEpisodeArtworkDeadline(EpisodeNotice(oldTimer,"fire"))
    check_value("Retired batch deadline cannot stop a new season thumbnail", true, nextTimer.IsSameNode(m.episodeArtworkTimer) and replacement.spinner.visible and oldTimer.control = "stop" and oldTimer.observed = invalid)
    m.vodDetailSeasons[1].episodes = [
        {contentId:"first",name:"First",posterUrl:"https://fixture.invalid/ready.jpg",backdropUrl:"https://fixture.invalid/wide.jpg"},
        {contentId:"second",name:"Second",posterUrl:"https://fixture.invalid/fail.jpg"},
        {contentId:"third",name:"Third",posterUrl:"https://fixture.invalid/pending.jpg"},
        {contentId:"fourth",name:"Fourth"},
        {contentId:"fifth",name:"Fifth",posterUrl:"https://fixture.invalid/fifth.jpg"},
        {contentId:"sixth",name:"Sixth",posterUrl:"https://fixture.invalid/sixth.jpg"}
    ]
    m.vodDetailEpisodeIdx = 1
    beforeAttempts = m.timerAttempts
    RenderVodDetail()
    visibleRows = EpisodeThumbNodes()
    timer = m.episodeArtworkTimer
    check_value("Five visible rows share one 15-second deadline without changing cursor or order", true, visibleRows.Count() = 5 and m.episodeArtworkOwners.Count() = 5 and m.timerAttempts = beforeAttempts + 1 and timer.duration = 15 and timer.repeat = false and m.vodDetailEpisodeIdx = 1 and m.vodDetailSeasons[1].episodes[1].contentId = "second")
    ready = visibleRows[0] : failed = visibleRows[1] : pending = visibleRows[2]
    check_value("Panoramic card loader admits wide artwork first with portrait fallback", true, ready.width = 288 and ready.height = 162 and ready.loadDisplayMode = "scaleToZoom" and ready.uri = "https://fixture.invalid/wide.jpg" and ready.fallbackUrls.Count() = 2 and ready.fallbackUrls[1] = "https://fixture.invalid/ready.jpg")
    m.vodDetailOverlay.visible = false
    OnEpisodeArtworkVisibility(EpisodeNotice(m.vodDetailOverlay,false))
    check_value("Hidden episode region pauses animation while maintaining bounded request", true, not ready.spinner.visible and ready.spinner.control = "stop" and ready.label.text = "Cargando…" and ready.observed <> invalid)
    EpisodeStatus(ready,"ready","OnEpisodePosterLoadStatus")
    m.vodDetailOverlay.visible = true
    OnEpisodeArtworkVisibility(EpisodeNotice(m.vodDetailOverlay,true))
    check_value("Current hidden result settles without animation while pending rows resume", true, not ready.label.visible and ready.observed = invalid and not ready.spinner.visible and pending.spinner.visible and m.workingImageHostSet["fixture.invalid"] = true)
    EpisodeStatus(failed,"failed","OnEpisodePosterLoadStatus")
    check_value("Fallback retry remains in original batch deadline", true, failed.retried = true and timer.IsSameNode(m.episodeArtworkTimer) and failed.spinner.visible)
    EpisodeStatus(failed,"failed","OnEpisodePosterLoadStatus")
    check_value("Exhausted thumbnail is an unavailable error rather than missing source", true, failed.uri = "" and failed.observed = invalid and failed.label.visible and failed.label.text = "No disponible" and not failed.spinner.visible)
    OnEpisodeArtworkDeadline(EpisodeNotice(timer,"fire"))
    check_value("Deadline settles unresolved rows but preserves previously ready artwork", true, m.episodeArtworkTimer = invalid and pending.uri = "" and pending.observed = invalid and pending.label.text = "No disponible" and not pending.spinner.visible and ready.uri = "https://fixture.invalid/wide.jpg" and not ready.label.visible)
    EpisodeStatus(pending,"ready","OnEpisodePosterLoadStatus")
    check_value("Late success cannot revive timed-out thumbnail", true, pending.label.visible and pending.uri = "" and not pending.spinner.visible)
    m.denyTimerAllocation = true
    beforeAttempts = m.timerAttempts
    RenderVodDetail()
    denied = EpisodeThumbNodes()
    check_value("Timer allocation refusal attempts only once and leaves static unavailable states", true, m.episodeArtworkTimer = invalid and m.timerAttempts = beforeAttempts + 1 and denied[0].uri = "" and denied[0].observed = invalid and denied[0].label.text = "No disponible" and not denied[1].spinner.visible)
    m.denyTimerAllocation = false
    m.denyTimerObserver = true
    RenderVodDetail()
    denied = EpisodeThumbNodes()
    check_value("Timer observer refusal detaches failed timer and avoids unwatched thumbnails", true, m.episodeArtworkTimer = invalid and m.lastTimer.control = "stop" and m.lastTimer.observed = invalid and denied[0].uri = "" and denied[0].observed = invalid and denied[0].label.visible)
    m.denyTimerObserver = false
    m.vodDetailOverlay.denyPosterObserver = true
    beforeAttempts = m.timerAttempts
    RenderVodDetail()
    denied = EpisodeThumbNodes()
    check_value("Poster observer refusal keeps static fallback without arming a timer", true, m.timerAttempts = beforeAttempts and m.episodeArtworkTimer = invalid and denied[0].observed = invalid and denied[0].uri = "" and denied[0].label.text = "No disponible")
    m.vodDetailOverlay.denyPosterObserver = false
    m.vodDetailOverlay.denied = true
    m.vodDetailSeasons[1].episodes = [{contentId:"single",name:"Single",posterUrl:"https://fixture.invalid/single.jpg"}]
    m.vodDetailEpisodeIdx = 0
    RenderVodDetail()
    single = EpisodeThumbNodes()[0]
    timer = m.episodeArtworkTimer
    check_value("Unobservable visibility uses bounded static loading instead of animation", true, not single.spinner.visible and single.label.visible and single.label.text = "Cargando…" and timer <> invalid and m.vodDetailOverlay.observed = invalid)
    EpisodeStatus(single,"ready","OnEpisodePosterLoadStatus")
    check_value("All settled thumbnails retire the regional deadline immediately", true, m.episodeArtworkTimer = invalid and timer.control = "stop" and timer.observed = invalid and not single.label.visible)
    m.vodDetailOverlay.denied = false
    RenderVodDetail()
    single = EpisodeThumbNodes()[0]
    timer = m.episodeArtworkTimer
    CloseVodDetail(false)
    check_value("Actual detail closure retires pending thumbnails and hides the episode region", true, m.episodeArtworkOwners = invalid and m.episodeArtworkTimer = invalid and timer.control = "stop" and single.uri = "" and single.observed = invalid and not single.spinner.visible and not m.vodDetailOverlay.visible)
    if IncludeArtworkChainLoad() then CheckArtworkChainLoad()
    print "FAILURES=";m.failures
end sub

sub RetireVodDetailWarning()
end sub
sub RetireVodDetailTask()
end sub
sub RetireVodDetailProbe()
end sub

sub CheckArtworkChainLoad()
    m.vodDetailOverlay = EpisodeGroup()
    m.vodDetailMode = "series" : m.vodDetailRegion = "episodes"
    m.vodDetailSeasonIdx = 0 : m.vodDetailEpisodeIdx = 0
    m.deadImageHosts = {} : m.deadImageHostOrder = []
    m.workingImageHosts = [] : m.workingImageHostSet = {}
    raw = [{contentId:"episode",posterUrl:"https://fixture.invalid/episode.jpg"}]
    series = {contentId:"series",posterUrl:"https://fixture.invalid/series.jpg"}
    season = {contentId:"season",posterUrl:"https://fixture.invalid/season.jpg"}
    rows = AdmitVodEpisodes(raw,series,HasPlayableEpisodeId,ArtworkRowAdmitted,FirstImageUrl,season)
    m.vodDetailSeries = series : m.vodDetailItem = series
    m.vodDetailSeasons = [{key:"1",seasonId:"season",episodes:rows}]
    RenderVodDetail()
    thumb = EpisodeThumbNodes()[0]
    oldTimer = m.episodeArtworkTimer
    check_value("Admitted chapter art loads before season and series", true, thumb.uri = raw[0].posterUrl and thumb.fallbackUrls.Count() = 3)
    EpisodeStatus(thumb,"failed","OnEpisodePosterLoadStatus")
    check_value("Failed chapter requests admitted season within same deadline", true, thumb.uri = season.posterUrl and oldTimer.IsSameNode(m.episodeArtworkTimer))
    EpisodeStatus(thumb,"failed","OnEpisodePosterLoadStatus")
    check_value("Failed season requests admitted series without changing identity", true,thumb.uri = series.posterUrl and m.vodDetailSeasons[0].episodes[0].contentId = "episode")
    EpisodeStatus(thumb,"ready","OnEpisodePosterLoadStatus")
    check_value("Confirmed fallback retires deadline without reporting missing image", true, m.episodeArtworkTimer = invalid and not thumb.label.visible and not thumb.spinner.visible)
    CloseVodDetail(false)
end sub
function ArtworkRowAdmitted(row as Object) as Boolean
    return true
end function
