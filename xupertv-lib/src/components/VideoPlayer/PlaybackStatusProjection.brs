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
    ' Un seek pendiente y acreditado por el temporizador vigente mantiene
    ' el aro; la espera normal, la recuperacion y el error conservan su aviso.
    pendingOwnedSeek = false
    if state = "buffering" and m.osdMode = "vod" and m.vodPlaybackState = "PLAYBACK_PLAYING" and m.vodSourceInstalled = true
        if m.vodWatchTimer <> invalid and m.vodRebufferSeekTarget <> invalid and m.vodRetryProgress <> invalid
            timer = m.vodWatchTimer
            progress = m.vodRetryProgress
            if timer.watchKind = "buffering" and timer.vodGeneration = m.vodGen and timer.playbackAttempt = m.audioMenuPlaybackSerial
                pendingOwnedSeek = progress.generation = m.vodGen and progress.attempt = m.audioMenuPlaybackSerial and progress.position <> invalid and progress.position > 0
                pendingOwnedSeek = pendingOwnedSeek and SafeStr(progress.contentId) <> "" and SafeStr(progress.contentId) = SafeStr(m.top.vodContentId) and SafeStr(progress.seriesId) = SafeStr(m.top.vodSeriesContentId)
            end if
        end if
    end if
    status = ""
    if state = "loading"
        status = "Preparando reproducción…"
    else if state = "buffering"
        if not pendingOwnedSeek then status = "Cargando contenido…"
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
        if busy and not pendingOwnedSeek and m.osdMode = "vod" and m.menuOpen <> true then hint = "Atrás: cancelar"
        m.playbackStatus.hint = hint
    end if
    RefreshPlaybackForeground()
end sub

sub RefreshPlaybackForeground()
    mode = m.top.displayMode
    if mode = "vod-mini"
        if m.spinner <> invalid
            m.spinner.visible = false
            m.spinner.control = "stop"
        end if
        if m.playbackStatus <> invalid then m.playbackStatus.visible = false
        if m.liveStatus <> invalid then m.liveStatus.visible = false
        return
    end if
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
