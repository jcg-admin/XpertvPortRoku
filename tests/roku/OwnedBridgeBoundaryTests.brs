function SafeStr(value as Dynamic) as String
    if value = invalid then return ""
    return value.ToStr()
end function

sub RetireVodSelection()
    m.bridgeUsed = false
end sub

sub SetVodPlaybackState(value as String)
    m.playbackState = value
end sub

sub SetPlaybackUiState(value as String)
    m.uiState = value
end sub

sub Main()
    m.failures = 0
    m.top = {}
    m.pendingVodSeek = 19
    m.bridgeStopTask = invalid
    check_value("Staged profile provides no Bridge host", "", ReadVideoBridgeHost())
    check_value("Staged profile creates no Bridge task", invalid, CreateVideoBridgeTask())
    TryStartVodViaBridge({})
    check_value("Unavailable Bridge does not claim playback", false, m.bridgeUsed)
    check_value("Unavailable route returns a controlled UI state", true, m.top.state = "nocodec" and m.playbackState = "PLAYBACK_FAILED" and m.uiState = "nocodec")
    check_value("Unavailable route preserves the requested position", 19, m.pendingVodSeek)
    m.bridgeSessionHost = "fixture.invalid"
    m.bridgeSid = "retired"
    StopPcBridge()
    check_value("Stopping retires ownership without a Desktop task", true, m.bridgeSessionHost = "" and m.bridgeSid = "" and m.bridgeStopTask = invalid)
    print "FAILURES="; m.failures
end sub
