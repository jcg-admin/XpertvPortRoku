function IsFormatError() as Boolean
    return false
end function
function TryNextVodVariant(reason as String) as Boolean
    if m.watchRecoveryMode <> true then return false
    m.recoveryCalls = m.recoveryCalls + 1
    m.recoveryReason = reason
    if m.recoveryAvailable <> true then return false
    m.vodIgnoreTerminal = true
    m.vodSourceInstalled = false
    m.playingVod = false
    m.vodPlaybackState = "PLAYBACK_LOADING"
    return true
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
    if TestWatchRecovery()
        CheckWatchRecovery()
        print "FAILURES=";m.failures
        return
    end if
    if TestZeroStartup()
        CheckZeroStartup()
        print "FAILURES=";m.failures
        return
    end if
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

sub CheckZeroStartup()
    for each position in [0, 3]
        m.video.content = {}
        m.video.position = position
        m.video.state = "playing"
        m.vodPlaybackState = "PLAYBACK_LOADING"
        m.top = {}
        m.audioMenuPlaybackSerial = 4
        timer = TimeoutNode("startup")
        timer.vodGeneration = m.vodGen
        timer.playbackAttempt = 4
        timer.watchKind = "startup"
        m.vodWatchTimer = timer
        OnVideoState(TimeoutEvent(m.video, "playing"))
        if position = 0
            check_value("Playing at zero keeps its startup deadline", true, m.vodWatchTimer <> invalid)
            OnVodWatchdog(TimeoutEvent(timer))
            check_value("Startup expiry at zero publishes a timeout", "vod_timeout_startup", m.top.lastErrorDetail)
        else
            OnVodWatchdog(TimeoutEvent(timer))
            check_value("Position advancement preserves valid playback", true, m.vodPlaybackState = "PLAYBACK_PLAYING" and m.video.content <> invalid and m.top.lastErrorDetail = invalid)
        end if
    end for
end sub

sub CheckWatchRecovery()
    m.watchRecoveryMode = true
    m.audioMenuPlaybackSerial = 4
    m.recoveryCalls = 0
    m.recoveryAvailable = true
    timer = PrepareWatchRecovery("startup", 0)
    OnVodWatchdog(TimeoutEvent(timer))
    check_value("Owned startup expiry schedules one admitted direct variant", true, m.recoveryCalls = 1 and m.recoveryReason = "startup_timeout" and m.vodPlaybackState = "PLAYBACK_LOADING")
    check_value("Outgoing renderer stops without reporting terminal failure", true, m.video.control = "stop" and m.video.content = invalid and m.vodSourceInstalled = false and m.top.lastErrorDetail = invalid)
    OnVodWatchdog(TimeoutEvent(timer))
    check_value("Duplicate startup expiry cannot schedule another route", true, m.recoveryCalls <= 1)
    m.recoveryCalls = 0
    timer = PrepareWatchRecovery("buffering", 0)
    m.vodRetryProgress = {position:3}
    OnVodWatchdog(TimeoutEvent(timer))
    check_value("Rebuffer at zero after prior advance stays terminal", true, m.recoveryCalls = 0 and m.top.lastErrorDetail = "vod_timeout_buffering")
    m.recoveryCalls = 0
    m.recoveryAvailable = false
    timer = PrepareWatchRecovery("buffering", 0)
    OnVodWatchdog(TimeoutEvent(timer))
    check_value("Initial buffering checks alternatives before reporting exhaustion", true, m.recoveryCalls = 1 and m.top.lastErrorDetail = "vod_timeout_buffering")
    m.recoveryCalls = 0
    timer = PrepareWatchRecovery("startup", 0)
    m.vodPlaybackState = "PLAYBACK_FAILED"
    m.top.lastErrorDetail = "access_denied"
    OnVodWatchdog(TimeoutEvent(timer))
    check_value("Terminal access denial never schedules a replacement", true, m.recoveryCalls = 0 and m.top.lastErrorDetail = "access_denied")
end sub

function PrepareWatchRecovery(kind as String, position as Integer) as Object
    m.top = {}
    m.vodPlaybackState = "PLAYBACK_LOADING"
    m.video.content = {}
    m.video.position = position
    m.video.state = "buffering"
    m.vodSourceInstalled = true
    m.playingVod = true
    m.vodRetryProgress = invalid
    timer = TimeoutNode("startup")
    timer.vodGeneration = m.vodGen
    timer.playbackAttempt = m.audioMenuPlaybackSerial
    timer.watchKind = kind
    m.vodWatchTimer = timer
    return timer
end function
