sub OnStatusMessage(event as Object)
    msg = SafeStr(event.GetData())
    if msg <> SafeStr(m.top.statusMessage) then return
    m.liveStatusLabel.text = msg
    RefreshPlaybackForeground()
end sub
sub SetPlaybackUiState(state as String)
    m.playbackUiState = state
    menuOwnsForeground = m.osdMode = "vod" and m.menuOpen = true
    busy = state = "loading" or state = "buffering" or state = "recovering"
    m.playbackStatusIsBusy = busy
    if m.spinner <> invalid
        m.spinner.visible = busy and not menuOwnsForeground
        if m.spinner.visible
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
    else if state = "recovering"
        status = "Probando otra fuente…"
    else if state = "timeout"
        status = "Tiempo de espera agotado"
    else if state = "error"
        status = "No se pudo reproducir"
    else if state = "nocodec"
        status = "Formato incompatible"
    end if
    if m.playbackStatus <> invalid
        m.playbackStatus.message = status
        hint = ""
        if busy and m.osdMode = "vod" and m.menuOpen <> true then hint = "Atrás: cancelar"
        m.playbackStatus.hint = hint
    end if
    RefreshPlaybackForeground()
end sub

sub RefreshPlaybackForeground()
    mode = m.top.displayMode
    menuOwnsForeground = m.osdMode = "vod" and m.menuOpen = true
    primaryVisible = false
    if m.playbackStatus <> invalid
        ' La vista previa mantiene el aro, sin el letrero de espera.
        previewBusy = mode = "embedded" and m.playbackStatusIsBusy = true
        hasMessage = m.playbackStatus.message <> invalid and m.playbackStatus.message <> ""
        primaryVisible = not menuOwnsForeground and not previewBusy and hasMessage
        m.playbackStatus.visible = primaryVisible
    end if
    if m.liveStatus <> invalid
        hasNotice = m.top.statusMessage <> invalid and m.top.statusMessage <> ""
        secondaryEligible = mode = "fullscreen" and hasNotice
        m.liveStatus.visible = secondaryEligible and not menuOwnsForeground and not primaryVisible
    end if
end sub
