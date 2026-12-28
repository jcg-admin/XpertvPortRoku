function IsFormatError() as Boolean
    return false
end function
function TryNextVodVariant(reason as String) as Boolean
    return false
end function
sub CapturePlaybackError()
    m.captures = m.captures + 1
end sub
sub AutoSelectSpanishAudio()
    m.audioSelections = m.audioSelections + 1
end sub
sub PlayVodUrlAt(index as Integer)
    m.alternate = index
end sub
sub Main()
    m.failures = 0
    m.osdMode = "vod"
    m.vodGen = 2
    m.playStartedAt = 0
    m.vodPlaybackState = "PLAYBACK_LOADING"
    m.vodSourceInstalled = true
    m.vodIgnoreTerminal = false
    m.playingVod = true
    m.video = TimeoutNode("video")
    m.video.state = "error"
    m.video.content = {}
    m.top = {}
    m.vodDirectUrl = "fixture-direct"
    m.playRequests = []
    m.durationUpdates = 0
    m.captures = 0
    m.audioSelections = 0
    m.osd = {visible:false}
    m.bridgeUsed = false
    m.playingBridge = false
    m.vodUrls = ["first", "last"]
    m.vodUrlIdx = 0
    proxy = TimeoutNode("proxy")
    duration = TimeoutNode("duration")
    m.tsProxyTask = proxy
    m.vodDurTask = duration
    if TestNaturalFinish()
        m.video.state = "paused"
        OnVideoState(TimeoutEvent(m.video, "finished"))
        check_value("A queued finish cannot retire the currently paused source", true, m.tsProxyTask.IsSameNode(proxy) and m.vodDurTask.IsSameNode(duration))
        m.video.state = "finished"
        OnVideoState(TimeoutEvent(m.video, "finished"))
        check_value("Natural finish retires the current TS and duration tasks", true, m.tsProxyTask = invalid and proxy.control = "STOP" and m.vodDurTask = invalid and duration.control = "STOP")
        OnTsProxyError(TimeoutEvent(proxy, "fixture"))
        OnVodDurDone(TimeoutEvent(duration, 450))
        check_value("Late TS notice cannot reopen the finished title", 0, m.playRequests.Count())
        check_value("Late duration cannot update the finished title", 0, m.durationUpdates)
        check_value("Natural finish is not converted into a playback error", true, m.vodPlaybackState = "PLAYBACK_FINISHED" and m.top.state = "finished")
        print "FAILURES=";m.failures
        return
    end if
    OnVideoState(TimeoutEvent(m.video, "error"))
    check_value("Available alternate still wins before terminal cleanup", true, m.alternate = 1 and m.tsProxyTask.IsSameNode(proxy))
    OnVideoState(TimeoutEvent(m.video, "error"))
    check_value("Exhaustion revokes current TS and duration tasks", true, m.tsProxyTask = invalid and proxy.control = "STOP" and m.vodDurTask = invalid and duration.control = "STOP")
    OnTsProxyError(TimeoutEvent(proxy, "fixture"))
    OnVodDurDone(TimeoutEvent(duration, 450))
    check_value("Late TS failure cannot launch direct playback", 0, m.playRequests.Count())
    check_value("Late duration cannot update failed playback", 0, m.durationUpdates)
    check_value("Exhaustion keeps the terminal playback error", true, m.vodPlaybackState = "PLAYBACK_FAILED" and m.top.state = "error")
    if TestTerminalLock() then CheckTerminalLock()
    print "FAILURES=";m.failures
end sub

sub CheckTerminalLock()
    m.video.state = "buffering"
    OnVideoState(TimeoutEvent(m.video, "buffering"))
    check_value("Retained Video cannot restart buffering after terminal VOD failure", true, m.top.state = "error" and m.ui = "error" and m.vodWatchTimer = invalid)
    m.video.state = "playing"
    OnVideoState(TimeoutEvent(m.video, "playing"))
    check_value("Retained Video cannot resume a terminal VOD attempt", true, m.vodPlaybackState = "PLAYBACK_FAILED" and m.top.state = "error" and m.audioSelections = 0)
    m.video.state = "error"
    OnVideoState(TimeoutEvent(m.video, "error"))
    check_value("A second Video error cannot replace a terminal diagnostic", 1, m.captures)

    m.vodPlaybackState = "PLAYBACK_LOADING"
    m.video.state = "playing"
    OnVideoState(TimeoutEvent(m.video, "playing"))
    check_value("A replacement attempt still accepts its playing notice", true, m.vodPlaybackState = "PLAYBACK_PLAYING" and m.top.state = "playing")
end sub
