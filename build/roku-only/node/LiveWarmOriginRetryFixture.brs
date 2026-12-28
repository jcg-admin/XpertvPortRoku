sub RecordLiveLaunch(url as String, headers as Dynamic)
    m.routes.Push({ url:url, headers:headers })
end sub
sub RetireOsdTimer()
end sub
sub ClearAvFeedback()
end sub
function ClosePlayerMenu() as Boolean
    return true
end function
sub StopTsProxy()
end sub
sub StopVodDurTask()
end sub
sub RetireVodFallbackTimer()
end sub
sub ResetSubContent()
end sub
sub StopPcBridge()
end sub
sub RetireProxyForVod()
    m.proxyTask = invalid
end sub
sub FixtureUnobserveProxy(field as String)
end sub
function PROXY_PORT() as Integer
    return 18803
end function
function IsFormatError() as Boolean
    return false
end function
sub CapturePlaybackError()
end sub
function TryNextVodVariant(reason as String) as Boolean
    return false
end function
sub PlayVodUrlAt(index as Integer)
end sub
sub UpdateVodOsdMeta()
end sub
function CurPos() as Integer
    return 0
end function
sub RenderPlayerMenu()
end sub
function ReadStopNotice() as String
    return "stop"
end function
sub SetUpWarmRoute()
    SetupRenderer("none")
    m.osdMode = "live"
    m.routes = []
    m.liveGen = 11
    m.playStartedAt = 0
    m.vodGen = 8
    m.vodPlaybackState = "PLAYBACK_CANCELLED"
    m.bridgeUsed = false
    m.top.state = "loading"
    m.liveOsd = {}
    m.osd = {visible:false}
    m.streamHeaders = {tag:"first"}
    m.liveBackupUrls = ["https://fixture.invalid/second"]
    m.liveBackupHeaders = [{tag:"second"}]
    m.proxyTask = {generation:11,control:"RUN",UnobserveField:FixtureUnobserveProxy}
    PlayUrl("https://fixture.invalid/first", m.streamHeaders)
end sub
sub DeliverLiveState(state as String)
    m.video.state = state
    DispatchFreshRendererState(m.video, state)
end sub
sub ProbeWarmInterruption(state as String)
    SetUpWarmRoute()
    proxy = m.proxyTask
    DeliverLiveState("playing")
    DeliverLiveState(state)
    matched = false
    if m.routes.Count() = 2
        second = m.routes[1]
        matched = second.url = "https://fixture.invalid/second" and second.headers.tag = "second"
    end if
    check_value(state + " after Playing keeps recovery in the originating channel", true, matched and m.top.state = "playing" and m.proxyTask = invalid and proxy.control = "STOP")
end sub
sub Main()
    m.failures = 0
    SetUpWarmRoute()
    DeliverLiveState("buffering")
    check_value("Startup buffering leaves the available source for later", true, m.routes.Count() = 1 and m.top.state = "buffering" and m.liveBackupUrls.Count() = 1)
    SetUpWarmRoute()
    DeliverLiveState("stopped")
    check_value("Stopped before any startup evidence keeps the existing terminal", true, m.routes.Count() = 1 and m.top.state = "stopped" and m.liveBackupUrls.Count() = 1)
    ProbeWarmInterruption("stopped")
    ProbeWarmInterruption("closed")
    SetUpWarmRoute()
    DeliverLiveState("playing")
    m.liveBackupUrls = []
    m.liveBackupHeaders = []
    DeliverLiveState("closed")
    check_value("Exhausted warm source sends terminal state and generation to Home", true, m.routes.Count() = 1 and m.top.state = "closed" and m.top.stateGeneration = 11)
    SetUpWarmRoute()
    DeliverLiveState("playing")
    OnControlChanged({GetData:ReadStopNotice})
    DeliverLiveState("stopped")
    check_value("Intentional STOP never consumes an alternate", true, m.routes.Count() = 1 and m.liveBackupUrls.Count() = 1 and m.video.content = invalid and m.top.state = "playing")
    SetUpWarmRoute()
    DeliverLiveState("playing")
    old = CaptureRendererState(m.video, "closed")
    PlayUrl("https://fixture.invalid/replacement", {tag:"replacement"})
    m.video.state = "closed"
    OnVideoState(old)
    check_value("Queued terminal from the prior source cannot consume an alternate", true, m.routes.Count() = 2 and m.top.state = "playing" and m.liveBackupUrls.Count() = 1)
    DeliverLiveState("closed")
    check_value("New source cannot inherit the old source's Playing", true, m.routes.Count() = 2 and m.top.state = "closed" and m.liveBackupUrls.Count() = 1)
    SetUpWarmRoute()
    DeliverLiveState("playing")
    m.video.state = "buffering"
    DispatchFreshRendererState(m.video, "stopped")
    check_value("A nonmatching state cannot consume an alternate", true, m.routes.Count() = 1 and m.top.state = "playing" and m.liveBackupUrls.Count() = 1)
    SetUpWarmRoute()
    DeliverLiveState("error")
    check_value("Owned startup error still tries its previous alternate", true, m.routes.Count() = 2 and m.liveBackupUrls.Count() = 0)
    SetUpWarmRoute()
    m.videoStateHasNoticeEpoch = false
    DeliverLiveState("playing")
    DeliverLiveState("closed")
    check_value("Without epoch context a warm terminal goes to Home without spending an alternate", true, m.top.state = "closed" and m.top.stateGeneration = 11 and m.liveBackupUrls.Count() = 1 and m.routes.Count() = 1)
    SetUpWarmRoute()
    m.videoStateHasNoticeEpoch = false
    DeliverLiveState("error")
    check_value("Legacy error without epoch context still tries an alternate", true, m.routes.Count() = 2 and m.liveBackupUrls.Count() = 0)
    for each terminal in ["stopped", "closed"]
        SetUpWarmRoute()
        DeliverLiveState("buffering")
        DeliverLiveState(terminal)
        recovered = false
        if m.routes.Count() = 2 then recovered = m.routes[1].headers.tag = "second"
        check_value("Observed startup buffering permits alternate on " + terminal, true, recovered and m.top.state = "buffering")
    end for
    SetUpWarmRoute()
    DeliverLiveState("buffering")
    OnControlChanged({GetData:ReadStopNotice})
    DeliverLiveState("closed")
    check_value("STOP after startup buffering cannot spend the remaining alternate", true, m.routes.Count() = 1 and m.liveBackupUrls.Count() = 1)
    SetUpWarmRoute()
    m.videoStateHasNoticeEpoch = false
    DeliverLiveState("buffering")
    DeliverLiveState("closed")
    check_value("Startup without context continues terminal projection", true, m.routes.Count() = 1 and m.top.state = "closed" and m.top.stateGeneration = 11)
    SetUpWarmRoute()
    DeliverLiveState("buffering")
    m.liveBackupUrls = []
    DeliverLiveState("closed")
    check_value("Startup without another origin projects terminal unchanged", true, m.routes.Count() = 1 and m.top.state = "closed" and m.top.stateGeneration = 11)
    SetUpWarmRoute()
    DeliverLiveState("buffering")
    PlayUrl("https://fixture.invalid/new", {tag:"new"})
    DeliverLiveState("stopped")
    check_value("New source cannot inherit earlier buffering", true, m.routes.Count() = 2 and m.top.state = "stopped" and m.liveBackupUrls.Count() = 1)
    CheckLiveOriginWatchdog()
    print "FAILURES=";m.failures
end sub
