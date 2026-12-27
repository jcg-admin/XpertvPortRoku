sub OnStatusMessage(event as Object)
    msg = SafeStr(event.GetData())
    if msg <> SafeStr(m.top.statusMessage) then return
    m.liveStatusLabel.text = msg
    m.liveStatus.visible = (msg <> "" and m.top.displayMode = "fullscreen")
end sub
sub SetPlaybackUiState(state as String)
    busy = state = "loading" or state = "buffering"
    if m.spinner <> invalid
        m.spinner.visible = busy
        if busy
            m.spinner.control = "start"
        else
            m.spinner.control = "stop"
        end if
    end if
    status = ""
    if state = "loading"
        status = "Preparando reproducción…"
    else if state = "buffering"
        status = "Cargando contenido…"
    else if state = "timeout"
        status = "Tiempo de espera agotado"
    else if state = "error"
        status = "No se pudo reproducir"
    else if state = "nocodec"
        status = "Formato incompatible"
    end if
    if m.playbackStatus <> invalid
        m.playbackStatus.message = status
        m.playbackStatus.visible = status <> ""
    end if
end sub
