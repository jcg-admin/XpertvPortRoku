sub ArmVodWatchdog(kind as String)
    if m.vodWatchdogEnabled <> true or m.osdMode <> "vod" then return
    if m.video = invalid or m.vodWatchTimer <> invalid then return
    if kind = "ts_setup"
        if m.tsProxyTask = invalid then return
    else if kind = "portal"
        if m.slbTask = invalid and m.licTask = invalid then return
    else if m.video.content = invalid
        return
    end if
    if m.vodPlaybackState = "PLAYBACK_FAILED" or m.vodPlaybackState = "PLAYBACK_CANCELLED" then return
    timer = CreateObject("roSGNode", "Timer")
    if timer = invalid then return
    if not timer.AddField("vodGeneration", "integer", false) then return
    if not timer.AddField("playbackAttempt", "integer", false) then return
    if not timer.AddField("watchKind", "string", false) then return
    timer.vodGeneration = m.vodGen
    timer.playbackAttempt = m.audioMenuPlaybackSerial
    timer.watchKind = kind
    ' Perfil inicial local: conservar plazos de inicio y buffering usados en Live.
    timer.duration = 15
    if kind = "buffering" then timer.duration = 20
    if kind = "ts_setup" then timer.duration = 6
    ' SLB y licencia se consultan en paralelo; cada uno admite hasta 6 intentos de 11 s.
    if kind = "portal" then timer.duration = 72
    timer.repeat = false
    if not timer.ObserveField("fire", "OnVodWatchdog") then return
    if kind = "buffering"
        m.vodRebufferPosition = m.video.position
        ' Un seek suele provocar buffering después de emitir la orden.
        ' Conservar su origen y destino sólo mientras sean del intento vigente.
        pending = m.vodManualSeek
        if pending <> invalid and m.vodSourceInstalled = true
            if pending.generation = m.vodGen and pending.attempt = m.audioMenuPlaybackSerial
                now = CreateObject("roDateTime").AsSeconds()
                if now >= pending.issuedAt and now - pending.issuedAt < 3
                    m.vodRebufferPosition = pending.origin
                    m.vodRebufferSeekTarget = pending.target
                    m.vodRebufferSeekSample = invalid
                end if
            end if
        end if
    end if
    if kind = "startup" and m.video.position <> invalid and m.video.position > 0
        ' El nodo reutilizado puede conservar la posición de la fuente retirada.
        m.vodStartupRetainedPosition = m.video.position
    end if
    m.vodWatchTimer = timer
    timer.control = "start"
end sub

sub RetireVodWatchdog()
    timer = m.vodWatchTimer
    m.vodWatchTimer = invalid
    m.vodStartupFreshSample = invalid
    m.vodStartupRetainedPosition = invalid
    m.vodStartupSeekAnchor = invalid
    m.vodStartupSeekOrigin = invalid
    m.vodStartupSeekSample = invalid
    m.vodRebufferPosition = invalid
    m.vodRebufferSeekTarget = invalid
    m.vodRebufferSeekSample = invalid
    if timer = invalid then return
    timer.UnobserveField("fire")
    timer.control = "stop"
end sub

sub OnVodWatchdog(event as Object)
    timer = event.GetRoSGNode()
    if timer = invalid or m.vodWatchTimer = invalid then return
    if not timer.IsSameNode(m.vodWatchTimer) then return
    if timer.vodGeneration <> m.vodGen or timer.playbackAttempt <> m.audioMenuPlaybackSerial then return
    resumeQueued = m.pendingVodSeek <> invalid and m.pendingVodSeek > 0
    retry = m.vodRetrySeek
    retryPending = retry <> invalid and retry.generation = timer.vodGeneration and retry.attempt = timer.playbackAttempt
    rebufferSeekPending = m.vodRebufferSeekTarget <> invalid
    RetireVodWatchdog()
    if m.osdMode <> "vod" or m.video = invalid then return
    if m.vodPlaybackState = "PLAYBACK_FAILED" or m.vodPlaybackState = "PLAYBACK_CANCELLED" then return
    if timer.watchKind = "portal"
        if m.slbTask <> invalid or m.licTask <> invalid then FailVodPortalSelection(true)
        return
    end if
    if timer.watchKind = "ts_setup"
        if m.tsProxyTask <> invalid and m.tsProxyReadyAccepted <> true
            FallBackFromTsProxy(SafeStr(m.tsProxyTask.srcUrl), m.tsProxyTask.headers)
        end if
        return
    end if
    if m.video.content = invalid then return
    state = SafeStr(m.video.state)
    if timer.watchKind = "buffering" and state <> "buffering" and state <> "playing" then return
    position = m.video.position
    positivePosition = position <> invalid and position > 0
    if state = "paused" or state = "error" or state = "finished" or state = "closed" or state = "stopped" or state = "stopping" then return
    ' Una recuperación madura admite sólo una alternativa directa explícita de
    ' la selección vigente; no reinicia plazos ni reemplaza un seek manual.
    if timer.watchKind = "buffering" and not rebufferSeekPending and not resumeQueued and not retryPending
        if m.vodMatureRecoveryGeneration <> m.vodGen and m.vodSourceInstalled = true and m.playingBridge <> true and m.bridgeUsed <> true and m.tsProxyTask = invalid
            if m.vodRetryProgress <> invalid and Type(m.vodUrls) = "roArray" and m.vodUrlIdx <> invalid and m.vodUrlIdx >= 0 and m.vodUrlIdx + 1 < m.vodUrls.Count()
                snapshot = GetVodRetrySnapshot()
                nextIdx = m.vodUrlIdx + 1
                nextUrl = SafeStr(m.vodUrls[nextIdx])
                format = StreamFormatForUrl(nextUrl, "")
                lowerUrl = LCase(nextUrl)
                directRoute = Left(lowerUrl, 7) = "http://" or Left(lowerUrl, 8) = "https://"
                safeFormat = format = "mp4" or format = "hls" or format = "dash" or format = "mkv"
                if snapshot <> invalid and directRoute and safeFormat and nextUrl <> m.vodUrls[m.vodUrlIdx]
                    m.vodMatureRecoveryGeneration = m.vodGen
                    m.vodMatureRecoveryVariant = m.vodVariantIdx
                    m.vodRetrySeek = {generation:m.vodGen, position:snapshot.position}
                    m.vodIgnoreTerminal = true
                    m.vodSourceInstalled = false
                    m.playingVod = false
                    if m.vodDurTask <> invalid then StopVodDurTask()
                    m.video.control = "stop"
                    m.video.content = invalid
                    SetVodPlaybackState("PLAYBACK_LOADING")
                    SetPlaybackUiState("recovering")
                    ProbeVodAlternateRoute(nextIdx)
                    return
                end if
            end if
        end if
    end if
    ' Sólo una ruta directa sin avance confirmado puede ceder al siguiente intento.
    beforeAdvance = timer.watchKind = "startup" or not positivePosition
    progress = m.vodRetryProgress
    if progress <> invalid and progress.position > 0 then beforeAdvance = false
    matureRecoveryActive = m.vodMatureRecoveryGeneration = m.vodGen and m.vodMatureRecoveryVariant = m.vodVariantIdx
    if beforeAdvance and not matureRecoveryActive and (timer.watchKind = "startup" or timer.watchKind = "buffering")
        if m.vodSourceInstalled = true and (m.playingVod = true or timer.watchKind = "startup") and m.playingBridge <> true and m.bridgeUsed <> true
            if Type(m.vodUrls) = "roArray" and m.vodUrlIdx <> invalid and m.vodUrlIdx >= 0 and m.vodUrlIdx + 1 < m.vodUrls.Count()
                ' Revoca este intento antes de que la ruta siguiente instale su Video.
                m.vodIgnoreTerminal = true
                m.vodSourceInstalled = false
                m.playingVod = false
                if m.vodDurTask <> invalid then StopVodDurTask()
                if m.tsProxyTask <> invalid then StopTsProxy()
                m.video.control = "stop"
                m.video.content = invalid
                SetVodPlaybackState("PLAYBACK_LOADING")
                SetPlaybackUiState("recovering")
                ProbeVodAlternateRoute(m.vodUrlIdx + 1)
                return
            end if
            if TryNextVodVariant("startup_timeout")
                ' El relevo ya revocó los avisos de la fuente anterior.
                m.video.control = "stop"
                m.video.content = invalid
                return
            end if
        end if
    end if
    m.playingVod = false
    m.vodSourceInstalled = false
    SetVodPlaybackState("PLAYBACK_FAILED")
    ' El vencimiento terminal también retira los productores auxiliares.
    if m.tsProxyTask <> invalid then StopTsProxy()
    if m.vodDurTask <> invalid then StopVodDurTask()
    ' Sólo una sesión instalada tiene dueño remoto conocido.
    if m.playingBridge = true and m.bridgeTask = invalid
        m.playingBridge = false
        m.bridgeUsed = false
        StopPcBridge()
    end if
    m.video.control = "stop"
    m.video.content = invalid
    m.top.lastErrorCode = -1006
    m.top.lastErrorMessage = "Tiempo de espera agotado"
    m.top.lastErrorDetail = "vod_timeout_" + timer.watchKind
    SetPlaybackUiState("timeout")
    m.top.state = "error"
end sub
