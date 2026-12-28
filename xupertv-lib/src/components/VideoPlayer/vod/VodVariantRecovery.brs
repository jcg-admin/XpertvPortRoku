function TryNextVodVariant(reason as String) as Boolean
    if m.vodVariants = invalid then return false
    nextIdx = FindNextDirectVodVariant(m.vodVariants, m.vodVariantIdx, m.hardwareInfo)
    if m.vodAltProbeClock <> invalid and m.vodAltProbeGeneration = m.vodGen
        if m.vodAltProbeBlocked = true or m.vodAltProbeClock.TotalMilliseconds() >= 6000
            ' Sin tiempo para sondeos, sólo admitir otra variante con ruta explícita.
            while nextIdx >= 0
                hasExplicitRoute = false
                routes = m.vodVariants[nextIdx].urls
                if Type(routes) = "roArray"
                    for each route in routes
                        url = LCase(SafeStr(route))
                        if Left(url, 7) = "http://" or Left(url, 8) = "https://"
                            if StreamFormatForUrl(url, "") <> "" then hasExplicitRoute = true
                        end if
                        if hasExplicitRoute then exit for
                    end for
                end if
                if hasExplicitRoute then exit while
                nextIdx = FindNextDirectVodVariant(m.vodVariants, nextIdx, m.hardwareInfo)
            end while
        end if
    end if
    if nextIdx >= 0
        fallbackTimer = CreateObject("roSGNode", "Timer")
        if fallbackTimer = invalid then return false
        fallbackTimer.duration = 0.25
        fallbackTimer.repeat = false
        if not fallbackTimer.ObserveField("fire", "OnVodFallbackTimer") then return false
        RetireVodSelection()
        m.vodVariantIdx = nextIdx
        m.vodUrlIdx = 0
        m.vodIgnoreTerminal = true
        m.vodSourceInstalled = false
        m.playingVod = false
        ClearPlaybackError()
        SetVodPlaybackState("PLAYBACK_LOADING")
        m.vodFallbackTimer = fallbackTimer
        SetPlaybackUiState("recovering")
        fallbackTimer.control = "start"
        return true
    end if
    if reason = "format" and not m.bridgeUsed and m.bestBridgeVariant <> invalid and ReadVideoBridgeHost() <> ""
        print "[XuperBridge] Pistas directas fallaron ("; reason; "); intentando integración opcional"
        TryStartVodViaBridge(m.bestBridgeVariant)
        return true
    end if
    return false
end function
sub OnVodFallbackTimer(event as Object)
    timer = m.vodFallbackTimer
    sender = event.GetRoSGNode()
    if timer = invalid or sender = invalid then return
    if not timer.IsSameNode(sender) then return
    RetireVodFallbackTimer()
    PlayVodUrl()
end sub

sub RetireVodFallbackTimer()
    timer = m.vodFallbackTimer
    m.vodFallbackTimer = invalid
    if timer = invalid then return
    timer.UnobserveField("fire")
    timer.control = "stop"
end sub
