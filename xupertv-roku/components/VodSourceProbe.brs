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
    if SafeStr(variant.codec) <> "" then m.top.detectedVideoCodec = SafeStr(variant.codec)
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
            probe.control = "RUN"
            return
        end if
    end if
    SetPlaybackUiState("error")
    m.top.state = "error"
end sub
sub OnVodHostPicked(event as Object)
    src = event.GetRoSGNode()
    if src = invalid or m.probeTask = invalid then return
    if not src.isSameNode(m.probeTask) then return
    if src.generation <> m.vodGen or src.attempt <> m.vodProbeAttempt then return
    m.probeTask = invalid
    outcome = SafeStr(src.sourceOutcome)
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
            ProbeVodAlternateRoute(indexOverride + 1)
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

sub ProbeVodAlternateRoute(firstIndex as Integer)
    ' Un reloj local cubre todo el rescate de esta selección. Un nuevo
    ' título o cambio explícito puede iniciar otro ciclo independiente.
    if m.vodAltProbeClock = invalid or m.vodAltProbeGeneration <> m.vodGen
        m.vodAltProbeClock = CreateObject("roTimespan")
        m.vodAltProbeGeneration = m.vodGen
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
            if budget > 0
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
                        probe.control = "RUN"
                        return
                    end if
                end if
            end if
        end if
    end for
    if TryNextVodVariant("hosts_agotados") then return
    SetVodPlaybackState("PLAYBACK_FAILED")
    SetPlaybackUiState("error")
    m.top.state = "error"
end sub
