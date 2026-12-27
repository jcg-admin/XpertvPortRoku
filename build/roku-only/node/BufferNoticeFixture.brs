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
    m.spinner = {visible:false}
    m.playbackStatus = {visible:false}
    m.video = {id:"active-video",IsSameNode:match_proxy,state:"playing"}
    m.top = {state:"playing"}
    OnVideoState({GetRoSGNode:source_node,node:m.video,GetData:state_data,data:"buffering"})
    check_value("Queued buffering cannot replace current Live playback", "playing", m.top.state)
    check_value("Queued buffering cannot raise a false loading indicator", false, m.spinner.visible)
    m.video.state = "buffering"
    OnVideoState({GetRoSGNode:source_node,node:m.video,GetData:state_data,data:"buffering"})
    check_value("Current buffering remains visible to the scene", "buffering", m.top.state)
    check_value("Current buffering still shows its loading indicator", true, m.spinner.visible)
    print "FAILURES="; m.failures.ToStr()
end sub
