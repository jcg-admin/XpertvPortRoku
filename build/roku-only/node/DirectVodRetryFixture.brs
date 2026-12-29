sub StopVodDurTask()
end sub
sub Main()
    m.failures = 0
    SetupRenderer("error")
    original = m.video
    m.playStartedAt = 0
    m.osd = {visible:false}
    m.vodPlaybackState = "PLAYBACK_LOADING"
    m.vodSourceInstalled = true
    m.vodIgnoreTerminal = false
    m.playingVod = true
    m.vodVariantIdx = 0
    m.vodUrlIdx = 0
    m.vodUrls = ["synthetic-original", "synthetic-alternate"]
    m.vodHeaders = {testContext:"default"}
    m.vodUrlHeaders = [{testContext:"original"}, {testContext:"alternate"}]
    sourceError = CaptureRendererState(original, "error")
    OnVideoState(sourceError)
    check_value("Owned error advances to the direct alternate index", 1, m.vodUrlIdx)
    check_value("Fallback preserves the alternate route and matching context", true, m.vodDirectUrl = "synthetic-alternate" and m.vodDirectHeaders.testContext = "alternate")
    check_value("Alternate launch installs a distinct renderer for the same title", true, m.video.identity = "replacement" and m.rendererVodTitle = "title-a" and m.rendererVodSeries = "series-a")
    check_value("Replacement owns playback and the old renderer is stopped", true, m.video.content.url = "synthetic-alternate" and m.video.content.streamformat = "mp4" and m.video.control = "play" and original.control = "stop" and original.content = invalid)
    check_value("Actual launch writes play once and arms one watchdog", true, m.playWrites = 1 and m.watchdogs = 1 and m.vodSourceInstalled)
    OnVideoState(sourceError)
    check_value("Delayed old error does not relaunch or exhaust replacement", true, m.playWrites = 1 and m.vodUrlIdx = 1 and m.video.identity = "replacement")
    m.video.state = "buffering"
    m.vodDuration = 100
    m.vodVariants = [{format:"ts"}]
    m.vodUrls = ["https://fixture.invalid/live.m3u8?segment=part.ts","https://fixture.invalid/movie.ts"]
    m.vodUrlHeaders = [{testContext:"manifest"}]
    m.vodHeaders = invalid
    PlayVodUrlAt(0)
    check_value("A manifest with a TS token in its query is delivered as HLS", true, m.video.content.streamformat = "hls" and m.video.content.url = m.vodUrls[0] and m.vodDirectHeaders.testContext = "manifest" and not m.tsSelectable)
    PlayVodUrlAt(1)
    check_value("An explicit HTTPS TS route goes to Video directly without an inherited map", true, m.video.content.streamformat = "ts" and m.video.content.url = m.vodUrls[1] and m.vodDirectHeaders = invalid and m.tsProxyTask = invalid and m.playingBridge <> true and m.video.control = "play")
    CheckAlternateNativeRoute("https://fixture.invalid/movie.ts", "ts")
    CheckAlternateNativeRoute("https://fixture.invalid/list.m3u8", "hls")
    if CheckLiveDashRecovery() then CheckExplicitLiveDashAlternate()
    if CheckProbeDenial() then CheckOwnedProbeDenials()
    if CheckOpaqueAlternateProbe() then CheckOpaqueFallback()
    if CheckCrossVariantProbe() then CheckCrossVariantDeadline()
    if CheckAlternateProbeDeadline() then CheckSilentAlternateDeadline()
    if CheckInitialProbeDeadline() then CheckSilentInitialProbe()
    if CheckInitialProbeStart() then CheckInitialProbeStartupFailure()
    if CheckExhaustedFormat() then CheckFormatAfterLastRoute()
    if CheckProbeFormatReason() then CheckFormatAfterUnconfirmedRoute()
    if CheckFallbackFormatOwner() then CheckAutomaticFallbackFormatOwner()
    print "FAILURES="; m.failures.ToStr()
end sub

sub CheckAlternateNativeRoute(alternateUrl as String, expectedFormat as String)
    SetupRenderer("error")
    firstRoute = "https://fixture.invalid/observed"
    m.vodGen = 8
    m.vodProbeAttempt = 4
    m.vodPlaybackState = "PLAYBACK_LOADING"
    m.vodSourceInstalled = true
    m.vodIgnoreTerminal = false
    m.playingVod = true
    m.vodVariantIdx = 0
    m.vodVariants = [{format:"ts"}]
    m.vodUrlIdx = 0
    m.vodUrls = [firstRoute, alternateUrl]
    m.vodHeaders = invalid
    m.vodUrlHeaders = [{testContext:"previous"}]
    m.vodDuration = 100
    m.vodObservedRouteFormat = {generation:8, attempt:4, variant:0, index:0, url:firstRoute, format:"hls"}
    OnVideoState(CaptureRendererState(m.video, "error"))
    check_value("Alternate uses its own format or plan, not prior MIME: " + expectedFormat, true, m.vodUrlIdx = 1 and m.video.content.url = alternateUrl and m.video.content.streamformat = expectedFormat and m.vodDirectHeaders = invalid and m.playWrites = 1 and m.tsProxyTask = invalid and m.playingBridge <> true)
end sub


function FixtureElapsed() as Integer
    return GetGlobalAA().elapsed
end function
function FixtureAlternateClock() as Object
    return {TotalMilliseconds:FixtureElapsed}
end function
function FixtureTrackProbe(field as String, callback as String) as Boolean
    return field = "okUrl" and callback = "OnVodHostPicked" and GetGlobalAA().rejectProbeObservation <> true
end function
function FixtureSameProbe(other as Object) as Boolean
    return m.serial = other.serial
end function
function FixtureAlternateProbe() as Object
    g = GetGlobalAA()
    if g.rejectProbeCreation = true then return invalid
    g.probeCreates++
    probe = {serial:g.probeCreates, ObserveField:FixtureTrackProbe, UnobserveField:FixtureUntrackProbe, IsSameNode:FixtureSameProbe}
    g.lastFixtureAlternateProbe = probe
    return probe
end function
sub FixtureUntrackProbe(field as String)
    if field = "okUrl" then m.unobserved = true
end sub
function ProbeNotice(probe as Object, value as String) as Object
    return {sender:probe,value:value,GetRoSGNode:RendererNoticeNode,GetData:RendererNoticeData}
end function
sub SetupOpaqueFallback()
    SetupRenderer("error")
    m.vodGen = 15
    m.vodProbeAttempt = 2
    m.vodPlaybackState = "PLAYBACK_LOADING"
    m.vodSourceInstalled = true
    m.vodIgnoreTerminal = false
    m.playingVod = true
    m.vodUrlIdx = 0
    m.vodVariantIdx = 0
    m.vodVariants = [{format:"ts"}]
    m.vodUrls = ["https://fixture.invalid/failed", "https://fixture.invalid/opaque", "https://fixture.invalid/other"]
    m.vodHeaders = invalid
    m.vodUrlHeaders = [{testContext:"retired"}, {testContext:"alternate"}]
    m.vodDuration = 100
    m.vodAltProbeClock = invalid
    m.probeTask = invalid
    m.vodProbeAlternateIndex = invalid
    g = GetGlobalAA()
    g.probeCreates = 0
    g.elapsed = 0
end sub
sub CheckOpaqueFallback()
    SetupOpaqueFallback()
    retiredError = CaptureRendererState(m.video, "error")
    OnVideoState(retiredError)
    check_value("An owned terminal error probes an opaque alternate before opening Video", true, m.playWrites = 0 and m.probeTask <> invalid)
    if not HasOpaqueAlternateProbe() then return
    probe = m.probeTask
    check_value("The first alternate uses only its admitted URL and headers", true, probe.urls.Count() = 1 and probe.urls[0] = m.vodUrls[1] and probe.headers.testContext = "alternate" and probe.budgetMs = 6000)
    GetGlobalAA().elapsed = 500
    OnVideoState(retiredError)
    check_value("A duplicate old renderer error cannot replace the pending probe or restart its clock", true, probe.IsSameNode(m.probeTask) and GetGlobalAA().probeCreates = 1 and m.vodAltProbeClock.TotalMilliseconds() = 500 and m.vodUrlIdx = 1)
    probe.selectedIndex = 0
    probe.observedFormat = "hls"
    OnVodHostPicked(ProbeNotice(probe, m.vodUrls[1]))
    check_value("Observed alternate HLS reaches Video without inheriting the plan", true, m.playWrites = 1 and m.vodUrlIdx = 1 and m.video.content.streamformat = "hls")
    OnVodHostPicked(ProbeNotice(probe, m.vodUrls[1]))
    check_value("The retired alternate probe cannot replay its response", 1, m.playWrites)
    m.video.state = "error"
    GetGlobalAA().elapsed = 4500
    OnVideoState(CaptureRendererState(m.video, "error"))
    probe = m.probeTask
    check_value("A later opaque alternate gets only the remaining budget and no old headers", true, probe.budgetMs = 1500 and probe.urls[0] = m.vodUrls[2] and probe.headers = invalid)
    GetGlobalAA().elapsed = 6000
    probe.selectedIndex = 0
    probe.observedFormat = "mp4"
    OnVodHostPicked(ProbeNotice(probe, m.vodUrls[2]))
    check_value("A response at the shared deadline cannot open another Video source", true, m.playWrites = 1 and m.probeTask = invalid and m.vodPlaybackState = "PLAYBACK_FAILED")
    SetupOpaqueFallback()
    OnVideoState(CaptureRendererState(m.video, "error"))
    denied = m.probeTask
    denied.sourceOutcome = "access_denied"
    OnVodHostPicked(ProbeNotice(denied, ""))
    check_value("Access denied cannot start Video or probe a later alternate", true, m.playWrites = 0 and GetGlobalAA().probeCreates = 1 and m.probeTask = invalid and m.vodPlaybackState = "PLAYBACK_FAILED")
    SetupOpaqueFallback()
    m.vodUrls[2] = "https://fixture.invalid/fallback.m3u8"
    OnVideoState(CaptureRendererState(m.video, "error"))
    missing = m.probeTask
    missing.selectedIndex = 0
    missing.observedFormat = ""
    OnVodHostPicked(ProbeNotice(missing, m.vodUrls[1]))
    check_value("Without MIME the opaque route is skipped for a known path", true, m.playWrites = 1 and m.vodUrlIdx = 2 and m.video.content.streamformat = "hls")
    check_value("A known extension does not allocate another alternate probe", 1, GetGlobalAA().probeCreates)
end sub

function FixtureFallbackTimer() as Object
    g = GetGlobalAA()
    if g.fallbackTimerSerial = invalid then g.fallbackTimerSerial = 20
    g.fallbackTimerSerial++
    return {serial:g.fallbackTimerSerial, ObserveField:TrackFallbackTimer, UnobserveField:IgnoreFallbackTimer, IsSameNode:FixtureSameProbe}
end function
function TrackFallbackTimer(field as String, callback as String) as Boolean
    return field = "fire" and callback = "OnVodFallbackTimer"
end function
sub IgnoreFallbackTimer(field as String)
end sub
sub StopPcBridge()
end sub
sub TryStartVodViaBridge(variant as Object)
    m.fixtureBridgeCalled = true
end sub
function PcBridge_LoadHost() as String
    return ""
end function

sub CheckCrossVariantDeadline()
    SetupOpaqueFallback()
    first = "https://fixture.invalid/failed"
    opaque = "https://fixture.invalid/opaque"
    m.hardwareInfo = {avc:true,hevc:false}
    m.vodUrls = [first, opaque]
    m.vodVariants = [
        {codec:"H.264/AVC", format:"ts", urls:[first, opaque], duration:100},
        {codec:"H.264/AVC", format:"ts", urls:["https://fixture.invalid/variant-two"], urlHeaders:[{testContext:"variant-two"}], duration:100},
        {codec:"H.264/AVC", format:"ts", urls:["https://fixture.invalid/variant-three"], duration:100},
        {codec:"H.264/AVC", format:"ts", urls:["https://fixture.invalid/variant-four.m3u8"], urlHeaders:[{testContext:"variant-four"}], duration:100}
    ]
    OnVideoState(CaptureRendererState(m.video, "error"))
    probe = m.probeTask
    GetGlobalAA().elapsed = 4250
    probe.sourceOutcome = "non_media"
    OnVodHostPicked(ProbeNotice(probe, ""))
    check_value("Exhausting opaque slots admits the next native variant without leaving the cycle", true, m.vodVariantIdx = 1 and m.vodFallbackTimer <> invalid and m.playWrites = 0)
    if not HasCrossVariantProbe() then return
    GetGlobalAA().elapsed = 4500
    fallback = m.vodFallbackTimer
    OnVodFallbackTimer(ProbeNotice(fallback, ""))
    nextProbe = m.probeTask
    check_value("The variant timer consumes wall budget and the new probe only gets its own map", true, m.vodAltProbeClock.TotalMilliseconds() = 4500 and nextProbe.budgetMs = 1500 and nextProbe.headers.testContext = "variant-two")
    GetGlobalAA().elapsed = 6000
    nextProbe.sourceOutcome = "non_media"
    OnVodHostPicked(ProbeNotice(nextProbe, ""))
    check_value("Expired fallback skips an opaque-only variant and admits an explicit manifest variant", true, m.vodVariantIdx = 3 and m.vodFallbackTimer <> invalid and GetGlobalAA().probeCreates = 2)
    fallback = m.vodFallbackTimer
    OnVodFallbackTimer(ProbeNotice(fallback, ""))
    check_value("An eligible explicit manifest still reaches native Video after expiry", true, m.playWrites = 1 and m.video.content.streamformat = "hls" and m.vodDirectHeaders.testContext = "variant-four" and GetGlobalAA().probeCreates = 2 and m.fixtureBridgeCalled <> true)
end sub

function FixtureAlternateDeadline() as Object
    timer = FixtureFallbackTimer()
    timer.ObserveField = TrackAlternateDeadline
    return timer
end function
function TrackAlternateDeadline(field as String, callback as String) as Boolean
    return field = "fire" and callback = "OnVodAlternateProbeDeadline" and GetGlobalAA().rejectDeadlineRegistration <> true
end function
sub CheckSilentAlternateDeadline()
    SetupOpaqueFallback()
    m.vodUrls[2] = "https://fixture.invalid/later.m3u8"
    OnVideoState(CaptureRendererState(m.video, "error"))
    owner = m.probeTask
    deadline = m.vodAltProbeDeadline
    check_value("An installed opaque probe owns a UI substitute for a missing Task response", true, deadline <> invalid)
    if not HasAlternateProbeDeadline() then return
    check_value("The owned deadline records the same attempted Task and index", true, deadline.timer.control = "start" and deadline.timer.duration = 6 and deadline.task.IsSameNode(owner) and deadline.index = 1 and deadline.generation = m.vodGen and deadline.attempt = m.vodProbeAttempt)
    retiredTimer = FixtureAlternateDeadline()
    OnVodAlternateProbeDeadline(ProbeNotice(retiredTimer, ""))
    check_value("A foreign timer cannot steal a pending probe", true, owner.IsSameNode(m.probeTask) and deadline.timer.IsSameNode(m.vodAltProbeDeadline.timer))
    replacement = FixtureAlternateProbe()
    m.probeTask = replacement
    OnVodAlternateProbeDeadline(ProbeNotice(deadline.timer, ""))
    check_value("A current timer cannot affect an unrelated replacement Task", true, replacement.IsSameNode(m.probeTask) and deadline.timer.IsSameNode(m.vodAltProbeDeadline.timer))
    m.probeTask = owner
    GetGlobalAA().probeCreates = 1
    GetGlobalAA().elapsed = 4500
    OnVodAlternateProbeDeadline(ProbeNotice(deadline.timer, ""))
    check_value("An early fire reuses only the actual remaining time", true, deadline.timer.duration = 1.5 and deadline.timer.control = "start" and owner.IsSameNode(m.probeTask))
    GetGlobalAA().elapsed = 6000
    OnVodAlternateProbeDeadline(ProbeNotice(deadline.timer, ""))
    check_value("A silent Task is stopped; a later explicit path stays eligible", true, owner.control = "STOP" and owner.unobserved = true and m.probeTask = invalid and m.vodAltProbeDeadline = invalid and m.playWrites = 1 and m.vodUrlIdx = 2 and m.video.content.streamformat = "hls" and GetGlobalAA().probeCreates = 1)
    OnVodHostPicked(ProbeNotice(owner, "https://fixture.invalid/opaque"))
    OnVodAlternateProbeDeadline(ProbeNotice(deadline.timer, ""))
    check_value("Late Task and duplicate deadline cannot install again", 1, m.playWrites)
    SetupOpaqueFallback()
    OnVideoState(CaptureRendererState(m.video, "error"))
    deadline = m.vodAltProbeDeadline
    owner = m.probeTask
    RetireVodSelection()
    GetGlobalAA().elapsed = 6000
    OnVodAlternateProbeDeadline(ProbeNotice(deadline.timer, ""))
    OnVodHostPicked(ProbeNotice(owner, "https://fixture.invalid/opaque"))
    check_value("Cancellation retires both owners without resurrecting the spinner or route", true, deadline.timer.control = "stop" and owner.control = "STOP" and m.vodAltProbeDeadline = invalid and m.probeTask = invalid and m.playWrites = 0)
    SetupOpaqueFallback()
    OnVideoState(CaptureRendererState(m.video, "error"))
    owner = m.probeTask
    deadline = m.vodAltProbeDeadline
    owner.sourceOutcome = "access_denied"
    m.vodUrls[2] = "https://fixture.invalid/later.m3u8"
    GetGlobalAA().elapsed = 6000
    OnVodAlternateProbeDeadline(ProbeNotice(deadline.timer, ""))
    check_value("A denial already published by the owned Task remains terminal", true, m.vodPlaybackState = "PLAYBACK_FAILED" and m.playWrites = 0 and GetGlobalAA().probeCreates = 1 and m.top.lastErrorDetail = "vod_probe_access_denied")
    SetupOpaqueFallback()
    OnVideoState(CaptureRendererState(m.video, "error"))
    deadline = m.vodAltProbeDeadline
    GetGlobalAA().elapsed = 6000
    OnVodAlternateProbeDeadline(ProbeNotice(deadline.timer, ""))
    check_value("A measured silent deadline without an explicit route reports the fixed timeout", true, m.vodPlaybackState = "PLAYBACK_FAILED" and m.top.lastErrorCode = -1006 and m.top.lastErrorDetail = "vod_timeout_alt_probe" and m.playWrites = 0)
    SetupOpaqueFallback()
    GetGlobalAA().rejectDeadlineRegistration = true
    m.vodUrls[2] = "https://fixture.invalid/later.m3u8"
    OnVideoState(CaptureRendererState(m.video, "error"))
    check_value("Without timer observation only an explicit alternate may start", true, m.vodAltProbeDeadline = invalid and m.probeTask = invalid and GetGlobalAA().probeCreates = 1 and m.playWrites = 1 and m.video.content.streamformat = "hls")
    rejected = GetGlobalAA().lastFixtureAlternateProbe
    check_value("Timer registration failure detaches okUrl without starting the Task", true, rejected.unobserved = true and rejected.control <> "RUN")
    SetupOpaqueFallback()
    OnVideoState(CaptureRendererState(m.video, "error"))
    check_value("Without timer observation and without explicit routes fail terminally", true, m.vodPlaybackState = "PLAYBACK_FAILED" and m.top.state = "error" and m.playWrites = 0 and GetGlobalAA().probeCreates = 1)
    GetGlobalAA().rejectDeadlineRegistration = false
    SetupOpaqueFallback()
    OnVideoState(CaptureRendererState(m.video, "error"))
    deadline = m.vodAltProbeDeadline
    m.vodGen = m.vodGen + 1
    GetGlobalAA().elapsed = 6000
    OnVodAlternateProbeDeadline(ProbeNotice(deadline.timer, ""))
    check_value("An old generation cannot use its timer to advance a new selection", true, m.playWrites = 0 and m.vodUrlIdx = 1 and m.vodPlaybackState = "PLAYBACK_LOADING")
    RetireVodSelection()
    check_value("Explicit retirement still cleans up the old generation timer", true, deadline.timer.control = "stop" and m.vodAltProbeDeadline = invalid)
end sub

function FixtureInitialElapsed() as Integer
    return GetGlobalAA().elapsed - m.started
end function
function FixtureInitialClock() as Object
    return {TotalMilliseconds:FixtureInitialElapsed, started:GetGlobalAA().elapsed}
end function
sub SetupInitialProbe(withExplicit as Boolean)
    SetupOpaqueFallback()
    m.top.state = "loading"
    m.vodSourceInstalled = false
    routes = ["https://fixture.invalid/opaque"]
    if withExplicit then routes.Push("https://fixture.invalid/manifest.m3u8")
    m.vodVariants = [{format:"ts", urls:routes, duration:100, urlHeaders:[{testContext:"opaque"}, {testContext:"explicit"}]}]
end sub
sub CheckSilentInitialProbe()
    SetupInitialProbe(true)
    GetGlobalAA().elapsed = 3000
    PlayVodUrl()
    deadline = m.vodAltProbeDeadline
    check_value("The first host probe also owns an independent UI deadline", true, deadline <> invalid)
    if not HasInitialProbeDeadline() then return
    owner = m.probeTask
    check_value("Initial probe clock begins at admission, outside opaque rescue", true, m.vodAltProbeClock = invalid and deadline.clock.TotalMilliseconds() = 0 and deadline.timer.duration = 6)
    GetGlobalAA().elapsed = 9000
    OnVodAlternateProbeDeadline(ProbeNotice(deadline.timer, ""))
    check_value("Silent startup stops the probe and opens only the explicit path", true, owner.control = "STOP" and owner.unobserved = true and m.playWrites = 1 and m.vodUrlIdx = 1 and m.video.content.streamformat = "hls")
    SetupInitialProbe(false)
    PlayVodUrl()
    deadline = m.vodAltProbeDeadline
    GetGlobalAA().elapsed = 6000
    OnVodAlternateProbeDeadline(ProbeNotice(deadline.timer, ""))
    check_value("An initial timeout without explicit routes never opens an opaque URL", true, m.playWrites = 0 and m.vodPlaybackState = "PLAYBACK_FAILED" and m.top.lastErrorDetail = "vod_timeout_initial_probe")
    SetupInitialProbe(true)
    PlayVodUrl()
    deadline = m.vodAltProbeDeadline
    m.probeTask.sourceOutcome = "access_denied"
    GetGlobalAA().elapsed = 6000
    OnVodAlternateProbeDeadline(ProbeNotice(deadline.timer, ""))
    check_value("An owned initial denial precludes even an explicit alternative", true, m.playWrites = 0 and m.vodPlaybackState = "PLAYBACK_FAILED" and m.top.lastErrorDetail = "vod_probe_access_denied")
    SetupInitialProbe(true)
    PlayVodUrl()
    owner = m.probeTask
    GetGlobalAA().elapsed = 6100
    owner.selectedIndex = 0
    owner.observedFormat = "hls"
    OnVodHostPicked(ProbeNotice(owner, m.vodUrls[0]))
    check_value("A late initial result cannot install its opaque route ahead of the explicit path", true, m.playWrites = 1 and m.vodUrlIdx = 1 and m.video.content.url = m.vodUrls[1])
    SetupInitialProbe(true)
    GetGlobalAA().rejectDeadlineRegistration = true
    PlayVodUrl()
    failedProbe = GetGlobalAA().lastFixtureAlternateProbe
    check_value("Without a deadline observer the initial task is detached without RUN", true, failedProbe.unobserved = true and failedProbe.control <> "RUN" and m.playWrites = 1 and m.vodUrlIdx = 1)
    GetGlobalAA().rejectDeadlineRegistration = false
end sub

sub CheckInitialProbeStartupFailure()
    SetupInitialProbe(false)
    GetGlobalAA().rejectProbeCreation = true
    PlayVodUrl()
    check_value("Missing initial Task produces a terminal error with no opaque handoff", true, m.vodPlaybackState = "PLAYBACK_FAILED" and m.top.state = "error" and m.playWrites = 0)
    GetGlobalAA().rejectProbeCreation = false
    SetupInitialProbe(true)
    GetGlobalAA().rejectProbeObservation = true
    PlayVodUrl()
    check_value("Unobserved initial Task keeps the explicit native alternative", true, m.playWrites = 1 and m.vodUrlIdx = 1 and m.video.content.streamformat = "hls")
    rejected = GetGlobalAA().lastFixtureAlternateProbe
    check_value("Rejected initial probe observer never leaves a running or owned Task", true, rejected.control <> "RUN" and m.probeTask = invalid and m.vodAltProbeDeadline = invalid)
    GetGlobalAA().rejectProbeObservation = false
end sub

sub CapturePlaybackError()
end sub

sub CheckFormatAfterLastRoute()
    SetupOpaqueFallback()
    m.vodUrls = ["https://fixture.invalid/movie.mp4"]
    m.vodAltProbeClock = FixtureAlternateClock()
    m.vodAltProbeGeneration = m.vodGen
    m.video.errorMsg = "unsupported video"
    m.bridgeUsed = false
    OnVideoState(CaptureRendererState(m.video, "error"))
    check_value("Format error on the last route stays an incompatibility without Bridge", "nocodec", m.top.state)
end sub

sub CheckFormatAfterUnconfirmedRoute()
    for each outcome in ["non_media", "access_denied"]
        SetupOpaqueFallback()
        m.vodUrls = ["https://fixture.invalid/movie.mp4", "https://fixture.invalid/opaque"]
        m.vodAltProbeClock = FixtureAlternateClock()
        m.vodAltProbeGeneration = m.vodGen
        m.video.errorMsg = "unsupported video"
        m.bridgeUsed = false
        OnVideoState(CaptureRendererState(m.video, "error"))
        probe = m.probeTask
        probe.sourceOutcome = outcome
        OnVodHostPicked(ProbeNotice(probe, ""))
        expectedState = "nocodec"
        if outcome = "access_denied" then expectedState = "error"
        check_value("Unconfirmed route must not replace the prior reason or ignore denial: " + outcome, true, m.top.state = expectedState and m.playWrites = 0 and m.probeTask = invalid)
    end for
end sub

sub CheckAutomaticFallbackFormatOwner()
    SetupOpaqueFallback()
    exhausted = "https://fixture.invalid/exhausted.mp4"
    nextUrl = "https://fixture.invalid/next"
    m.vodUrls = [exhausted]
    m.vodVariants = [{codec:"H.264/AVC", format:"mp4", urls:[exhausted]}, {codec:"", format:"mp4", urls:[nextUrl]}]
    m.top.detectedVideoCodec = "H.264/AVC"
    m.top.detectedVideoFormat = "avc"
    m.top.detectedAudioFormat = "aac"
    m.vodAltProbeClock = FixtureAlternateClock()
    m.vodAltProbeGeneration = m.vodGen
    OnVideoState(CaptureRendererState(m.video, "error"))
    OnVodFallbackTimer(ProbeNotice(m.vodFallbackTimer, ""))
    check_value("Fallback admits the next source without prematurely playing it", true, m.vodVariantIdx = 1 and m.probeTask <> invalid and m.probeTask.urls[0] = nextUrl and m.playWrites = 0)
    check_value("The pending source does not publish the retired renderer formats", true, m.top.detectedVideoCodec = "" and m.top.detectedVideoFormat = "" and m.top.detectedAudioFormat = "")
end sub


sub CheckOwnedProbeDenials()
    for each caseName in ["initial-response", "initial-deadline", "alternate-response", "alternate-deadline"]
        if Left(caseName, 7) = "initial"
            SetupInitialProbe(true)
            PlayVodUrl()
        else
            SetupOpaqueFallback()
            OnVideoState(CaptureRendererState(m.video, "error"))
        end if
        owner = m.probeTask
        deadline = m.vodAltProbeDeadline
        owner.sourceOutcome = "access_denied"
        if Instr(1, caseName, "deadline") > 0
            GetGlobalAA().elapsed = 6000
            OnVodAlternateProbeDeadline(ProbeNotice(deadline.timer, ""))
        else
            OnVodHostPicked(ProbeNotice(owner, ""))
        end if
        OnVodHostPicked(ProbeNotice(owner, "https://fixture.invalid/late"))
        fixedDetail = m.top.lastErrorDetail = "vod_probe_access_denied" and m.top.lastErrorMessage = "El servidor no autorizó esta fuente."
        clean = m.probeTask = invalid and m.vodAltProbeDeadline = invalid and owner.unobserved = true and owner.control = "STOP"
        terminal = m.vodPlaybackState = "PLAYBACK_FAILED" and m.top.state = "error" and m.playWrites = 0 and GetGlobalAA().probeCreates = 1
        check_value("Owned denial closes without another stream: " + caseName, true, fixedDetail and clean and terminal)
    end for
end sub


sub CheckExplicitLiveDashAlternate()
    SetupRenderer("error")
    m.osdMode = "live"
    m.liveGen = 9
    m.playStartedAt = 0
    m.acceptLiveVideoEvents = true
    nextUrl = "https://fixture.invalid/backup.MPD?part=.m3u8"
    m.liveBackupUrls = [nextUrl]
    m.liveBackupHeaders = [{testContext:"alternate"}]
    OnVideoState(CaptureRendererState(m.video, "error"))
    check_value("An explicit MPD alternate stays DASH in Video", "dash", m.video.content.streamformat)
    check_value("The selected alternate preserves its exact route and consumes one attempt", true, m.video.content.url = nextUrl and m.liveBackupUrls.Count() = 0 and m.playWrites = 1)
    PlayUrl(nextUrl, invalid, true, "hls")
    check_value("An explicit format from its owner does not get overridden", "hls", m.video.content.streamformat)
end sub
