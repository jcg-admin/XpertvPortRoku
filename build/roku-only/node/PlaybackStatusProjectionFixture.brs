sub CheckProjection(state as String, message as String, busy as Boolean)
    SetPlaybackUiState(state)
    if busy then control = "start" else control = "stop"
    check_value(state + " projects expected indicator and message", true, m.spinner.visible = busy and m.spinner.control = control and m.playbackStatus.visible = (message <> "") and m.playbackStatus.message = message)
end sub
function SafeStr(value as Dynamic) as String
    if value = invalid then return ""
    return value.ToStr()
end function
function ModeNotice() as String
    return m.mode
end function
sub ClosePlayerMenu()
end sub
sub Main()
    m.failures = 0
    m.top = {displayMode: "fullscreen", statusMessage: ""}
    m.playerBg = {}
    m.videoFrame = {}
    m.video = {}
    m.osd = {}
    m.liveOsd = {}
    m.liveStatus = {}
    m.spinner = {}
    m.playbackStatus = {}
    CheckProjection("loading", "Preparando reproducción…", true)
    CheckProjection("buffering", "Cargando contenido…", true)
    CheckProjection("playing", "", false)
    CheckProjection("timeout", "Tiempo de espera agotado", false)
    CheckProjection("error", "No se pudo reproducir", false)
    CheckProjection("nocodec", "Formato incompatible", false)
    CheckProjection("paused", "", false)
    CheckProjection("none", "", false)
    m.top.displayMode = "embedded"
    SetPlaybackUiState("loading")
    check_value("Embedded startup keeps only the rotating indicator", true, m.spinner.visible and m.spinner.control = "start" and not m.playbackStatus.visible)
    SetPlaybackUiState("buffering")
    check_value("Embedded buffering has no generic banner", true, m.spinner.visible and m.spinner.control = "start" and not m.playbackStatus.visible)
    m.top.displayMode = "fullscreen"
    OnDisplayMode({GetData:ModeNotice, mode:"fullscreen"})
    check_value("Fullscreen restores the active buffering label", true, m.playbackStatus.visible and m.playbackStatus.message = "Cargando contenido…" and m.spinner.control = "start")
    m.top.displayMode = "embedded"
    OnDisplayMode({GetData:ModeNotice, mode:"embedded"})
    check_value("Returning to preview immediately removes the generic banner", true, not m.playbackStatus.visible and m.spinner.visible)
    SetPlaybackUiState("error")
    check_value("Preview still exposes a terminal error and stops animation", true, m.playbackStatus.visible and m.playbackStatus.message = "No se pudo reproducir" and not m.spinner.visible and m.spinner.control = "stop")
    print "FAILURES="; m.failures.ToStr()
end sub
