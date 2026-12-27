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
    return false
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
sub Main()
    m.failures = 0
    m.osdMode = "vod"
    m.vodPlaybackState = "PLAYBACK_LOADING"
    m.vodIgnoreTerminal = false
    m.vodGen = 11
    m.liveGen = 11
    m.playStartedAt = 0
    m.playingVod = false
    m.video = {id:"active-video",IsSameNode:match_proxy,state:"error", content:invalid}
    m.top = {state:"loading"}
    m.hostStarts = []
    OnVideoState({GetRoSGNode:source_node,node:m.video,GetData:state_data,data:"error"})
    check_value("Error before current VOD content cannot mark title failed", "PLAYBACK_LOADING", m.vodPlaybackState)
    check_value("Source selection keeps its loading state", "loading", m.top.state)
    m.vodPlaybackState = "PLAYBACK_LOADING"
    m.top.state = "loading"
    m.video.content = {}
    OnVideoState({GetRoSGNode:source_node,node:m.video,GetData:state_data,data:"error"})
    check_value("Matching Video error after installation still fails title", "PLAYBACK_FAILED", m.vodPlaybackState)
    check_value("Matching installed Video error remains publicly visible", "error", m.top.state)
    print "FAILURES="; m.failures.ToStr()
end sub
