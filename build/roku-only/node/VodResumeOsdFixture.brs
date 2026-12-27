sub UpdateClock(event as Dynamic)
end sub
sub UpdateVodOsdMeta()
end sub
function CurPos() as Integer
    return 0
end function
sub RenderPlayerMenu()
end sub
sub Main()
    m.failures = 0
    SetupRenderer("paused")
    m.top.displayMode = "fullscreen"
    m.osd = {}
    m.liveOsd = {}
    m.playStartedAt = 0
    m.vodIgnoreTerminal = false
    m.vodPlaybackState = "PLAYBACK_PLAYING"
    DispatchFreshRendererState(m.video, "paused")
    check_value("Paused progress stays visible without a timer", true, m.osd.visible and m.osdTimer = invalid)
    m.video.state = "playing"
    DispatchFreshRendererState(m.video, "playing")
    timer = m.osdTimer
    check_value("Resuming arms the dismissal timer for the visible OSD", true, timer <> invalid and timer.control = "start")
    if timer <> invalid then HideOSD({sender:timer, GetRoSGNode:RendererNoticeNode})
    check_value("Playing remains active", "playing", m.top.state)
    print "FAILURES=";m.failures
end sub
function MakeResumeTimer() as Object
    return {identity:"resume", IsSameNode:SameRenderer, ObserveField:TrackObserver, observers:{}}
end function
