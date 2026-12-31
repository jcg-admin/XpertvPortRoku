function SameNoticeNode(other as Object) as Boolean
    return m.id=other.id
end function
function NoticeNode() as Object
    return m.node
end function
function NoticeData() as Dynamic
    return m.data
end function
function NoticeInfo() as Object
    return {playbackNoticeEpoch:m.epoch}
end function
function CurrentWatchScope() as Dynamic
    return m.scope
end function
function IsWatchScope(scope as Dynamic) as Boolean
    return scope="fixture-scope"
end function
function VodNextEpisodeMode() as String
    return m.mode
end function
sub SaveVodWatchProgress(progress as Object, now as Integer, terminal as Boolean)
end sub
sub FinalizeVodWatchProgress(state as String, now as Integer)
end sub
sub AutoSelectSpanishAudio()
end sub
sub RenderSubAt(position as Dynamic)
end sub
sub RetireVodWatchdog()
    m.vodWatchTimer=invalid
end sub
sub ArmVodWatchdog(kind as String)
    m.vodWatchTimer={watchKind:kind,vodGeneration:m.vodGen,playbackAttempt:m.audioMenuPlaybackSerial}
    if kind="buffering" then m.vodRebufferPosition=m.video.position
end sub
sub SetVodPlaybackState(state as String)
    m.vodPlaybackState=state
end sub
sub SetPlaybackUiState(state as String)
end sub
sub ShowOSD()
end sub
sub FlashAV(message as String)
end sub
sub CapturePlaybackError()
end sub
sub SyncVodDurationFromVideo()
    m.vodDuration=m.video.duration
end sub
sub ArrangeNearEnd()
    m.subLangIdx = -1
    m.subCues = []
    m.scope="fixture-scope"
    m.mode="ask"
    m.vodNextEpisodeProjectionEnabled=true
    m.osdMode="vod"
    m.vodSourceInstalled=true
    m.vodPlaybackState="PLAYBACK_PLAYING"
    m.vodGen=5
    m.audioMenuPlaybackSerial=6
    m.vodWatchAttemptScope=m.scope
    m.rendererVodTitle="episode"
    m.rendererVodSeries="season"
    m.top={id:"player",IsSameNode:SameNoticeNode,visible:true,displayMode:"fullscreen",vodContentId:"episode",vodSeriesContentId:"season",episodeNavigation:{epoch:8,contentId:"episode",seriesId:"season",nextId:"next",nextSeriesId:"season",nextPending:false},vodNextEpisodeNotice:{},state:"playing"}
    m.video={id:"video",IsSameNode:SameNoticeNode,playbackNoticeEpoch:12,position:85,duration:100,state:"playing",content:{},control:"play"}
    m.videoStateHasNoticeEpoch=true
    m.positionHasNoticeEpoch=true
    m.vodWatchPriorDuration=invalid
    m.vodWatchProgressConfirmed=invalid
    m.vodWatchProgressSample=invalid
    m.vodWatchTimer=invalid
    m.vodManualSeek=invalid
    m.vodRetrySeek=invalid
    m.pendingVodSeek=0
    m.vodStartupSeekAnchor=invalid
    m.vodStartupRetainedPosition=invalid
    m.playingVod=false
    m.playingBridge=false
    m.bridgeUsed=false
    m.vodIgnoreTerminal=false
    m.menuOpen=false
    m.osd={visible:false}
    m.previousVideoState="playing"
    m.playStartedAt=0
    m.autoAudioPicked=true
end sub
sub NoticePosition(position as Dynamic, epoch = 12 as Integer)
    m.video.position=position
    OnPosition({node:m.video,data:position,epoch:epoch,GetRoSGNode:NoticeNode,GetData:NoticeData,GetInfo:NoticeInfo})
end sub
sub NoticeState(state as String)
    m.video.state=state
    OnVideoState({node:m.video,data:state,epoch:12,GetRoSGNode:NoticeNode,GetData:NoticeData,GetInfo:NoticeInfo})
end sub
sub ConfirmNearEnd()
    NoticePosition(89)
    NoticePosition(90)
end sub
function HasNotice() as Boolean
    return m.top.vodNextEpisodeNotice.Count()>0
end function
sub Main()
    m.failures=0
    ArrangeNearEnd()
    NoticePosition(90)
    check_value("Single position is not confirmation",false,HasNotice())
    ArrangeNearEnd()
    NoticePosition(88)
    NoticePosition(89)
    check_value("Confirmed progress outside ten seconds stays hidden",false,HasNotice())
    NoticePosition(90)
    check_value("Current confirmed player emits exact next destination at ten seconds",true,HasNotice() and m.top.vodNextEpisodeNotice.remainingSeconds=10 and m.top.vodNextEpisodeNotice.targetId="next" and m.top.vodNextEpisodeNotice.epoch=8)
    NoticePosition(91)
    check_value("Countdown follows observed media position",9,m.top.vodNextEpisodeNotice.remainingSeconds)
    NoticePosition(80)
    check_value("Observed rewind hides notice",false,HasNotice())
    ArrangeNearEnd()
    ConfirmNearEnd()
    SeekBy(-15)
    check_value("Explicit seek clears notice before a new sample",false,HasNotice())
    ArrangeNearEnd()
    ConfirmNearEnd()
    NoticeState("paused")
    check_value("Native pause hides notice",false,HasNotice())
    ArrangeNearEnd()
    ConfirmNearEnd()
    NoticeState("buffering")
    check_value("Native buffering hides notice",false,HasNotice())
    ArrangeNearEnd()
    m.top.episodeNavigation.nextPending=true
    m.top.episodeNavigation.nextId=""
    ConfirmNearEnd()
    check_value("Pending season without admitted child stays hidden",false,HasNotice())
    ArrangeNearEnd()
    m.mode="off"
    ConfirmNearEnd()
    check_value("Disabled next episode preference stays hidden",false,HasNotice())
    ArrangeNearEnd()
    m.vodWatchPriorDuration=100
    ConfirmNearEnd()
    check_value("Retained previous duration is not new evidence",false,HasNotice())
    ArrangeNearEnd()
    NoticePosition(89)
    NoticePosition(90,11)
    check_value("Retired position notice cannot publish countdown",false,HasNotice())
    ArrangeNearEnd()
    ConfirmNearEnd()
    m.scope="changed"
    if CheckNearEndProjection() then
        check_value("Click getter rejects changed scope",invalid,GetVodNextEpisodeNotice())
        m.scope="fixture-scope"
        m.audioMenuPlaybackSerial++
        check_value("Click getter rejects changed renderer attempt",invalid,GetVodNextEpisodeNotice())
    end if
    if CheckNearEndRebuffer()
        ArrangeNearEnd()
        ConfirmNearEnd()
        NoticeState("buffering")
        NoticePosition(91)
        NoticeState("playing")
        NoticePosition(91)
        check_value("Buffered position replay cannot restore the pre-end notice",false,HasNotice())
        NoticePosition(92)
        check_value("New owned playing advance restores the observed countdown",true,HasNotice() and m.top.vodNextEpisodeNotice.remainingSeconds=8)
    end if
    if CheckCaptionStateOwnership() then CheckCaptionStateTransitions()
    print "FAILURES=";m.failures
end sub

sub CheckCaptionStateTransitions()
    ArrangeNearEnd()
    m.subLabel = {text:""}
    m.subShadow = {text:""}
    m.subGroup = {visible:false}
    m.subLangIdx = 0
    m.subCueIdx = 0
    m.subOffset = 0
    m.subCues = [{s:89,e:95,t:"Actual"}]
    NoticePosition(90)
    check_value("Observed caption starts visible", true,m.subLabel.text = "Actual" and m.subGroup.visible)
    m.video.state = "buffering"
    OnVideoState({node:m.video,data:"buffering",epoch:11,GetRoSGNode:NoticeNode,GetData:NoticeData,GetInfo:NoticeInfo})
    check_value("Retired state cannot clear current caption", "Actual",m.subLabel.text)
    NoticeState("buffering")
    check_value("Buffering notice clears caption without a position event", true,m.subLabel.text = "" and m.subShadow.text = "" and not m.subGroup.visible)
    check_value("Buffering retains the selected cue resource", true,m.subLangIdx = 0 and m.subCues.Count() = 1)
    NoticeState("playing")
    check_value("Playing notice alone cannot restore an unconfirmed caption", "",m.subLabel.text)
    NoticePosition(91)
    check_value("Confirmed playing progression restores caption", "Actual",m.subLabel.text)
    NoticeState("paused")
    check_value("Pause preserves a confirmed frame caption", "Actual",m.subLabel.text)
    NoticeState("finished")
    check_value("Finish clears caption without a position event", true,m.subLabel.text = "" and m.subShadow.text = "" and not m.subGroup.visible)
end sub
