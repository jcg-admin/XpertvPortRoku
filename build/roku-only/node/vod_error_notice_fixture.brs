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
    m.playingVod = true
    m.video = {id:"active-video",IsSameNode:match_proxy,state:"buffering", content:{}}
    m.top = {state:"buffering"}
    m.vodUrlIdx = 0
    m.vodUrls = ["fixture-current", "fixture-alternate"]
    m.hostStarts = []
    OnVideoState({GetRoSGNode:source_node,node:m.video,GetData:state_data,data:"error"})
    check_value("Late Video error cannot advance current DirectPlay origin", 0, m.vodUrlIdx)
    check_value("Late Video error cannot restart current buffering", 0, m.hostStarts.Count())
    m.vodUrlIdx = 0
    m.hostStarts = []
    m.video.state = "error"
    OnVideoState({GetRoSGNode:source_node,node:m.video,GetData:state_data,data:"error"})
    check_value("Current error advances to the available alternate", 1, m.vodUrlIdx)
    check_value("Current error launches alternate once", 1, m.hostStarts.Count())
    print "FAILURES="; m.failures.ToStr()
end sub
