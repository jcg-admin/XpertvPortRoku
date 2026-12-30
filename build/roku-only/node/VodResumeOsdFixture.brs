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
    if CheckMenuLayer() then CheckForegroundAndSeek()
    print "FAILURES=";m.failures
end sub
function MakeResumeTimer() as Object
    return {identity:"resume", IsSameNode:SameRenderer, ObserveField:TrackObserver, UnobserveField:UntrackResumeTimer, observers:{}}
end function

function SeekIntervalPreference() as Integer
    return m.seekInterval
end function
sub CheckForegroundAndSeek()
    m.menuOpen = false
    m.osdMode = "vod"
    m.vodSeekBackHint = {text:"Retroceder -15 s"}
    m.vodSeekForwardHint = {text:"Adelantar +15 s"}
    m.seekInterval = 30
    ShowOSD()
    check_value("VOD hints reflect current transport interval", true, m.vodSeekBackHint.text = "Retroceder 30 s" and m.vodSeekForwardHint.text = "Adelantar 30 s")
    m.seekInterval = 60
    ShowOSD()
    check_value("Reopened controls reflect changed preference", true, m.vodSeekBackHint.text = "Retroceder 60 s" and m.vodSeekForwardHint.text = "Adelantar 60 s")
    for each mode in ["vod","live"]
        m.osdMode = mode
        m.menuOpen = true
        m.osd.visible = false
        m.liveOsd.visible = false
        m.osdTimer = invalid
        ShowOSD()
        check_value(mode + " menu keeps foreground despite OSD request", true, not m.osd.visible and not m.liveOsd.visible and m.osdTimer = invalid)
    end for
    m.menuOpen = false
    m.osdMode = "vod"
    ShowOSD()
    check_value("Dismissed dialog lets controls appear again", true, m.osd.visible and not m.liveOsd.visible)
end sub
sub UntrackResumeTimer(field as String)
    m.observers.Delete(field)
end sub
