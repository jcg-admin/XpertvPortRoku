' Dobles únicamente de las fronteras de nodo, registro, UI y rutas multimedia.
function CurrentWatchScope() as Dynamic
    return m.fixtureScope
end function
function CurrentPortalCatalogContext() as Dynamic
    return m.fixtureCatalogContext
end function
function FixtureReturnNow() as Integer
    return 103
end function
function FakeWatchRegistry() as Object
    return m.registry
end function
function ProgressExists(key as String) as Boolean
    return m.raw <> ""
end function
function ProgressRead(key as String) as String
    return m.raw
end function
function ProgressWrite(key as String, raw as String) as Boolean
    m.raw = raw
    m.writes++
    return true
end function
function ProgressFlush() as Boolean
    return true
end function
function SameRenderer(other as Object) as Boolean
    return m.id = other.id
end function
function Renderer(id as String) as Object
    return {id:id,IsSameNode:SameRenderer,state:"playing",content:{identity:id},control:"play",playbackNoticeEpoch:4,position:81}
end function
function PlayerReturnCall(name as String,title as String,series as String) as Dynamic
    if name = "CommitVodReturnProgress"
        m.commitCount++
        m.commitBeforeStop = m.visible and m.control <> "stop"
        CommitVodReturnProgress(title,series)
    end if
    return true
end function
function ReadControl() as String
    return m.data
end function
sub SetFocus(value as Boolean)
    m.focus = value
end sub
function SafeStr(value as Dynamic) as String
    if value = invalid then return ""
    return value.ToStr()
end function
sub RecoveryCancel()
end sub
function IsCatAdult(category as Object) as Boolean
    return false
end function
sub RenderGrid()
    m.gridRenders++
end sub
sub RenderVodDetail()
    m.detailRenders++
end sub
sub FlashAV(message as String)
    m.feedback = message
end sub
sub SwitchVodVariantByIndex(index as Integer,audioLabel as Dynamic,approved as Boolean,dispatch as Object)
    ' Sólo se simula la resolución e instalación de la nueva ruta de red.
    m.routeDispatches++
    dispatch.accepted = true
end sub
sub ApplyAudioChoice(item as Object,approved as Boolean,dispatch as Object)
    m.audioDispatches++
    dispatch.accepted = true
end sub
sub RetireHomeVodNearEndNotice()
end sub
sub RetireVodEpisodeSeasonRequest()
end sub
sub RetireVodDetailWarning()
end sub
sub RetireRetainedEpisodeList()
end sub
sub ClearVodNearEndNotice()
end sub
sub ClearVodSeekIntent()
end sub
sub RetireVodAlternateProbeDeadline()
end sub
sub RetireOsdTimer()
end sub
sub ClearAvFeedback()
end sub
sub RetireVodWatchdog()
end sub
sub SetPlaybackUiState(value as String)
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
end sub
sub ArrangeJourney()
    m.fixtureScope = "v1:" + String(64,"a")
    m.vodWatchAttemptScope = m.fixtureScope
    m.fixtureCatalogContext="provider-a"
    m.vodPlaybackCatalogContext=m.fixtureCatalogContext
    m.vodPlaybackScope = m.fixtureScope
    m.registry = {raw:"",writes:0,Exists:ProgressExists,Read:ProgressRead,Write:ProgressWrite,Flush:ProgressFlush}
    m.top = {visible:true,vodContentId:"episode",vodSeriesContentId:"season",vodRetainedPauseStatus:"idle",displayMode:"fullscreen",SetFocus:SetFocus}
    m.player = {visible:true,control:"",vodContentId:"episode",vodSeriesContentId:"season",CallFunc:PlayerReturnCall,commitCount:0}
    m.lastVodPlaybackItem = {contentId:"episode"}
    m.lastVodPlaybackSeriesMode = true
    m.lastVodPlaybackSeriesId = "season"
    m.vodDetailItem = {contentId:"episode"}
    m.vodDetailMode = "episode"
    m.vodDetailOverlay = {visible:false}
    m.content = {visible:false}
    m.rail = {visible:false}
    m.liveCatOverlay = {}
    m.categories = []
    m.catIdx = 0
    m.closingPlayer = false
    m.detailRenders = 0
    m.gridRenders = 0
    m.video = Renderer("original")
    m.osd = {visible:false}
    m.liveOsd = {visible:false}
    m.osdMode = "vod"
    m.vodSourceInstalled = true
    m.vodPlaybackState = "PLAYBACK_PLAYING"
    m.rendererVodTitle = "episode"
    m.rendererVodSeries = "season"
    m.videoStateHasNoticeEpoch = true
    m.positionHasNoticeEpoch = true
    m.vodGen = 2
    m.liveGen = 1
    m.audioMenuPlaybackSerial = 3
    m.vodVariantIdx = 0
    m.vodUrlIdx = 0
    m.vodVariants = [{},{}]
    m.vodDeferredSourceChoice = invalid
    m.vodWatchProgressSample = invalid
    m.vodWatchProgressConfirmed = invalid
    m.vodWatchProgressLastWrite = invalid
    m.vodWatchReturned = invalid
    m.vodRetainedPause = invalid
    m.vodRetainedDetail = invalid
    m.bridgeUsed = false
    m.routeDispatches = 0
    m.audioDispatches = 0
    p = {contentId:"episode",seriesId:"season",generation:2,attempt:3,position:80,duration:120}
    ObserveVodWatchProgress(p,100)
    p.position = 81
    ObserveVodWatchProgress(p,101)
    p.position = 82
    ObserveVodWatchProgress(p,102)
end sub
sub Main()
    m.failures = 0
    ArrangeJourney()
    check_value("Confirmed advance has current owner and bounded write",true,m.registry.writes=1 and m.vodWatchProgressConfirmed.position=82)
    m.video.state = "paused"
    check_value("Queue quality keeps paused route",true,QueueVodPausedSourceChoice("quality",1) and m.routeDispatches=0)
    saved = m.vodDeferredSourceChoice
    ClosePlayer()
    check_value("Actual Home closes after committing exact origin",true,m.player.commitCount=1 and m.player.commitBeforeStop and m.player.control="stop")
    record = ParseJson(m.registry.raw)[0]
    check_value("Explicit return persists confirmed position not renderer snapshot",true,record.position=82 and record.completed<>true and record.contentId="episode" and record.seriesId="season" and m.registry.writes=2)
    check_value("Return consumes the confirmed attempt",true,m.vodWatchReturned.position=82 and m.vodWatchProgressConfirmed=invalid)
    OnControlChanged({data:m.player.control,GetData:ReadControl})
    check_value("Actual stop retires deferred choice and video",true,m.vodDeferredSourceChoice=invalid and m.video.content=invalid and m.vodGen=3)
    check_value("STOP does not duplicate forced return write",2,m.registry.writes)
    ClosePlayer()
    check_value("Repeated Home close does not commit again",1,m.player.commitCount)
    m.video = Renderer("successor")
    m.video.state="paused"
    m.vodSourceInstalled=true
    m.vodPlaybackState="PLAYBACK_PLAYING"
    m.vodDeferredSourceChoice = saved
    check_value("Retired quality callback cannot dispatch on successor",true,not ResumeDeferredVodSourceChoice() and m.routeDispatches=0)
    ArrangeJourney()
    check_value("Request retained pause before owned notice",true,RequestVodRetainedPause("episode","season"))
    m.video.state="paused"
    ApplyVodRetainedPauseNotice(m.video,"paused",4)
    check_value("Confirmed retained attempt remains resumable",true,CanPresentVodRetainedPause("episode","season") and m.top.vodRetainedPauseStatus="paused")
    m.vodRetainedDetail={phase:"paused",contentId:"episode",seriesId:"season"}
    ClosePlayer()
    OnControlChanged({data:m.player.control,GetData:ReadControl})
    check_value("Retained close revokes both owners and prevents stale resume",true,m.vodRetainedDetail=invalid and m.vodRetainedPause=invalid and not ResumeVodRetainedPause("episode","season") and m.top.vodRetainedPauseStatus="idle")
    check_value("Retained close persisted only the existing confirmed position",true,ParseJson(m.registry.raw)[0].position=82 and m.registry.writes=2)
    ArrangeJourney()
    m.video.state="paused"
    check_value("Owned paused audio choice is queued before context changes",true,QueueVodPausedSourceChoice("tsidx",1,{item:{kind:"tsidx",idx:1},pid:"101"}) and m.vodDeferredSourceChoice <> invalid and m.audioDispatches=0)
    m.fixtureScope = "v1:" + String(64,"b")
    ClosePlayer()
    OnControlChanged({data:m.player.control,GetData:ReadControl})
    check_value("Changed context does not publish former owner's progress",true,m.registry.writes=1 and ParseJson(m.registry.raw)[0].position=81)
    check_value("Scope retirement cannot launch deferred audio",true,m.vodDeferredSourceChoice=invalid and m.audioDispatches=0 and m.video.content=invalid)
    ArrangeJourney()
    m.video.state = "buffering"
    m.video.position = 99
    ClosePlayer()
    check_value("Explicit return during buffering saves last confirmed progress",true,m.registry.writes=2 and ParseJson(m.registry.raw)[0].position=82)
    OnControlChanged({data:m.player.control,GetData:ReadControl})
    check_value("Buffering return followed by STOP consumes only one saved sample",true,m.registry.writes=2 and m.video.content=invalid and m.vodWatchProgressConfirmed=invalid)
    ArrangeJourney()
    m.video.state = "buffering"
    m.video.position = 99
    m.fixtureScope = "v1:" + String(64,"b")
    ClosePlayer()
    OnControlChanged({data:m.player.control,GetData:ReadControl})
    check_value("Buffering return after context retirement cannot write",true,m.registry.writes=1 and ParseJson(m.registry.raw)[0].position=81)
    ArrangeJourney()
    m.video.state = "buffering"
    m.video.position = 99
    m.pendingVodSeek = 99
    ClosePlayer()
    OnControlChanged({data:m.player.control,GetData:ReadControl})
    check_value("Pending seek cannot manufacture return progress",true,m.registry.writes=1 and ParseJson(m.registry.raw)[0].position=81)
    if CheckTerminalReturn() then CheckTerminalReturnJourney()
    print "FAILURES=";m.failures
end sub

sub CheckTerminalReturnJourney()
    ArrangeJourney()
    m.video.state = "error"
    m.video.position = 99
    m.vodPlaybackState = "PLAYBACK_FAILED"
    ClosePlayer()
    check_value("Return from mature error preserves only confirmed progress",true,m.registry.writes=2 and ParseJson(m.registry.raw)[0].position=82)
    OnControlChanged({data:m.player.control,GetData:ReadControl})
    check_value("Failed renderer return consumes the existing sample once",true,m.registry.writes=2 and m.vodWatchProgressConfirmed=invalid and m.video.content=invalid)
    ArrangeJourney()
    m.video.state = "error"
    m.vodPlaybackState = "PLAYBACK_FAILED"
    m.audioMenuPlaybackSerial += 1
    ClosePlayer()
    OnControlChanged({data:m.player.control,GetData:ReadControl})
    check_value("Retired error owner cannot save prior attempt",true,m.registry.writes=1 and ParseJson(m.registry.raw)[0].position=81)
    ArrangeJourney()
    m.video.state = "error"
    m.vodPlaybackState = "PLAYBACK_FAILED"
    m.fixtureScope = "v1:" + String(64,"b")
    ClosePlayer()
    OnControlChanged({data:m.player.control,GetData:ReadControl})
    check_value("Retired context cannot save a terminal sample",true,m.registry.writes=1 and ParseJson(m.registry.raw)[0].position=81)
    ArrangeJourney()
    m.video.state = "error"
    m.vodPlaybackState = "PLAYBACK_FAILED"
    m.vodWatchProgressConfirmed = invalid
    ClosePlayer()
    OnControlChanged({data:m.player.control,GetData:ReadControl})
    check_value("Unconfirmed failed renderer cannot manufacture return progress",true,m.registry.writes=1 and ParseJson(m.registry.raw)[0].position=81)
end sub
