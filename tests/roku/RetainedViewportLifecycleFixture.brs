function SafeStr(value as Dynamic) as String
    if value = invalid then return ""
    return value.ToStr()
end function
function CurrentWatchScope() as Dynamic
    return m.fixtureScope
end function
function CurrentPortalCatalogContext() as Dynamic
    return m.fixtureCatalogContext
end function
function SameRenderer(other as Object) as Boolean
    return m.id = other.id
end function
function Renderer(id as String) as Object
    return {id:id,IsSameNode:SameRenderer,state:"playing",content:{identity:id},control:"play",playbackNoticeEpoch:4,position:81,width:1920,height:1080}
end function
function ModeData() as String
    return m.mode
end function
function ClosePlayerMenu() as Boolean
    return true
end function
sub RefreshPlaybackForeground()
end sub
sub ArrangeLifecycle()
    m.fixtureScope = "context-a"
    m.vodWatchAttemptScope = m.fixtureScope
    m.fixtureCatalogContext="provider-a"
    m.vodPlaybackCatalogContext=m.fixtureCatalogContext
    m.top = {visible:true,vodContentId:"episode",vodSeriesContentId:"series",vodRetainedPauseStatus:"idle",displayMode:"fullscreen"}
    m.video = Renderer("original")
    m.osdMode = "vod"
    m.vodSourceInstalled = true
    m.vodPlaybackState = "PLAYBACK_PLAYING"
    m.videoStateHasNoticeEpoch = true
    m.rendererVodTitle = "episode"
    m.rendererVodSeries = "series"
    m.vodGen = 2
    m.audioMenuPlaybackSerial = 3
    m.vodRetainedPause = invalid
    m.vodPauseIntent = invalid
    m.top.state = "playing"
    m.videoFrame = {clippingRect:[0,0,1920,1080]}
    m.playerBg = {translation:[0,0],width:1920,height:1080}
    m.osd = {visible:true}
    m.liveOsd = {visible:false}
    m.spinner = {visible:false,control:"stop",spinnerSize:80}
    m.playbackStatus = {visible:false}
    m.screenModeIdx = 4
end sub
sub ConfirmLifecyclePause()
    RequestVodRetainedPause("episode","series")
    m.video.state = "paused"
    ApplyVodRetainedPauseNotice(m.video,"paused",4)
end sub
sub Main()
    m.failures = 0
    ArrangeLifecycle()
    check_value("Request does not imply mini admission", true, RequestVodRetainedPause("episode","series") and PresentVodRetainedViewport("episode","series") = invalid and m.video.control = "pause")
    m.video.state = "paused"
    ApplyVodRetainedPauseNotice(m.video,"paused",3)
    check_value("Same renderer wrong epoch still cannot enter mini", true, PresentVodRetainedViewport("episode","series") = invalid and m.top.displayMode = "fullscreen")
    ApplyVodRetainedPauseNotice(m.video,"paused",4)
    check_value("Exact confirmed owner enters mini with untouched content and time", true, PresentVodRetainedViewport("episode","series") <> invalid and m.video.width = 832 and m.video.height = 468 and m.video.position = 81 and m.video.content.identity = "original")
    m.video.currentAudioTrack = "synthetic-other-track"
    check_value("Track metadata alone does not invalidate same owned paused source", true, CanPresentVodRetainedPause("episode","series") and m.video.control = "pause")
    OnDisplayMode({mode:"fullscreen",GetData:ModeData})
    check_value("Late fullscreen notice cannot resize current mini", 832,m.video.width)
    check_value("Wrong series cannot restore a legitimate mini", false, RestoreVodRetainedViewport("episode","other"))
    check_value("Restore changes dimensions but not transport or track", true, RestoreVodRetainedViewport("episode","series") and m.video.width = 1766 and m.video.height = 994 and m.video.control = "pause" and m.video.currentAudioTrack = "synthetic-other-track")
    check_value("Resume consumes same owner after restore, preserves position", true, ResumeVodRetainedPause("episode","series") and m.video.control = "resume" and m.video.position = 81 and m.video.content.identity = "original")
    OnDisplayMode({mode:"vod-mini",GetData:ModeData})
    check_value("Queued mini notice cannot reenter after consumed pause", true, m.video.width = 1766 and m.top.displayMode = "fullscreen" and not ResumeVodRetainedPause("episode","series"))
    ArrangeLifecycle()
    ConfirmLifecyclePause()
    PresentVodRetainedViewport("episode","series")
    old = m.video
    old.state = "error"
    ApplyVodRetainedPauseNotice(old,"error",4)
    check_value("Error revokes retention without issuing resume", true, m.top.vodRetainedPauseStatus = "idle" and old.control = "pause" and not RestoreVodRetainedViewport("episode","series"))
    m.video = Renderer("replacement")
    m.audioMenuPlaybackSerial++
    ApplyVodRetainedPauseNotice(old,"paused",4)
    check_value("Old renderer cannot authorize current replacement", true, PresentVodRetainedViewport("episode","series") = invalid and not ResumeVodRetainedPause("episode","series") and m.video.control = "play")
    ' Simula sólo la notificación de displayMode que emite ClosePlayer.
    m.top.displayMode = "fullscreen"
    OnDisplayMode({mode:"fullscreen",GetData:ModeData})
    check_value("Current fullscreen notice restores clipping on replacement", true, m.videoFrame.clippingRect[2] = 1920 and m.video.width = 1766 and m.video.content.identity = "replacement")
    ArrangeLifecycle()
    ConfirmLifecyclePause()
    PresentVodRetainedViewport("episode","series")
    m.audioMenuPlaybackSerial++
    check_value("Successor playback serial blocks prior mini restoration", false, RestoreVodRetainedViewport("episode","series"))
    ApplyVodRetainedPauseNotice(m.video,"paused",4)
    check_value("Current notice retires stale attempt without starting playback", true, m.top.vodRetainedPauseStatus = "idle" and m.video.control = "pause")
    ArrangeLifecycle()
    ConfirmLifecyclePause()
    PresentVodRetainedViewport("episode","series")
    m.fixtureScope = "context-b"
    check_value("Context switch blocks both restore and resume", true, not RestoreVodRetainedViewport("episode","series") and not ResumeVodRetainedPause("episode","series"))
    CancelVodRetainedPause()
    m.top.displayMode = "fullscreen"
    OnDisplayMode({mode:"fullscreen",GetData:ModeData})
    ApplyVodRetainedPauseNotice(m.video,"paused",4)
    check_value("Close revocation and late pause cannot recreate mini", true, m.video.width = 1766 and PresentVodRetainedViewport("episode","series") = invalid and m.top.vodRetainedPauseStatus = "idle")
    ArrangeLifecycle()
    m.video.state = "paused"
    m.top.state = "paused"
    m.video.control = "fixture-manual-pause"
    m.video.currentAudioTrack = "track-spa"
    m.video.subtitleTrack = "track-en"
    check_value("Already manually paused owner may return directly to detail without another pause command", true, RequestVodRetainedPause("episode","series") and m.top.vodRetainedPauseStatus = "paused" and m.video.control = "fixture-manual-pause")
    check_value("Manual pause round trip retains exact source, position and tracks", true, PresentVodRetainedViewport("episode","series") <> invalid and RestoreVodRetainedViewport("episode","series") and ResumeVodRetainedPause("episode","series") and m.video.control = "resume" and m.video.content.identity = "original" and m.video.position = 81 and m.video.currentAudioTrack = "track-spa" and m.video.subtitleTrack = "track-en")
    ArrangeLifecycle()
    m.video.state = "paused"
    m.top.state = "paused"
    m.vodPauseIntent = {expected:"playing"}
    check_value("Outstanding explicit resume rejects stale paused preview", true, not RequestVodRetainedPause("episode","series") and PresentVodRetainedViewport("episode","series") = invalid and m.top.vodRetainedPauseStatus = "idle")
    m.vodPauseIntent = invalid
    m.top.state = "playing"
    check_value("Unprojected pause cannot confirm retention", true, not RequestVodRetainedPause("episode","series") and PresentVodRetainedViewport("episode","series") = invalid)
    m.top.state = "paused"
    m.videoStateHasNoticeEpoch = false
    check_value("Manual pause without contextual ownership cannot present", true, not RequestVodRetainedPause("episode","series") and PresentVodRetainedViewport("episode","series") = invalid)
    print "FAILURES=";m.failures
end sub
