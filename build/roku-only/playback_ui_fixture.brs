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
    m.liveGen = 1
    m.spinner = {visible:false,control:"stop"}
    m.playbackStatus = {message:"",visible:false}
    m.video = {state:"buffering",errorCode:-1}
    m.top = {}
    OnVideoState({GetData:state_data,data:"buffering"})
    check_value("Current buffering activates spinner", true, m.spinner.visible)
    check_value("Current buffering shows a status without numeric progress", "Cargando contenido…", m.playbackStatus.message)
    check_value("Buffering starts the native animation", "start", m.spinner.control)
    OnVideoState({GetData:state_data,data:"stopped"})
    check_value("Retired stop preserves current overlay", "Cargando contenido…", m.playbackStatus.message)
    m.video.state = "error"
    OnVideoState({GetData:state_data,data:"error"})
    check_value("Terminal error hides spinner", false, m.spinner.visible)
    check_value("Terminal error shows the current status", "No se pudo reproducir", m.playbackStatus.message)
    m.video.state = "playing"
    OnVideoState({GetData:state_data,data:"playing"})
    check_value("Playing removes overlay", false, m.playbackStatus.visible)
    check_value("Playing clears old text", "", m.playbackStatus.message)
    m.video.state = "buffering"
    OnVideoState({GetData:state_data,data:"buffering"})
    m.video.state = "stopped"
    OnVideoState({GetData:state_data,data:"stopped"})
    check_value("Stop clears previously active spinner", false, m.spinner.visible)
    check_value("Stop halts the native animation", "stop", m.spinner.control)
    print "FAILURES="; m.failures.ToStr()
end sub
