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
    CheckAlternateNativeRoute("https://fixture.invalid/untyped", "ts")
    CheckAlternateNativeRoute("https://fixture.invalid/list.m3u8", "hls")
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
