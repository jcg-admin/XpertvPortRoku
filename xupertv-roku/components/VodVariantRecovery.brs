function TryNextVodVariant(reason as String) as Boolean
    if m.vodVariants = invalid then return false
    nextIdx = FindNextDirectVodVariant(m.vodVariants, m.vodVariantIdx, m.hardwareInfo)
    if nextIdx >= 0
        RetireVodSelection()
        m.vodVariantIdx = nextIdx
        m.vodUrlIdx = 0
        m.vodIgnoreTerminal = true
        m.vodSourceInstalled = false
        m.playingVod = false
        SetVodPlaybackState("PLAYBACK_LOADING")
        SetPlaybackUiState("loading")
        m.vodFallbackTimer = CreateObject("roSGNode", "Timer")
        m.vodFallbackTimer.duration = 0.25
        m.vodFallbackTimer.repeat = false
        m.vodFallbackTimer.ObserveField("fire", "OnVodFallbackTimer")
        m.vodFallbackTimer.control = "start"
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
