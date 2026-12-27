sub CheckProjection(state as String, message as String, busy as Boolean)
    SetPlaybackUiState(state)
    if busy then control = "start" else control = "stop"
    check_value(state + " projects expected indicator and message", true, m.spinner.visible = busy and m.spinner.control = control and m.playbackStatus.visible = (message <> "") and m.playbackStatus.message = message)
end sub
sub Main()
    m.failures = 0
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
    print "FAILURES="; m.failures.ToStr()
end sub
