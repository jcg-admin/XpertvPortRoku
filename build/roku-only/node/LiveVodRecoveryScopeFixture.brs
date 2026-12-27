function match_proxy(other as Object) as Boolean
    return m.id = other.id
end function
function source_node() as Object
    return m.node
end function
function state_data() as String
    return m.data
end function
sub PlayUrl(url as String, headers as Object)
    m.routes.Push({url:url, selected:headers.fixture})
end sub
function IsFormatError() as Boolean
    return m.formatIssue
end function
sub CapturePlaybackError()
end sub
function TryNextVodVariant(reason as String) as Boolean
    return false
end function
sub SetVodPlaybackState(state as String)
    m.vodPlaybackState = state
end sub
sub PlayVodUrlAt(index as Integer)
    m.hostStarts.Push(index)
end sub
sub AutoSelectSpanishAudio()
end sub
sub UpdateVodOsdMeta()
end sub
function CurPos() as Integer
    return 0
end function
sub UpdateVodProgress(position as Integer)
end sub
sub RenderPlayerMenu()
end sub
sub ShowOSD()
end sub
sub PrepareFailure(mode as String, formatIssue as Boolean)
    m.osdMode = mode
    m.acceptLiveVideoEvents = true
    m.vodPlaybackState = "PLAYBACK_LOADING"
    m.vodIgnoreTerminal = false
    m.vodGen = 11
    m.liveGen = 11
    m.playStartedAt = 0
    m.playingVod = true
    m.video = {id:"active-video",IsSameNode:match_proxy,state:"error",content:{}}
    m.top = {state:"buffering"}
    m.vodUrlIdx = 0
    m.vodUrls = ["vod-primary","vod-alternate"]
    m.liveBackupUrls = ["live-alternate"]
    m.liveBackupHeaders = [{fixture:"live-context"}]
    m.hostStarts = []
    m.routes = []
    m.formatIssue = formatIssue
end sub
sub Main()
    m.failures = 0
    notices = {GetRoSGNode:source_node,GetData:state_data,data:"error"}
    PrepareFailure("live",false)
    notices.node = m.video
    OnVideoState(notices)
    check_value("Live failure does not launch a leftover VOD alternate", true, m.hostStarts.Count() = 0 and m.routes.Count() = 1)
    PrepareFailure("live",true)
    notices.node = m.video
    OnVideoState(notices)
    check_value("Live format error does not publish stale VOD nocodec", true, m.top.state <> "nocodec" and m.routes.Count() = 1)
    PrepareFailure("vod",false)
    notices.node = m.video
    OnVideoState(notices)
    check_value("Current VOD still launches its own alternate", 1, m.hostStarts.Count())
    PrepareFailure("vod",true)
    notices.node = m.video
    OnVideoState(notices)
    check_value("Current VOD still publishes terminal incompatible format", "nocodec", m.top.state)
    print "FAILURES="; m.failures.ToStr()
end sub
