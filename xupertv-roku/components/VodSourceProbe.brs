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
    if retiredProbe <> invalid then retiredProbe.control = "STOP"
    m.vodProbeAttempt = m.vodProbeAttempt + 1
    m.vodObservedRouteFormat = invalid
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
