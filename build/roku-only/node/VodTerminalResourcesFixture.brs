function IsFormatError() as Boolean
    return false
end function
function TryNextVodVariant(reason as String) as Boolean
    return false
end function
sub CapturePlaybackError()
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
    print "FAILURES=";m.failures
end sub
