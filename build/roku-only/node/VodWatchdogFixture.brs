function match_proxy(other as Object) as Boolean
    return m.id = other.id
end function
function source_node() as Object
    return m.node
end function
function state_data() as Dynamic
    return m.data
end function
function IsFormatError() as Boolean
    return false
end function
sub CapturePlaybackError()
end sub
function TryNextVodVariant(reason as String) as Boolean
    return false
end function
sub SetVodPlaybackState(state as String)
    m.vodPlaybackState = state
end sub
sub PlayVodUrlAt(index as Integer)
    m.hostStarts.Push(index)
end sub
sub AutoSelectSpanishAudio()
end sub
sub UpdateVodOsdMeta()
end sub
function CurPos() as Integer
    return 0
end function
sub UpdateVodProgress(position as Integer)
end sub
sub RenderPlayerMenu()
    m.lastMenuUiState = m.playbackUiState
end sub
sub ShowOSD()
end sub
sub SubOff()
end sub
sub ApplyScreenFormat()
end sub
sub InitFixture()
    m.osdMode = "vod"
    m.vodPlaybackState = "PLAYBACK_LOADING"
    m.vodIgnoreTerminal = true
    m.vodSourceInstalled = false
    m.vodGen = 11
    m.liveGen = 11
    m.playStartedAt = 0
    m.playingVod = true
    m.video = {id:"active-video",IsSameNode:match_proxy,state:"error",content:{}}
    m.top = {state:"buffering"}
    m.vodUrlIdx = 0
    m.vodUrls = ["https://synthetic.invalid/current.mp4"]
    m.hostStarts = []
    m.preserveSubsOnPlay = false
    m.vodDuration = 0
    m.progressFill = {}
    m.menuOpen = true
    m.audioMenuPlaybackSerial = 4
end sub
function SafeStr(value as Dynamic) as String
    if value = invalid then return ""
    return value.ToStr()
end function
sub StopVodDurTask()
end sub
sub StopTsProxy()
end sub
sub StopPcBridge()
end sub
sub Fire(timer as Dynamic)
    if HasVodWatchdog() and timer <> invalid then OnVodWatchdog({node:timer,GetRoSGNode:source_node})
end sub
sub StartSyntheticVod(format = "mp4" as String)
    m.vodPlaybackState = "PLAYBACK_LOADING"
    m.top.state = "loading"
    m.video.state = "none"
    extension = "mp4"
    if format = "hls" then extension = "m3u8"
    if format = "dash" then extension = "mpd"
    PlayUrl("https://synthetic.invalid/movie." + extension, invalid, false, format)
end sub
sub PublishState(state as String)
    m.video.state = state
    OnVideoState({GetRoSGNode:source_node,node:m.video,GetData:state_data,data:state})
end sub
sub Init()
    m.failures = 0
    InitFixture()
    m.osd = {visible:false}
    m.spinner = {visible:false}
    m.playbackStatus = {visible:false}
    m.vodWatchdogEnabled = true
    StartSyntheticVod()
    timer = m.vodWatchTimer
    check_value("Installed VOD starts a bounded startup timer", true, timer <> invalid)
    PublishState("buffering")
    PublishState("buffering")
    sameTimer = false
    if timer <> invalid then sameTimer = timer.IsSameNode(m.vodWatchTimer)
    check_value("Repeated buffering cannot reset the startup deadline", true, sameTimer)
    Fire(timer)
    check_value("Owned expiration produces one actionable VOD failure", "PLAYBACK_FAILED:error", m.vodPlaybackState + ":" + m.top.state)
    check_value("Timeout closes busy indicator and explains the wait", true, not m.spinner.visible and m.playbackStatus.message = "Tiempo de espera agotado")
    Fire(timer)
    check_value("Elapsed same timer remains retired", true, m.vodWatchTimer = invalid)
    m.video.position = 0
    StartSyntheticVod()
    beforePlaying = m.vodWatchTimer
    m.video.position = 1
    PublishState("playing")
    SendCurrentVodPosition(1)
    SendCurrentVodPosition(2)
    Fire(beforePlaying)
    check_value("Observed advancement cancels startup timeout", true, m.vodWatchTimer = invalid and m.top.state = "playing")
    PublishState("buffering")
    beforePause = m.vodWatchTimer
    PublishState("paused")
    Fire(beforePause)
    check_value("Manual pause cancels buffering timeout", true, m.vodWatchTimer = invalid and m.top.state = "paused")
    StartSyntheticVod()
    old = m.vodWatchTimer
    StartSyntheticVod()
    current = m.vodWatchTimer
    Fire(old)
    isCurrent = not HasVodWatchdog()
    if current <> invalid then isCurrent = current.IsSameNode(m.vodWatchTimer)
    check_value("Superseded source timer cannot fail the new attempt", true, isCurrent and m.top.state = "loading")
    RetireVodSelection()
    Fire(current)
    check_value("Retiring VOD cancels timeout without publishing an error", true, m.vodWatchTimer = invalid and m.top.state = "loading")
    check_value("Timeout never launches a silent alternative request", 0, m.hostStarts.Count())
    if CheckPausedStartup() then CheckPausedStartupDeadline()
    if CheckStartupResume() then CheckOwnedStartupResume()
    if CheckRebuffer() then CheckRebufferDeadline()
    if CheckAlternateCycle() then CheckAlternateProgressBudget()
    if CheckRetainedPosition() then CheckRetainedStartupPosition()
    if CheckPendingSeekBeforePlaying() then CheckRetainedPendingSeek()
    if CheckManualStartupSeek() then CheckManualSeekDuringStartup()
    if CheckNoopRewind() then CheckClampedRewindPreservesResume()
    if CheckRewindNearStart() then CheckRewindToZero()
    if CheckStartRouteRecovery() then CheckAlternateStartupRoute("buffering", 0)
    if CheckMissingPosition() then CheckAlternateStartupRoute("playing", invalid)
    if CheckEstablishedResume() then CheckMissingPositionAfterPause()
    if CheckMatureRecovery() then CheckMatureBufferingRecovery()
    if CheckBufferedPosition() then CheckBufferedRecoveryPosition()
    if CheckMissingRebufferClock() then CheckMissingRebufferPosition()
    if CheckBufferClockCorrection() then CheckCorrectedBufferClock()
    if CheckBufferClockTitleOwner() then CheckCorrectedBufferTitleOwner()
    if CheckRecoveryCaptions() then CheckRecoveryCaptionHandoff()
    if CheckMenuProjection() then CheckMenuAfterPlaying()
    if CheckPlayingWithoutMovement()
        CheckAlternateStartupRoute("playing", 0)
        CheckAlternateStartupRoute("playing", 95)
    end if
    if CheckRebufferRewind() then CheckRebufferRewindDirection()
    if CheckQueuedResumeOrigin() then CheckRetainedPositionBeforeQueuedResume()
    if CheckPositionTitleOwner() then CheckPositionAcrossPendingTitle()
    if CheckPendingRetryPosition() then CheckUnappliedRetryPosition()
    if CheckOwnedRetryDeadline() then CheckExpirationWhileRetryWaits()
    if CheckFirstAdvance() then CheckFirstAdvanceDeadline()
    if CheckSeekBeforeBuffer() then CheckPendingSeekBeforeBuffer()
    print "FAILURES="; m.failures.ToStr()
end sub

sub CheckOwnedStartupResume()
    StartSyntheticVod()
    m.video.position = 0
    m.pendingVodSeek = 30
    seekTimer = m.vodWatchTimer
    PublishState("playing")
    m.video.position = 30
    PublishState("playing")
    check_value("A duplicate playing event at the resume target keeps the startup deadline", true, m.vodWatchTimer <> invalid)
    Fire(seekTimer)
    check_value("A seek-only startup can still expire", "PLAYBACK_FAILED", m.vodPlaybackState)
    StartSyntheticVod()
    m.video.position = 0
    m.pendingVodSeek = 30
    PublishState("playing")
    m.video.position = 30
    OnPosition({GetRoSGNode:source_node,node:m.video,GetData:state_data,data:30})
    m.video.position = 31
    stale = {id:"retired",IsSameNode:match_proxy}
    OnPosition({GetRoSGNode:source_node,node:stale,GetData:state_data,data:31})
    check_value("Landing at the resume target does not publish retry progress", true, m.vodRetryProgress = invalid)
    check_value("A retired renderer cannot acknowledge post-seek movement", true, m.vodWatchTimer <> invalid and m.vodRetryProgress = invalid)
    OnPosition({GetRoSGNode:source_node,node:m.video,GetData:state_data,data:31})
    check_value("Owned forward movement acknowledges startup and records progress", true, m.vodWatchTimer = invalid and m.vodRetryProgress <> invalid and m.vodRetryProgress.position = 31)
end sub

sub CheckPausedStartupDeadline()
    m.pendingVodSeek = 0
    StartSyntheticVod()
    m.video.position = 0
    original = m.vodWatchTimer
    PublishState("paused")
    Fire(original)
    check_value("A paused installation ignores its retired startup timer", true, m.vodWatchTimer = invalid and m.top.state = "paused")
    PublishState("playing")
    resumed = m.vodWatchTimer
    rearmed = false
    if resumed <> invalid then rearmed = resumed.watchKind = "startup" and not resumed.IsSameNode(original)
    check_value("An owned zero-position resume restores the startup deadline", true, rearmed)
    PublishState("playing")
    sameTimer = false
    if resumed <> invalid and m.vodWatchTimer <> invalid then sameTimer = resumed.IsSameNode(m.vodWatchTimer)
    check_value("Repeated playing cannot reset the resumed deadline", true, sameTimer)
    Fire(resumed)
    check_value("The resumed VOD can still time out before any movement", "PLAYBACK_FAILED:error", m.vodPlaybackState + ":" + m.top.state)
    m.video.position = 0
    StartSyntheticVod()
    m.video.position = 34
    PublishState("playing")
    SendCurrentVodPosition(34)
    SendCurrentVodPosition(35)
    PublishState("paused")
    PublishState("playing")
    check_value("Resuming an already-positioned VOD does not start a zero deadline", true, m.vodWatchTimer = invalid and m.top.state = "playing")
end sub

sub SyncVodDurationFromVideo()
end sub
sub FlashAV(message as String)
end sub
function Tern(condition as Boolean, yes as Dynamic, no as Dynamic) as Dynamic
    if condition then return yes
    return no
end function

function BeginSyntheticRebuffer(format = "mp4" as String) as Dynamic
    m.video.position = 0
    StartSyntheticVod(format)
    m.pendingVodSeek = 0
    m.video.position = 29
    PublishState("playing")
    SendCurrentVodPosition(29)
    SendCurrentVodPosition(30)
    PublishState("buffering")
    return m.vodWatchTimer
end function

sub CheckRebufferDeadline()
    original = BeginSyntheticRebuffer()
    PublishState("playing")
    PublishState("buffering")
    PublishState("playing")
    same = m.vodWatchTimer <> invalid and m.vodWatchTimer.IsSameNode(original)
    check_value("Playing and buffering flaps keep the original rebuffer deadline", true, same)
    Fire(original)
    check_value("An unadvanced playing state times out after rebuffer", "vod_timeout_buffering", m.top.lastErrorDetail)

    original = BeginSyntheticRebuffer()
    PublishState("playing")
    m.video.position = 31
    OnPosition({GetRoSGNode:source_node,node:m.video,GetData:state_data,data:31})
    Fire(original)
    check_value("Owned position advance cancels the rebuffer deadline", true, m.vodWatchTimer = invalid and m.vodPlaybackState = "PLAYBACK_PLAYING")

    original = BeginSyntheticRebuffer()
    SeekBy(20)
    m.video.position = 50
    PublishState("playing")
    OnPosition({GetRoSGNode:source_node,node:m.video,GetData:state_data,data:50})
    check_value("Landing at a deliberate seek target is not rebuffer progress", true, m.vodWatchTimer <> invalid and m.vodWatchTimer.IsSameNode(original))
    m.video.position = 51
    OnPosition({GetRoSGNode:source_node,node:m.video,GetData:state_data,data:51})
    Fire(original)
    check_value("Subsequent advance after seek is genuine progress", true, m.vodWatchTimer = invalid and m.vodPlaybackState = "PLAYBACK_PLAYING")

    original = BeginSyntheticRebuffer()
    PublishState("paused")
    Fire(original)
    check_value("Deliberate pause prevents the pending rebuffer timeout", true, m.vodWatchTimer = invalid and m.top.state = "paused")
end sub

sub SendCurrentVodPosition(position as Integer, node = invalid as Dynamic)
    if node = invalid then node = m.video
    m.video.position = position
    OnPosition({GetRoSGNode:source_node, node:node, GetData:state_data, data:position})
end sub
sub CheckAlternateProgressBudget()
    m.video.position = 0
    m.pendingVodSeek = 0
    StartSyntheticVod()
    m.video.position = 5
    m.vodAltProbeClock = {elapsed:7000}
    m.vodAltProbeGeneration = m.vodGen
    PublishState("playing")
    SendCurrentVodPosition(5)
    SendCurrentVodPosition(5)
    check_value("Playing and a duplicate position keep the existing alternate budget", true, m.vodAltProbeClock <> invalid)
    SeekBy(20)
    SendCurrentVodPosition(25)
    check_value("A deliberate seek landing cannot reopen the alternate budget", true, m.vodAltProbeClock <> invalid)
    retired = {id:"retired", IsSameNode:match_proxy}
    SendCurrentVodPosition(26, retired)
    check_value("Retired renderer cannot reopen the alternate budget", true, m.vodAltProbeClock <> invalid)
    SendCurrentVodPosition(26)
    check_value("Owned forward movement closes the completed alternate cycle", true, m.vodAltProbeClock = invalid and m.vodAltProbeGeneration = invalid)

    m.video.position = 0
    StartSyntheticVod()
    m.video.position = 40
    m.vodAltProbeClock = {elapsed:7000}
    m.vodAltProbeGeneration = m.vodGen
    PublishState("playing")
    SendCurrentVodPosition(40)
    m.audioMenuPlaybackSerial = m.audioMenuPlaybackSerial + 1
    SendCurrentVodPosition(41)
    check_value("A position sample from a previous attempt cannot close a new attempt", true, m.vodAltProbeClock <> invalid)
    SendCurrentVodPosition(42)
    check_value("Subsequent valid movement closes the alternate cycle", true, m.vodAltProbeClock = invalid)
end sub

sub CheckRetainedStartupPosition()
    m.pendingVodSeek = 0
    m.video.position = 95
    StartSyntheticVod()
    original = m.vodWatchTimer
    PublishState("playing")
    OnPosition({GetRoSGNode:source_node,node:m.video,GetData:state_data,data:95})
    check_value("Previous source position cannot confirm startup", true, m.vodWatchTimer <> invalid)
    check_value("Retained position is not available for retry seek", true, m.vodRetryProgress = invalid)
    Fire(original)
    check_value("A silent startup with retained position still expires", "PLAYBACK_FAILED", m.vodPlaybackState)
    m.video.position = 95
    StartSyntheticVod()
    PublishState("playing")
    m.video.position = 0
    OnPosition({GetRoSGNode:source_node,node:m.video,GetData:state_data,data:0})
    m.video.position = 1
    OnPosition({GetRoSGNode:source_node,node:m.video,GetData:state_data,data:1})
    check_value("A reset followed by current advance confirms startup", true, m.vodWatchTimer = invalid and m.vodRetryProgress <> invalid and m.vodRetryProgress.position = 1)
end sub

sub CheckRetainedPendingSeek()
    m.pendingVodSeek = 120
    m.video.position = 95
    StartSyntheticVod()
    original = m.vodWatchTimer
    m.video.state = "playing"
    SendCurrentVodPosition(96)
    check_value("A position notice before playing preserves queued resume", true, m.vodWatchTimer <> invalid and m.pendingVodSeek = 120 and m.vodRetryProgress = invalid)
    PublishState("playing")
    SendCurrentVodPosition(120)
    check_value("Landing at resume target keeps the original timer", true, m.vodWatchTimer <> invalid and m.vodWatchTimer.IsSameNode(original))
    SendCurrentVodPosition(121)
    check_value("Advancing beyond the landed resume clears the timer", true, m.vodWatchTimer = invalid and m.vodRetryProgress <> invalid and m.vodRetryProgress.position = 121)
end sub

sub CheckManualSeekDuringStartup()
    m.pendingVodSeek = 0
    m.video.position = 95
    StartSyntheticVod()
    PublishState("playing")
    original = m.vodWatchTimer
    SeekBy(20)
    SendCurrentVodPosition(115)
    check_value("Manual forward seek landing does not establish VOD startup", true, m.vodWatchTimer <> invalid and m.vodWatchTimer.IsSameNode(original) and m.vodRetryProgress = invalid)
    SendCurrentVodPosition(116)
    check_value("Manual forward seek allows post-landing advancement", true, m.vodWatchTimer = invalid and m.vodRetryProgress <> invalid and m.vodRetryProgress.position = 116)
    m.video.position = 95
    StartSyntheticVod()
    PublishState("playing")
    original = m.vodWatchTimer
    SeekBy(-15)
    SendCurrentVodPosition(96)
    SendCurrentVodPosition(97)
    check_value("A rewind cannot use forward notices before reaching its target", true, m.vodWatchTimer <> invalid and m.vodWatchTimer.IsSameNode(original) and m.vodRetryProgress = invalid)
    SendCurrentVodPosition(80)
    check_value("Rewind landing keeps its original startup deadline", true, m.vodWatchTimer <> invalid and m.vodWatchTimer.IsSameNode(original))
    SendCurrentVodPosition(81)
    check_value("Post-landing rewind advancement confirms startup", true, m.vodWatchTimer = invalid and m.vodRetryProgress <> invalid and m.vodRetryProgress.position = 81)
end sub

sub CheckRewindToZero()
    m.pendingVodSeek = 0
    m.video.position = 1
    StartSyntheticVod()
    PublishState("playing")
    original = m.vodWatchTimer
    SeekBy(-15)
    SendCurrentVodPosition(1)
    SendCurrentVodPosition(2)
    check_value("Old forward movement near zero is not rewind landing", true, m.vodWatchTimer <> invalid and m.vodWatchTimer.IsSameNode(original) and m.vodRetryProgress = invalid)
    SendCurrentVodPosition(0)
    check_value("Rewind to zero still needs subsequent advance", true, m.vodWatchTimer <> invalid and m.vodWatchTimer.IsSameNode(original))
    SendCurrentVodPosition(1)
    check_value("Forward position after observed zero confirms startup", true, m.vodWatchTimer = invalid and m.vodRetryProgress <> invalid and m.vodRetryProgress.position = 1)
end sub

sub ProbeVodAlternateRoute(index as Integer)
    m.routeOrders.Push(index)
    m.retiredBeforeRoute = m.video.content = invalid and m.video.control = "stop" and m.vodSourceInstalled = false and m.vodIgnoreTerminal = true
    ' Usa el relevo síncrono de una URL de formato explícito.
    m.video.content = {url:m.vodUrls[index]}
    m.video.control = "play"
end sub

sub CheckAlternateStartupRoute(initialState as String, position as Dynamic)
    m.pendingVodSeek = 0
    m.video.position = position
    m.vodUrls = ["https://synthetic.invalid/current.mp4", "https://synthetic.invalid/next.mp4"]
    m.vodUrlIdx = 0
    m.routeOrders = []
    m.retiredBeforeRoute = false
    m.playingVod = true
    StartSyntheticVod()
    timeout = m.vodWatchTimer
    PublishState(initialState)
    Fire(timeout)
    check_value("Startup timeout advances to the next route of the same variant", true, m.routeOrders.Count() = 1 and m.routeOrders[0] = 1)
    check_value("The old renderer is stopped before alternative handoff", true, m.retiredBeforeRoute)
    kept = false
    if m.video.content <> invalid then kept = m.video.content.url = m.vodUrls[1] and m.video.control = "play"
    check_value("The synchronous successor is not stopped by the old timer", true, kept)
    Fire(timeout)
    check_value("Retired startup timer cannot request a second route", true, m.routeOrders.Count() = 1)
end sub

sub CheckMissingPositionAfterPause()
    m.pendingVodSeek = 0
    m.video.position = 0
    StartSyntheticVod()
    m.video.position = 8
    PublishState("playing")
    SendCurrentVodPosition(9)
    check_value("Confirm owned playback before manual pause", true, m.vodWatchTimer = invalid and m.vodRetryProgress <> invalid and m.vodRetryProgress.position = 9)
    PublishState("paused")
    m.video.position = invalid
    PublishState("playing")
    resumed = m.vodWatchTimer
    if resumed <> invalid then Fire(resumed)
    check_value("Missing position after established resume is not startup failure", true, m.vodPlaybackState = "PLAYBACK_PLAYING" and m.vodWatchTimer = invalid)
end sub

sub CheckMenuAfterPlaying()
    m.pendingVodSeek = 0
    m.video.position = 0
    StartSyntheticVod()
    m.lastMenuUiState = invalid
    m.video.position = 1
    PublishState("playing")
    check_value("Open menu receives the playing projection on its first redraw", "playing", m.lastMenuUiState)
end sub

sub CheckClampedRewindPreservesResume()
    m.video.position = 0
    StartSyntheticVod()
    resume = {generation:m.vodGen, attempt:m.audioMenuPlaybackSerial, position:42}
    m.vodRetrySeek = resume
    m.video.seek = -1
    SeekBy(-15)
    check_value("Rewind on the zero boundary preserves the pending resume", true, m.vodRetrySeek <> invalid and m.vodRetrySeek.position = 42 and m.vodRetrySeek.attempt = resume.attempt)
    check_value("Rewind on the zero boundary does not write Video.seek", -1, m.video.seek)
end sub

sub CheckRebufferRewindDirection()
    m.video.position = 0
    StartSyntheticVod()
    m.video.position = 1
    PublishState("playing")
    PublishState("buffering")
    owned = m.vodWatchTimer
    SeekBy(-15)
    PublishState("playing")
    SendCurrentVodPosition(1)
    SendCurrentVodPosition(2)
    check_value("Forward notices before rewind landing cannot cancel the rebuffer watchdog", true, m.vodWatchTimer <> invalid and m.vodWatchTimer.IsSameNode(owned))
    SendCurrentVodPosition(0)
    SendCurrentVodPosition(1)
    check_value("Actual landing and subsequent advance still clear the watchdog", invalid, m.vodWatchTimer)
end sub

sub CheckRetainedPositionBeforeQueuedResume()
    m.video.position = 31
    StartSyntheticVod()
    m.pendingVodSeek = 30
    original = m.vodWatchTimer
    PublishState("playing")
    check_value("Queued quality resume issues the intended seek", 30, m.video.seek)
    SendCurrentVodPosition(31)
    SendCurrentVodPosition(32)
    check_value("Retained forward notices do not acknowledge a queued backward resume", true, m.vodWatchTimer <> invalid and m.vodWatchTimer.IsSameNode(original))
    SendCurrentVodPosition(30)
    SendCurrentVodPosition(31)
    check_value("Movement after reaching the queued resume clears the owned deadline", invalid, m.vodWatchTimer)
end sub

sub CheckPositionAcrossPendingTitle()
    m.top.vodContentId = "episode-a"
    m.top.vodSeriesContentId = "series-a"
    StartSyntheticVod()
    m.video.position = 0
    PublishState("playing")
    m.rendererVodTitle = "episode-a"
    m.rendererVodSeries = "series-a"
    m.top.vodContentId = "episode-b"
    SendCurrentVodPosition(42)
    check_value("A position notice for the old renderer cannot seed another episode", true, m.vodRetryProgress = invalid)
    m.top.vodContentId = "episode-a"
    SendCurrentVodPosition(43)
    check_value("Position progress still belongs to the matching episode", true, m.vodRetryProgress <> invalid and m.vodRetryProgress.contentId = "episode-a" and m.vodRetryProgress.position = 43)
end sub

sub CheckUnappliedRetryPosition()
    m.video.position = 0
    m.video.duration = 90
    m.pendingVodSeek = 0
    m.vodRetrySeek = {generation:m.vodGen, position:42}
    StartSyntheticVod()
    PublishState("playing")
    SendCurrentVodPosition(12)
    check_value("Retained duration cannot turn an unapplied retry position into progress", true, m.vodRetrySeek <> invalid and m.vodRetryProgress = invalid)
    m.video.duration = 100
    SendCurrentVodPosition(13)
    check_value("New duration releases exactly the original requested retry seek", true, m.vodRetrySeek = invalid and m.video.seek = 42 and m.vodStartupSeekAnchor = 42)
    SendCurrentVodPosition(42)
    SendCurrentVodPosition(43)
    check_value("Post-landing advancement alone supplies current retry progress", true, m.vodRetryProgress <> invalid and m.vodRetryProgress.position = 43)
end sub

sub CheckExpirationWhileRetryWaits()
    for each scenario in ["recover", "exhausted", "stale"]
        m.video.position = 0
        m.video.duration = 90
        m.pendingVodSeek = 0
        m.vodUrls = ["https://synthetic.invalid/current.mp4"]
        if scenario = "recover" then m.vodUrls.Push("https://synthetic.invalid/next.mp4")
        m.vodUrlIdx = 0
        m.routeOrders = []
        m.playingVod = true
        m.vodRetrySeek = {generation:m.vodGen, position:42}
        StartSyntheticVod()
        timer = m.vodWatchTimer
        if scenario = "stale" then m.vodRetrySeek.attempt = m.audioMenuPlaybackSerial - 1
        m.video.position = 12
        PublishState("playing")
        if scenario = "stale"
            SendCurrentVodPosition(12)
            SendCurrentVodPosition(13)
        end if
        Fire(timer)
        if scenario = "recover"
            check_value("Pending owned retry at expiration still advances to the alternate route", true, m.routeOrders.Count() = 1 and m.routeOrders[0] = 1)
        else if scenario = "exhausted"
            check_value("Pending owned retry with no alternate reports startup timeout", true, m.vodPlaybackState = "PLAYBACK_FAILED" and m.top.lastErrorDetail = "vod_timeout_startup")
        else
            check_value("A stale retry ticket cannot expire the current playing renderer", true, m.vodPlaybackState = "PLAYBACK_PLAYING" and m.routeOrders.Count() = 0 and m.video.content <> invalid)
        end if
    end for
end sub

sub CheckMatureBufferingRecovery()
    m.top.vodContentId = "movie"
    m.top.vodSeriesContentId = ""
    m.vodUrls = ["https://synthetic.invalid/current.mp4", "https://synthetic.invalid/next.mp4"]
    m.vodUrlIdx = 0
    m.routeOrders = []
    m.retiredBeforeRoute = false
    timer = BeginSyntheticRebuffer()
    m.vodRetryProgress = {contentId:"movie", seriesId:"", generation:m.vodGen, attempt:m.audioMenuPlaybackSerial, position:29}
    Fire(timer)
    check_value("Mature buffering advances one explicit direct route", true, m.routeOrders.Count() = 1 and m.routeOrders[0] = 1)
    check_value("Mature recovery retires old renderer before installing successor", true, m.retiredBeforeRoute)
    check_value("Mature recovery queues confirmed owned position, not raw Video position", true, m.vodRetrySeek <> invalid and m.vodRetrySeek.position = 29 and m.vodRetrySeek.generation = m.vodGen and m.vodRetrySeek.attempt = invalid)
    Fire(timer)
    check_value("Late mature timer cannot spend another route", true, m.routeOrders.Count() <= 1)
    ' Invalid owner must never recover.
    m.vodGen = m.vodGen + 1
    m.vodRetrySeek = invalid
    m.routeOrders = []
    timer = BeginSyntheticRebuffer()
    m.vodRetryProgress = {contentId:"other", seriesId:"", generation:m.vodGen, attempt:m.audioMenuPlaybackSerial, position:29}
    Fire(timer)
    check_value("Mature snapshot from another title cannot seed retry", true, m.routeOrders.Count() = 0 and m.vodPlaybackState = "PLAYBACK_FAILED")
    m.routeOrders = []
    timer = BeginSyntheticRebuffer()
    m.vodRetryProgress = {contentId:"movie", seriesId:"", generation:m.vodGen, attempt:m.audioMenuPlaybackSerial, position:29}
    m.vodRebufferSeekTarget = 60
    Fire(timer)
    check_value("Pending manual seek is never replaced by automatic mature retry", true, m.routeOrders.Count() = 0 and m.vodPlaybackState = "PLAYBACK_FAILED")
    m.routeOrders = []
    timer = BeginSyntheticRebuffer()
    m.vodRetryProgress = {contentId:"movie", seriesId:"", generation:m.vodGen, attempt:m.audioMenuPlaybackSerial, position:29}
    m.vodMatureRecoveryGeneration = m.vodGen
    Fire(timer)
    check_value("Mature retry remains bounded to one per selection", true, m.routeOrders.Count() = 0 and m.vodPlaybackState = "PLAYBACK_FAILED")
end sub

function BeginBufferedRecoveryPosition(format = "mp4" as String) as Dynamic
    m.vodGen++
    m.top.vodContentId="movie"
    m.top.vodSeriesContentId=""
    m.vodUrls=["https://synthetic.invalid/current.mp4","https://synthetic.invalid/next.mp4"]
    m.vodUrlIdx=0
    m.routeOrders=[]
    m.vodRetrySeek=invalid
    original=BeginSyntheticRebuffer(format)
    m.rendererVodTitle="movie"
    m.rendererVodSeries=""
    m.vodRetryProgress={contentId:"movie",seriesId:"",generation:m.vodGen,attempt:m.audioMenuPlaybackSerial,position:29}
    return original
end function

sub CheckBufferedRecoveryPosition()
    timer=BeginBufferedRecoveryPosition()
    SendCurrentVodPosition(90)
    check_value("Buffered position does not overwrite confirmed retry snapshot",29,m.vodRetryProgress.position)
    PublishState("playing")
    SendCurrentVodPosition(90)
    check_value("Same buffered position after playing does not retire original deadline",true,m.vodWatchTimer<>invalid and m.vodWatchTimer.IsSameNode(timer))
    check_value("Playing replay of buffered position cannot seed recovery",29,m.vodRetryProgress.position)
    Fire(timer)
    check_value("Mature timeout retries only the last confirmed position",true,m.routeOrders.Count()=1 and m.vodRetrySeek<>invalid and m.vodRetrySeek.position=29)
    Fire(timer)
    check_value("Retired deadline cannot spend a second route",true,m.routeOrders.Count()<=1)
    timer=BeginBufferedRecoveryPosition()
    SendCurrentVodPosition(90)
    PublishState("playing")
    SendCurrentVodPosition(90)
    SendCurrentVodPosition(91)
    check_value("Only new playing advancement retires deadline and confirms retry position",true,m.vodWatchTimer=invalid and m.vodRetryProgress.position=91)
    Fire(timer)
    check_value("Recovered playing does not dispatch a replacement",0,m.routeOrders.Count())
    timer=BeginBufferedRecoveryPosition()
    PublishState("paused")
    SendCurrentVodPosition(99)
    check_value("Paused position does not replace confirmed recovery point",29,m.vodRetryProgress.position)
    Fire(timer)
    check_value("Intentional pause retires the old watchdog",true,m.vodWatchTimer=invalid and m.routeOrders.Count()=0)
end sub

sub CheckFirstAdvanceDeadline()
    m.video.position = 0
    m.pendingVodSeek = 0
    StartSyntheticVod()
    owned = m.vodWatchTimer
    PublishState("playing")
    m.video.position = 0.1
    OnPosition({GetRoSGNode:source_node,node:m.video,GetData:state_data,data:0.1})
    SendCurrentVodPosition(1)
    SendCurrentVodPosition(1)
    check_value("One positive position and duplicate do not confirm sustained advance", true, m.vodWatchTimer <> invalid and m.vodWatchTimer.IsSameNode(owned) and m.vodRetryProgress = invalid)
    Fire(owned)
    check_value("Startup that stalls after the first second expires", "PLAYBACK_FAILED", m.vodPlaybackState)
    m.video.position = 0
    StartSyntheticVod()
    owned = m.vodWatchTimer
    PublishState("playing")
    SendCurrentVodPosition(1)
    SendCurrentVodPosition(2)
    check_value("Two advancing owned positions confirm retry progress", true, m.vodRetryProgress <> invalid and m.vodRetryProgress.position = 2)
    Fire(owned)
    check_value("A retired deadline cannot interrupt confirmed playback", true, m.vodWatchTimer = invalid and m.vodPlaybackState = "PLAYBACK_PLAYING")
    m.video.position = 0
    StartSyntheticVod()
    PublishState("playing")
    SendCurrentVodPosition(1)
    PublishState("paused")
    check_value("Pause retires the deadline even before confirmation", invalid, m.vodWatchTimer)
    PublishState("playing")
    check_value("Positive but unconfirmed position cannot suppress resume deadline", true, m.vodWatchTimer <> invalid and m.vodWatchTimer.watchKind = "startup")
    SendCurrentVodPosition(2)
    check_value("Actual advance after resume retires its own deadline", true, m.vodWatchTimer = invalid and m.vodRetryProgress <> invalid and m.vodRetryProgress.position = 2)
end sub

sub CheckMissingRebufferPosition()
    ignored = BeginBufferedRecoveryPosition()
    RetireVodWatchdog()
    m.video.position = invalid
    PublishState("buffering")
    timer = m.vodWatchTimer
    check_value("Unknown buffering clock still arms an owned deadline", true,timer <> invalid and m.vodRebufferPosition = invalid)
    PublishState("playing")
    SendCurrentVodPosition(30)
    SendCurrentVodPosition(30)
    check_value("First return sample and duplicate retain the recovery deadline", true,m.vodWatchTimer <> invalid and m.vodWatchTimer.IsSameNode(timer))
    check_value("Unconfirmed return sample preserves last proven position",29,m.vodRetryProgress.position)
    SendCurrentVodPosition(31)
    check_value("Subsequent playing advance resolves unknown buffering clock", true,m.vodWatchTimer = invalid and m.vodRetryProgress.position = 31)
    Fire(timer)
    check_value("Resolved recovery cannot redirect the renderer", 0,m.routeOrders.Count())
end sub

sub CheckRecoveryCaptionHandoff()
    timer = BeginBufferedRecoveryPosition()
    m.vodVariants = [{codec:"H.264/AVC"}]
    m.vodSubs = [{url:"https://synthetic.invalid/caption.srt",lang:"spa"}]
    m.subLangIdx = 0
    m.preserveSubsOnPlay = false
    Fire(timer)
    check_value("Mature recovery chooses one alternate route",1,m.routeOrders.Count())
    PlayUrl("https://synthetic.invalid/next.mp4",invalid,false,"mp4")
    check_value("Same title automatic route retains selected SRT",0,m.subLangIdx)
    m.vodRetrySeek = {generation:m.vodGen,position:29}
    m.subLangIdx = 0
    m.vodSubs = [{url:{malformed:true}}]
    PlayUrl("https://synthetic.invalid/next.mp4",invalid,false,"mp4")
    check_value("Invalid subtitle resource cannot survive a route handoff",-1,m.subLangIdx)
    m.vodSubs = [{url:"https://synthetic.invalid/caption.srt",lang:"spa"}]
    m.vodRetrySeek = {generation:m.vodGen - 1,position:29}
    m.subLangIdx = 0
    PlayUrl("https://synthetic.invalid/next.mp4",invalid,false,"mp4")
    check_value("Retired retry ticket cannot preserve captions",-1,m.subLangIdx)
    m.top.vodContentId = "other"
    m.vodRetrySeek = {generation:m.vodGen,position:29}
    m.subLangIdx = 0
    PlayUrl("https://synthetic.invalid/other.mp4",invalid,false,"mp4")
    check_value("Another title cannot inherit prior SRT selection",-1,m.subLangIdx)
end sub

sub CheckCorrectedBufferClock()
    for each format in ["hls", "dash"]
        timer = BeginBufferedRecoveryPosition(format)
        SendCurrentVodPosition(90)
        PublishState("playing")
        SendCurrentVodPosition(30)
        SendCurrentVodPosition(30)
        check_value(format + " corrected first clock and duplicate retain deadline", true, m.vodWatchTimer <> invalid and m.vodWatchTimer.IsSameNode(timer) and m.vodRetryProgress.position = 29)
        retired = {id:"retired-video", IsSameNode:match_proxy}
        SendCurrentVodPosition(31, retired)
        check_value(format + " retired renderer cannot confirm correction", true, m.vodWatchTimer <> invalid and m.vodWatchTimer.IsSameNode(timer) and m.vodRetryProgress.position = 29)
        SendCurrentVodPosition(31)
        resolved = m.vodWatchTimer = invalid and m.vodRetryProgress.position = 31
        check_value(format + " observed advance below speculative buffering clock resolves deadline", true, resolved)
        ' Un retroceso por debajo del punto acreditado no permite declarar recuperación.
        timer = BeginBufferedRecoveryPosition(format)
        SendCurrentVodPosition(90)
        PublishState("playing")
        SendCurrentVodPosition(10)
        SendCurrentVodPosition(11)
        check_value(format + " unverified rewind retains prior progress and deadline", true, m.vodWatchTimer <> invalid and m.vodWatchTimer.IsSameNode(timer) and m.vodRetryProgress.position = 29)
        timer = BeginBufferedRecoveryPosition(format)
        m.vodRetryProgress.attempt = m.audioMenuPlaybackSerial - 1
        SendCurrentVodPosition(90)
        PublishState("playing")
        SendCurrentVodPosition(30)
        SendCurrentVodPosition(31)
        check_value(format + " retired attempt cannot authorize reanchor", true, m.vodWatchTimer <> invalid and m.vodWatchTimer.IsSameNode(timer) and m.vodRebufferPosition = 90)
    end for
end sub

sub CheckCorrectedBufferTitleOwner()
    for each format in ["hls", "dash"]
        for each mismatch in ["title", "series", "unknown"]
            timer = BeginBufferedRecoveryPosition(format)
            if mismatch = "title" then m.rendererVodTitle = "other"
            if mismatch = "series" then m.rendererVodSeries = "other-series"
            if mismatch = "unknown" then m.rendererVodTitle = invalid
            SendCurrentVodPosition(90)
            PublishState("playing")
            SendCurrentVodPosition(30)
            SendCurrentVodPosition(31)
            check_value(format + " contradictory " + mismatch + " owner cannot retire buffering deadline", true, m.vodWatchTimer <> invalid and m.vodWatchTimer.IsSameNode(timer) and m.vodRebufferPosition = 90)
        end for
        timer = BeginBufferedRecoveryPosition(format)
        ' Una película puede no declarar serie, tanto en el campo como en el nodo.
        m.top.vodSeriesContentId = invalid
        m.rendererVodSeries = invalid
        SendCurrentVodPosition(90)
        PublishState("playing")
        SendCurrentVodPosition(30)
        SendCurrentVodPosition(31)
        check_value(format + " movie without series still confirms a corrected clock", true, m.vodWatchTimer = invalid and m.vodRetryProgress.position = 31)
        timer = BeginBufferedRecoveryPosition(format)
        m.top.vodContentId = "chapter" : m.rendererVodTitle = "chapter"
        m.top.vodSeriesContentId = "series" : m.rendererVodSeries = "series"
        m.vodRetryProgress.contentId = "chapter" : m.vodRetryProgress.seriesId = "series"
        SendCurrentVodPosition(90)
        PublishState("playing")
        SendCurrentVodPosition(30)
        SendCurrentVodPosition(31)
        check_value(format + " matching chapter and parent still confirm a corrected clock", true, m.vodWatchTimer = invalid and m.vodRetryProgress.position = 31 and m.vodRetryProgress.seriesId = "series")
    end for
end sub

sub BeginSeekBeforeBuffer()
    m.video.position = 0
    StartSyntheticVod()
    m.pendingVodSeek = 0
    m.video.position = 29
    PublishState("playing")
    SendCurrentVodPosition(29)
    SendCurrentVodPosition(30)
end sub

sub CheckPendingSeekBeforeBuffer()
    BeginSeekBeforeBuffer()
    SeekBy(-15)
    PublishState("buffering")
    timer = m.vodWatchTimer
    check_value("Rebuffer after seek retains origin and requested rewind", true, m.vodRebufferSeekTarget = 15 and m.vodRebufferPosition = 30)
    PublishState("playing")
    SendCurrentVodPosition(15)
    check_value("Rewind landing alone preserves bounded timer", true, m.vodWatchTimer <> invalid and timer.IsSameNode(m.vodWatchTimer))
    SendCurrentVodPosition(16)
    Fire(timer)
    check_value("Observed rewind advance avoids premature terminal error", true, m.vodWatchTimer = invalid and m.top.state = "playing")

    BeginSeekBeforeBuffer()
    SeekBy(15)
    PublishState("buffering")
    timer = m.vodWatchTimer
    PublishState("playing")
    SendCurrentVodPosition(45)
    check_value("Forward landing alone cannot retire rebuffer deadline", true, m.vodWatchTimer <> invalid and timer.IsSameNode(m.vodWatchTimer))
    SendCurrentVodPosition(46)
    Fire(timer)
    check_value("Forward advance retires original deadline", true, m.vodWatchTimer = invalid and m.top.state = "playing")

    BeginSeekBeforeBuffer()
    SeekBy(-15)
    PublishState("buffering")
    timer = m.vodWatchTimer
    PublishState("paused")
    Fire(timer)
    check_value("Confirmed pause retires pending seek buffering timer", true, m.vodWatchTimer = invalid and m.top.state = "paused")

    BeginSeekBeforeBuffer()
    SeekBy(-15)
    m.vodManualSeek.attempt = m.audioMenuPlaybackSerial - 1
    PublishState("buffering")
    check_value("Other attempt cannot bind its seek to current buffer", true, m.vodRebufferSeekTarget = invalid)
    timer = m.vodWatchTimer
    Fire(timer)
    check_value("Unadvanced current buffer still has terminal timeout", "vod_timeout_buffering", m.top.lastErrorDetail)

    BeginSeekBeforeBuffer()
    SeekBy(15)
    SeekBy(-15)
    PublishState("buffering")
    timer = m.vodWatchTimer
    check_value("Opposite shortcuts return to origin under same buffer deadline", true, m.vodRebufferSeekTarget = 30 and m.vodRebufferPosition = 30)
    PublishState("playing")
    SendCurrentVodPosition(30)
    check_value("Origin landing remains only a sample", true, m.vodWatchTimer <> invalid and timer.IsSameNode(m.vodWatchTimer))
    check_value("Exact returned origin consumes manual seek without confirming progress", true, m.vodManualSeek = invalid and m.vodPostSeekSample <> invalid and m.vodPostSeekSample.position = 30)
    SendCurrentVodPosition(33)
    check_value("Advancing from cancelled seek origin retires buffer deadline", true, m.vodWatchTimer = invalid)
    Fire(timer)
    check_value("Old timer cannot fail current advancing playback", "playing", m.top.state)

    BeginSeekBeforeBuffer()
    SeekBy(15)
    SeekBy(-15)
    PublishState("buffering")
    timer = m.vodWatchTimer
    PublishState("playing")
    SendCurrentVodPosition(30)
    SendCurrentVodPosition(30)
    Fire(timer)
    check_value("Cancelled seek with no subsequent advance still times out", "vod_timeout_buffering", m.top.lastErrorDetail)
end sub
