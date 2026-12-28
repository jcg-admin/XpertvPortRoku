sub PlayVodUrl()
    if m.vodVariants = invalid or m.vodVariantIdx < 0 or m.vodVariantIdx >= m.vodVariants.Count()
        SetPlaybackUiState("error")
        m.top.state = "error"
        return
    end if
    variant = m.vodVariants[m.vodVariantIdx]
    m.vodUrls = variant.urls
    m.vodUrlHeaders = variant.urlHeaders
    m.vodHeaders = variant.headers
    m.vodDuration = variant.duration
    ' La variante admitida aporta únicamente su propio indicio de códec.
    ' Los formatos observados se publican cuando el nuevo Video los confirma.
    m.top.detectedVideoCodec = SafeStr(variant.codec)
    m.top.detectedVideoFormat = ""
    m.top.detectedAudioFormat = ""
    if m.vodAltProbeDeadline <> invalid then RetireVodAlternateProbeDeadline()
    retiredProbe = m.probeTask
    m.probeTask = invalid
    m.vodProbeAlternateIndex = invalid
    if retiredProbe <> invalid then retiredProbe.control = "STOP"
    m.vodProbeAttempt = m.vodProbeAttempt + 1
    m.vodObservedRouteFormat = invalid
    if m.vodAltProbeClock <> invalid and m.vodAltProbeGeneration = m.vodGen
        ProbeVodAlternateRoute(0)
        return
    end if
    probe = createObject("roSGNode", "VodProbeTask")
    if probe <> invalid
        probe.generation = m.vodGen
        probe.attempt = m.vodProbeAttempt
        if probe.ObserveField("okUrl", "OnVodHostPicked")
            probe.urls = m.vodUrls
            probe.headers = m.vodHeaders
            probe.headerList = m.vodUrlHeaders
            m.probeTask = probe
            initialClock = CreateObject("roTimespan")
            if ArmVodAlternateProbeDeadline(probe, invalid, 6000, initialClock)
                probe.control = "RUN"
                return
            end if
            m.probeTask = invalid
            probe.UnobserveField("okUrl")
            FinishInitialVodProbeDeadline(false)
            return
        end if
    end if
    FinishInitialVodProbeDeadline(false)
end sub
sub OnVodHostPicked(event as Object)
    src = event.GetRoSGNode()
    if src = invalid or m.probeTask = invalid then return
    if not src.isSameNode(m.probeTask) then return
    if src.generation <> m.vodGen or src.attempt <> m.vodProbeAttempt then return
    deadline = m.vodAltProbeDeadline
    m.probeTask = invalid
    if deadline <> invalid then RetireVodAlternateProbeDeadline()
    outcome = SafeStr(src.sourceOutcome)
    if deadline <> invalid
        if deadline.index = invalid and deadline.clock.TotalMilliseconds() >= 6000
            FinishInitialVodProbeDeadline(true, outcome)
            return
        end if
    end if
    indexOverride = m.vodProbeAlternateIndex
    m.vodProbeAlternateIndex = invalid
    if indexOverride <> invalid
        if outcome = "access_denied"
            m.playingVod = false
            SetVodPlaybackState("PLAYBACK_FAILED")
            SetPlaybackUiState("error")
            m.top.state = "error"
            return
        end if
        if Type(m.vodUrls) <> "roArray" then return
        if indexOverride < 0 or indexOverride >= m.vodUrls.Count() then return
        alternateFormat = SafeStr(src.observedFormat)
        formatKnown = alternateFormat = "mp4" or alternateFormat = "ts" or alternateFormat = "hls" or alternateFormat = "dash" or alternateFormat = "mkv"
        if m.vodAltProbeClock = invalid or m.vodAltProbeClock.TotalMilliseconds() >= 6000 or outcome = "non_media" or not formatKnown or src.selectedIndex <> 0 or event.GetData() <> m.vodUrls[indexOverride]
            reason = "hosts_agotados"
            if deadline <> invalid and m.vodAltProbeClock <> invalid and m.vodAltProbeClock.TotalMilliseconds() < 6000
                if deadline.reason = "format" then reason = "format"
            end if
            ProbeVodAlternateRoute(indexOverride + 1, reason)
            return
        end if
    end if
    if outcome = "non_media" or outcome = "access_denied"
        if outcome = "non_media"
            if TryNextVodVariant("hosts_agotados") then return
        end if
        m.playingVod = false
        SetVodPlaybackState("PLAYBACK_FAILED")
        SetPlaybackUiState("error")
        m.top.state = "error"
        return
    end if
    url = SafeStr(event.GetData())
    if url = ""
        ' Un sondeo vacío no descarta una ruta directa ya admitida.
        if Type(m.vodUrls) = "roArray" and Type(m.vodVariants) = "roArray" and m.vodVariantIdx <> invalid
            if m.vodVariantIdx >= 0 and m.vodVariantIdx < m.vodVariants.Count()
                directRoute = CreateObject("roRegex", "^https?://[^/?#\s]+", "i")
                for i = 0 to m.vodUrls.Count() - 1
                    candidate = SafeStr(m.vodUrls[i])
                    if directRoute.IsMatch(candidate)
                        m.vodUrlIdx = i
                        PlayVodUrlAt(i)
                        return
                    end if
                end for
            end if
        end if
        SetVodPlaybackState("PLAYBACK_FAILED")
        SetPlaybackUiState("error")
        m.top.state = "error"
        return
    end if
    index = src.selectedIndex
    if indexOverride <> invalid then index = indexOverride
    if index = invalid or m.vodUrls = invalid
        SetPlaybackUiState("error")
        m.top.state = "error"
        return
    end if
    if index < 0 or index >= m.vodUrls.Count() or m.vodUrls[index] <> url
        SetPlaybackUiState("error")
        m.top.state = "error"
        return
    end if
    m.vodUrlIdx = index
    h = ResolveVodRouteContext(m.vodUrlIdx, m.vodUrlHeaders, m.vodHeaders)
    SetPlaybackUiState("loading")
    m.playingVod = true
    format = StreamFormatForUrl(url, "")
    ' El tipo HTTP sólo orienta las rutas sin extensión reconocida.
    if format = ""
        format = m.vodVariants[m.vodVariantIdx].format
        observed = SafeStr(src.observedFormat)
        if observed = "mp4" or observed = "ts" or observed = "hls" or observed = "dash" or observed = "mkv"
            format = observed
            m.vodObservedRouteFormat = {generation:m.vodGen, attempt:m.vodProbeAttempt, variant:m.vodVariantIdx, index:index, url:url, format:observed}
        end if
    end if
    LaunchVodStream(url, h, format)
end sub
sub PlayVodUrlAt(idx as Integer)
    if m.vodUrls = invalid or idx < 0 or idx >= m.vodUrls.Count()
        SetPlaybackUiState("error")
        m.top.state = "error"
        return
    end if
    if m.vodAltProbeDeadline <> invalid then RetireVodAlternateProbeDeadline()
    retiredProbe = m.probeTask
    m.probeTask = invalid
    m.vodProbeAlternateIndex = invalid
    if retiredProbe <> invalid then retiredProbe.control = "STOP"
    m.vodUrlIdx = idx
    h = ResolveVodRouteContext(idx, m.vodUrlHeaders, m.vodHeaders)
    SetPlaybackUiState("loading")
    m.playingVod = true
    url = m.vodUrls[idx]
    format = StreamFormatForUrl(url, "")
    if format = ""
        format = m.vodVariants[m.vodVariantIdx].format
        observed = m.vodObservedRouteFormat
        ' Sólo la misma ruta del mismo intento conserva su evidencia HTTP.
        if observed <> invalid
            if observed.generation = m.vodGen and observed.attempt = m.vodProbeAttempt and observed.variant = m.vodVariantIdx and observed.index = idx and observed.url = url
                format = observed.format
            end if
        end if
    end if
    LaunchVodStream(url, h, format)
end sub

sub ProbeVodAlternateRoute(firstIndex as Integer, reason = "hosts_agotados" as String)
    ' Un reloj local cubre todo el rescate de esta selección. Un nuevo
    ' título o cambio explícito puede iniciar otro ciclo independiente.
    if m.vodAltProbeClock = invalid or m.vodAltProbeGeneration <> m.vodGen
        m.vodAltProbeClock = CreateObject("roTimespan")
        m.vodAltProbeGeneration = m.vodGen
        m.vodAltProbeBlocked = false
    end if
    m.playingVod = false
    m.vodIgnoreTerminal = true
    m.vodSourceInstalled = false
    for idx = firstIndex to m.vodUrls.Count() - 1
        url = SafeStr(m.vodUrls[idx])
        lowerUrl = LCase(url)
        if Left(lowerUrl, 7) = "http://" or Left(lowerUrl, 8) = "https://"
            if StreamFormatForUrl(url, "") <> ""
                PlayVodUrlAt(idx)
                return
            end if
            budget = 6000 - m.vodAltProbeClock.TotalMilliseconds()
            if budget > 0 and m.vodAltProbeBlocked <> true
                probe = CreateObject("roSGNode", "VodProbeTask")
                if probe <> invalid
                    m.vodProbeAttempt = m.vodProbeAttempt + 1
                    probe.generation = m.vodGen
                    probe.attempt = m.vodProbeAttempt
                    if probe.ObserveField("okUrl", "OnVodHostPicked")
                        probe.urls = [url]
                        probe.headers = ResolveVodRouteContext(idx, m.vodUrlHeaders, m.vodHeaders)
                        probe.budgetMs = budget
                        m.vodProbeAlternateIndex = idx
                        m.probeTask = probe
                        if ArmVodAlternateProbeDeadline(probe, idx, budget)
                            m.vodAltProbeDeadline.reason = reason
                            probe.control = "RUN"
                            return
                        end if
                        ' Sin observador no sacrificar el límite ni dejar una Task pendiente.
                        m.probeTask = invalid
                        m.vodProbeAlternateIndex = invalid
                        m.vodAltProbeBlocked = true
                        probe.UnobserveField("okUrl")
                    end if
                end if
            end if
        end if
    end for
    if reason = "format" and m.vodAltProbeClock.TotalMilliseconds() < 6000
        if TryNextVodVariant("format") then return
        if m.tsProxyTask <> invalid then StopTsProxy()
        if m.vodDurTask <> invalid then StopVodDurTask()
        SetVodPlaybackState("PLAYBACK_FAILED")
        SetPlaybackUiState("nocodec")
        m.top.state = "nocodec"
        return
    end if
    if TryNextVodVariant("hosts_agotados") then return
    SetVodPlaybackState("PLAYBACK_FAILED")
    if m.vodAltProbeClock.TotalMilliseconds() >= 6000
        m.top.lastErrorCode = -1006
        m.top.lastErrorMessage = "Tiempo de espera agotado"
        m.top.lastErrorDetail = "vod_timeout_alt_probe"
        SetPlaybackUiState("timeout")
    else
        SetPlaybackUiState("error")
    end if
    m.top.state = "error"
end sub

function ArmVodAlternateProbeDeadline(probe as Object, index as Dynamic, budget as Integer, clock = invalid as Dynamic) as Boolean
    timer = CreateObject("roSGNode", "Timer")
    if timer = invalid then return false
    timer.repeat = false
    timer.duration = budget / 1000.0
    if not timer.ObserveField("fire", "OnVodAlternateProbeDeadline") then return false
    if clock = invalid then clock = m.vodAltProbeClock
    m.vodAltProbeDeadline = {timer:timer, task:probe, generation:m.vodGen, attempt:m.vodProbeAttempt, index:index, clock:clock}
    timer.control = "start"
    return true
end function

sub RetireVodAlternateProbeDeadline()
    deadline = m.vodAltProbeDeadline
    m.vodAltProbeDeadline = invalid
    if deadline = invalid then return
    deadline.timer.UnobserveField("fire")
    deadline.timer.control = "stop"
end sub

sub OnVodAlternateProbeDeadline(event as Object)
    deadline = m.vodAltProbeDeadline
    sender = event.GetRoSGNode()
    if deadline = invalid or sender = invalid or m.probeTask = invalid then return
    if not deadline.timer.IsSameNode(sender) or not deadline.task.IsSameNode(m.probeTask) then return
    if deadline.generation <> m.vodGen or deadline.attempt <> m.vodProbeAttempt then return
    if deadline.index <> m.vodProbeAlternateIndex or deadline.clock = invalid or m.osdMode <> "vod" then return
    if m.vodPlaybackState = "PLAYBACK_CANCELLED" or m.vodPlaybackState = "PLAYBACK_FAILED" then return
    remaining = 6000 - deadline.clock.TotalMilliseconds()
    if remaining > 0
        deadline.timer.control = "stop"
        deadline.timer.duration = remaining / 1000.0
        deadline.timer.control = "start"
        return
    end if
    m.probeTask = invalid
    m.vodProbeAlternateIndex = invalid
    outcome = SafeStr(deadline.task.sourceOutcome)
    RetireVodAlternateProbeDeadline()
    deadline.task.UnobserveField("okUrl")
    deadline.task.control = "STOP"
    if deadline.index = invalid
        FinishInitialVodProbeDeadline(true, outcome)
        return
    end if
    if outcome = "access_denied"
        m.playingVod = false
        SetVodPlaybackState("PLAYBACK_FAILED")
        SetPlaybackUiState("error")
        m.top.state = "error"
        return
    end if
    ProbeVodAlternateRoute(deadline.index + 1)
end sub

sub FinishInitialVodProbeDeadline(expired as Boolean, outcome = "" as String)
    ' Una respuesta tardía no aporta formato al arranque.
    denied = outcome = "access_denied" or outcome = "non_media"
    if not denied and Type(m.vodUrls) = "roArray"
        for idx = 0 to m.vodUrls.Count() - 1
            url = LCase(SafeStr(m.vodUrls[idx]))
            if Left(url, 7) = "http://" or Left(url, 8) = "https://"
                if StreamFormatForUrl(url, "") <> ""
                    PlayVodUrlAt(idx)
                    return
                end if
            end if
        end for
    end if
    m.playingVod = false
    SetVodPlaybackState("PLAYBACK_FAILED")
    if expired and not denied
        m.top.lastErrorCode = -1006
        m.top.lastErrorMessage = "Tiempo de espera agotado"
        m.top.lastErrorDetail = "vod_timeout_initial_probe"
        SetPlaybackUiState("timeout")
    else
        SetPlaybackUiState("error")
    end if
    m.top.state = "error"
end sub
