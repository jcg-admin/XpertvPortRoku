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
    return {id:id,IsSameNode:SameRenderer,state:"playing",content:{},control:"play",playbackNoticeEpoch:4}
end function
sub ArrangeRetainedPause()
    m.fixtureScope = "account-a"
    m.vodWatchAttemptScope = m.fixtureScope
    m.fixtureCatalogContext="provider-a"
    m.vodPlaybackCatalogContext=m.fixtureCatalogContext
    m.top = {vodContentId:"episode",vodSeriesContentId:"season",vodRetainedPauseStatus:"idle"}
    m.video = Renderer("current")
    m.osdMode = "vod"
    m.vodSourceInstalled = true
    m.vodPlaybackState = "PLAYBACK_PLAYING"
    m.videoStateHasNoticeEpoch = true
    m.rendererVodTitle = "episode"
    m.rendererVodSeries = "season"
    m.vodGen = 2
    m.audioMenuPlaybackSerial = 3
    m.vodRetainedPause = invalid
end sub
sub Main()
    m.failures = 0
    ArrangeRetainedPause()
    check_value("Wrong series cannot request pause", false, RequestVodRetainedPause("episode","other"))
    check_value("Current renderer accepts explicit pause without claiming confirmation", true, RequestVodRetainedPause("episode","season") and m.video.control = "pause" and m.top.vodRetainedPauseStatus = "pending")
    m.video.control = "fixture-marker"
    check_value("Repeated request does not issue another pause", true, RequestVodRetainedPause("episode","season") and m.video.control = "fixture-marker")
    foreign = Renderer("old")
    foreign.state = "paused"
    ApplyVodRetainedPauseNotice(foreign,"paused",4)
    check_value("Foreign paused notice cannot confirm", "pending", m.top.vodRetainedPauseStatus)
    m.video.state = "paused"
    ApplyVodRetainedPauseNotice(m.video,"paused",3)
    check_value("Wrong epoch cannot confirm", "pending", m.top.vodRetainedPauseStatus)
    ApplyVodRetainedPauseNotice(m.video,"paused",4)
    check_value("Matching paused notice confirms the retained renderer", true, m.top.vodRetainedPauseStatus = "paused" and m.video.content <> invalid and m.video.id = "current")
    m.video.state = "playing"
    ApplyVodRetainedPauseNotice(m.video,"playing",4)
    check_value("Loss of confirmed pause revokes retention, never resumes automatically", true, m.top.vodRetainedPauseStatus = "idle" and m.video.control = "fixture-marker")
    ArrangeRetainedPause()
    RequestVodRetainedPause("episode","season")
    CancelVodRetainedPause()
    m.video.state = "paused"
    ApplyVodRetainedPauseNotice(m.video,"paused",4)
    check_value("Cancel consumes pending owner without starting or hiding video", true, m.top.vodRetainedPauseStatus = "idle" and m.video.control = "pause")
    ArrangeRetainedPause()
    RequestVodRetainedPause("episode","season")
    m.audioMenuPlaybackSerial = 4
    m.video.state = "paused"
    ApplyVodRetainedPauseNotice(m.video,"paused",4)
    check_value("Successor attempt cannot inherit pause", "idle", m.top.vodRetainedPauseStatus)
    ArrangeRetainedPause()
    m.videoStateHasNoticeEpoch = false
    check_value("Unavailable contextual epoch cannot request retained pause", false, RequestVodRetainedPause("episode","season"))
    ArrangeRetainedPause()
    m.pendingVodSeek = 90
    check_value("Pending seek excludes retained pause", false, RequestVodRetainedPause("episode","season"))
    m.pendingVodSeek = invalid
    ArrangeRetainedPause()
    m.playingBridge = true
    check_value("Bridge-relative renderer cannot request retained pause", false, RequestVodRetainedPause("episode","season"))
    m.playingBridge = false
    ArrangeRetainedPause()
    RequestVodRetainedPause("episode","season")
    ApplyVodRetainedPauseNotice(m.video,"paused",4)
    check_value("Paused event inconsistent with current state is not proof", "pending", m.top.vodRetainedPauseStatus)
    m.video.state = "buffering"
    ApplyVodRetainedPauseNotice(m.video,"buffering",4)
    check_value("A buffering transition revokes pending retention", "idle", m.top.vodRetainedPauseStatus)
    ArrangeRetainedPause()
    m.top.visible = false
    RequestVodRetainedPause("episode","season")
    check_value("Presentation is not confirmed by the request", false, CanPresentVodRetainedPause("episode","season"))
    m.video.state = "paused"
    ApplyVodRetainedPauseNotice(m.video,"paused",4)
    check_value("Only the exact paused renderer is presentable", true, CanPresentVodRetainedPause("episode","season") and not CanPresentVodRetainedPause("episode","other"))
    check_value("Hidden renderer cannot resume", false, ResumeVodRetainedPause("episode","season"))
    m.top.visible = true
    check_value("Explicit resume changes control without replacing content", true, ResumeVodRetainedPause("episode","season") and m.video.control = "resume" and m.video.id = "current" and m.video.content <> invalid and m.top.vodRetainedPauseStatus = "idle")
    check_value("Repeated resume cannot reuse retired pause", false, ResumeVodRetainedPause("episode","season"))
    ArrangeRetainedPause()
    m.fixtureScope=invalid : m.vodWatchAttemptScope=invalid
    admitted=RequestVodRetainedPause("episode","season")
    m.video.state="paused" : m.top.visible=true
    ApplyVodRetainedPauseNotice(m.video,"paused",4)
    resumed=ResumeVodRetainedPause("episode","season")
    check_value("Direct technical context retains exact renderer without local scope",true,admitted and resumed and m.video.content<>invalid and m.video.control="resume")
    ArrangeRetainedPause()
    RequestVodRetainedPause("episode","season")
    m.fixtureCatalogContext="provider-b"
    m.video.state="paused"
    ApplyVodRetainedPauseNotice(m.video,"paused",4)
    check_value("Same scope replacement revokes pending pause",true,m.top.vodRetainedPauseStatus="idle" and not CanPresentVodRetainedPause("episode","season"))
    ArrangeRetainedPause()
    RequestVodRetainedPause("episode","season")
    m.video.state="paused" : m.top.visible=true
    ApplyVodRetainedPauseNotice(m.video,"paused",4)
    m.fixtureCatalogContext="provider-b"
    check_value("Same scope replacement denies resume",false,ResumeVodRetainedPause("episode","season"))
    ArrangeRetainedPause()
    m.vodPlaybackCatalogContext=invalid
    check_value("No playback technical context denies retained pause",false,RequestVodRetainedPause("episode","season"))
    print "FAILURES=";m.failures
end sub
