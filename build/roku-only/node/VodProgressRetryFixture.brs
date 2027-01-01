function VodCodecKey(item as Object) as String
    return item.contentId
end function
function ImageUrlsForItem(item as Object) as Object
    return []
end function
function ExpandPosterFallbacks(urls as Object) as Object
    return urls
end function
sub HistoryAdd(item as Object, kind as String)
end sub
sub RenderVodDetail()
end sub
sub RenderGrid()
end sub
sub CloseVodDetail()
    m.vodDetailMode = ""
end sub
sub MarkFocus(value as Boolean)
end sub
function ProgressCall(name as String) as Dynamic
    if name = "GetVodRetrySnapshot" then return m.scope.capture()
    return invalid
end function
sub ClosePlayer()
    m.player.visible = false
    OnControlChanged(VodPortalNotice(invalid, "stop"))
end sub
sub AutoSelectSpanishAudio()
end sub
sub RenderSubAt(posn as Dynamic)
end sub
sub UpdateVodProgress(posn as Integer)
end sub
sub ShowOSD()
end sub
sub RenderPlayerMenu()
end sub
sub CapturePlaybackError()
end sub
sub NewProgressFixture()
    StartMenuFixture()
    m.menuOpen = false
    m.requested = []
    m.liveGen = 2
    m.playStartedAt = 0
    m.audioMenuPlaybackSerial = 5
    m.NAV = [{ id:"series" }]
    m.navIdx = 0
    m.sectionTitle = { text:"Series" }
    m.top.FindNode = MissingVodMenuNode
    m.top.SetFocus = MarkFocus
    m.top.IsSameNode = MatchVodPortalTask
    m.top.key = "player"
    m.top.CallFunc = ProgressCall
    m.top.scope = m
    m.capture = GetVodRetrySnapshot
    m.player = m.top
    m.player.visible = true
    m.player.vodSeriesContentId = "series-owned"
    m.player.vodContentId = "episode-owned"
    m.lastVodPlaybackItem = { contentId:"episode-owned", name:"Fixture" }
    m.lastVodPlaybackSeriesMode = true
    m.lastVodPlaybackSeriesId = "series-owned"
    m.vodDetailMode = "episode"
    m.vodDetailViewContext = {scope:invalid,catalogContext:"fixture-provider"}
    m.vodDetailContextRetired = false
    m.vodErrorActive = false
    m.startupPlayback = false
    m.vodSourceInstalled = true
    m.vodPlaybackState = "PLAYBACK_PLAYING"
    m.vodIgnoreTerminal = false
    m.bridgeUsed = false
    m.playingBridge = false
    m.vodRetryProgress = invalid
    m.vodRetrySeek = invalid
    m.vodRetrySnapshot = invalid
    m.video = { position:45.75, duration:110, state:"playing", content:{}, key:"renderer", IsSameNode:MatchVodPortalTask }
    for each key in ["osd", "liveOsd", "osdTitle", "osdCategory", "osdProgram", "osdChNumber", "osdLogo", "liveBadge", "liveBadgeLbl", "directoBadge", "directoLbl", "progressFill", "content", "rail", "liveCatOverlay", "vodDetailOverlay"]
        m[key] = { visible:false }
    end for
end sub
sub ReportFixtureError()
    m.player.state = "error"
    OnPlayerState(VodPortalNotice(m.player, "error"))
end sub
sub ApplyFixtureOpen()
    OnVodContentSet(VodPortalNotice(m.player, m.player.vodContentId))
end sub
function QueuedFixtureResume() as Integer
    if m.vodRetrySeek <> invalid then return m.vodRetrySeek.position
    return m.pendingVodSeek
end function
sub CharacterizeProgressRetry()
    NewProgressFixture()
    OnPosition(VodPortalNotice(m.video, 45.75))
    m.video.position = 0
    ReportFixtureError()
    captured = m.vodRetrySnapshot
    check_value("Home retains owned progress before STOP clears Video", true, captured <> invalid and m.video.content = invalid and captured.position = 45)
    HandleVodErrorKey("OK")
    ApplyFixtureOpen()
    check_value("Explicit same-episode retry accepts the saved position and fresh license", true, QueuedFixtureResume() = 45 and m.requested[1].seriesContentId = "series-owned" and m.licTask.generation = m.vodGen)
    m.vodSourceInstalled = true
    m.audioMenuPlaybackSerial = m.audioMenuPlaybackSerial + 1
    m.video.duration = invalid
    BindVodRetrySeek(false)
    m.video.duration = 110
    m.video.content = {}
    m.video.state = "playing"
    OnVideoState(VodPortalNotice(m.video, "playing"))
    sought = m.video.seek
    m.video.seek = -1
    OnVideoState(VodPortalNotice(m.video, "playing"))
    check_value("First accepted Playing consumes seek once", true, sought = 45 and QueuedFixtureResume() = 0 and m.video.seek = -1)
    if captured <> invalid then m.top.vodRetryRequest = captured
    ApplyFixtureOpen()
    check_value("Replay from an older generation cannot seek", 0, QueuedFixtureResume())
    NewProgressFixture()
    OnPosition(VodPortalNotice(m.video, 45.75))
    ReportFixtureError()
    HandleVodErrorKey("back")
    StartVodPlayback(m.lastVodPlaybackItem, true, "series-owned")
    ApplyFixtureOpen()
    check_value("Back then normal same-title opening cannot resume", 0, QueuedFixtureResume())
    NewProgressFixture()
    OnPosition(VodPortalNotice(m.video, 45.75))
    ReportFixtureError()
    HandleVodErrorKey("right")
    HandleVodErrorKey("OK")
    check_value("Cancel neither reopens nor retains retry snapshot", true, not m.player.visible and m.vodRetrySnapshot = invalid and m.requested.Count() = 0)
    NewProgressFixture()
    OnPosition(VodPortalNotice(m.video, 45.75))
    ReportFixtureError()
    HandleVodErrorKey("OK")
    m.player.vodSeriesContentId = "other-series"
    ApplyFixtureOpen()
    check_value("Same title under a different series cannot seek", 0, QueuedFixtureResume())
    NewProgressFixture()
    m.vodPlaybackState = "PLAYBACK_LOADING"
    OnPosition(VodPortalNotice(m.video, 45.75))
    ReportFixtureError()
    HandleVodErrorKey("OK")
    ApplyFixtureOpen()
    check_value("Prestart residual Video position cannot seek", 0, QueuedFixtureResume())
    NewProgressFixture()
    m.video.position = 0
    OnPosition(VodPortalNotice(m.video, 0))
    ReportFixtureError()
    HandleVodErrorKey("OK")
    ApplyFixtureOpen()
    check_value("Zero or no usable position cannot seek", 0, QueuedFixtureResume())
    NewProgressFixture()
    m.playingBridge = true
    OnPosition(VodPortalNotice(m.video, 45.75))
    ReportFixtureError()
    HandleVodErrorKey("OK")
    ApplyFixtureOpen()
    check_value("Bridge-relative source position cannot seek", 0, QueuedFixtureResume())
    NewProgressFixture()
    OnPosition(VodPortalNotice(m.video, 45.75))
    ReportFixtureError()
    HandleVodErrorKey("OK")
    m.player.vodContentId = "different-title"
    ApplyFixtureOpen()
    check_value("Other title cannot accept the earlier position", 0, QueuedFixtureResume())
    NewProgressFixture()
    OnPosition(VodPortalNotice(m.video, 45.75))
    ReportFixtureError()
    HandleVodErrorKey("OK")
    ApplyFixtureOpen()
    OnControlChanged(VodPortalNotice(invalid, "stop"))
    OnPosition(VodPortalNotice(m.video, 45.75))
    StartVodPlayback(m.lastVodPlaybackItem, true, "series-owned")
    ApplyFixtureOpen()
    check_value("STOP during a waiting retry cancels its position on the next normal opening", true, QueuedFixtureResume() = 0 and m.vodRetryProgress = invalid)
    if CheckEpisodeTransition()
        NewProgressFixture()
        m.player.state = "playing"
        StartVodPlayback({contentId:"episode-next",name:"Next"}, true, "series-owned")
        ApplyFixtureOpen()
        check_value("Successor revokes previous source before Portal resolves", true, m.player.state = "loading" and m.vodSourceInstalled = false and m.vodIgnoreTerminal = true and m.video.content = invalid)
        m.video.state = "stopped"
        OnVideoState(VodPortalNotice(m.video,"stopped"))
        if m.player.state = "stopped" then OnPlayerState(VodPortalNotice(m.player,"stopped"))
        check_value("Old stopped notice cannot return successor to detail", true, m.player.visible and not m.vodDetailOverlay.visible and m.player.state = "loading" and m.licTask <> invalid)
        check_value("Only successor episode license remains pending", true, m.requested[1].operation = "playVodEp" and m.requested[1].contentId = "episode-next" and m.requested[1].seriesContentId = "series-owned" and m.licTask.generation = m.vodGen and QueuedFixtureResume() = 0)
        m.vodSourceInstalled = true
        m.video.state = "playing"
        m.video.content = {}
        OnVideoState(VodPortalNotice(m.video,"playing"))
        check_value("Installed successor enters playing without inherited seek", true, m.player.visible and m.player.state = "playing" and m.vodPlaybackState = "PLAYBACK_PLAYING" and QueuedFixtureResume() = 0)
    end if
    if CheckVodProbeStop()
        NewProgressFixture()
        m.vodPlaybackState = "PLAYBACK_LOADING"
        m.vodProbeAttempt = 3
        probe = VodPortalTask("current")
        probe.generation = m.vodGen
        probe.attempt = m.vodProbeAttempt
        m.probeTask = probe
        OnVodHostPicked(VodPortalNotice(probe, ""))
        check_value("Exhausted probe emits a failed state without launching media", true, m.top.state = "error" and m.top.vodPlaybackState = "PLAYBACK_FAILED" and m.directCalls = 0)
        ReportFixtureError()
        check_value("Home STOP preserves the reason for closing the failed title", true, m.top.vodPlaybackState = "PLAYBACK_FAILED" and m.video.content = invalid and m.vodErrorActive)
        HandleVodErrorKey("OK")
        ApplyFixtureOpen()
        check_value("Explicit retry starts a fresh selection without inheriting a seek", true, m.top.vodPlaybackState = "PLAYBACK_LOADING" and m.licTask.generation = m.vodGen and QueuedFixtureResume() = 0)
    end if
end sub

function CurrentPortalCatalogContext() as Dynamic
    return "fixture-provider"
end function
