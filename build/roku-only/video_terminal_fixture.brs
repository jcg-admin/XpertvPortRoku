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
end sub
sub PlayVodUrlAt(index as Integer)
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
    m.osdMode = "live"
    m.acceptLiveVideoEvents = true
    m.playingVod = false
    m.playStartedAt = 0
    m.liveGen = 11
    m.spinner = {}
    m.video = {state:"buffering"}
    m.top = {state:"buffering"}
    OnVideoState({GetData:state_data,data:"stopped"})
    check_value("Late stop does not replace live buffering", "buffering", m.top.state)
    m.osdMode = "vod"
    m.vodPlaybackState = "PLAYBACK_LOADING"
    m.vodIgnoreTerminal = false
    m.top.state = "playing"
    m.video.state = "playing"
    OnVideoState({GetData:state_data,data:"closed"})
    check_value("Late close does not replace VOD playing", "playing", m.top.state)
    m.video.state = "closed"
    OnVideoState({GetData:state_data,data:"closed"})
    check_value("Current close remains visible", "closed", m.top.state)
    m.osdMode = "live"
    m.video.state = "stopped"
    OnVideoState({GetData:state_data,data:"stopped"})
    check_value("Current stop remains visible", "stopped", m.top.state)
    print "FAILURES="; m.failures.ToStr()
end sub
