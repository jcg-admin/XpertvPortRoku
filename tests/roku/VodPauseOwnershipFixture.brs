function SameVideo(other as Object) as Boolean
    return m.id=other.id
end function
function EventNode() as Object
    return m.node
end function
function EventData() as String
    return m.data
end function
function EventInfo() as Object
    return {playbackNoticeEpoch:m.epoch}
end function
sub SendPauseToggle()
    OnTransport({data:"playpause",GetData:EventData})
end sub
sub DeliverState(state as String, epoch as Integer)
    m.video.state=state
    OnVideoState({node:m.video,data:state,epoch:epoch,GetRoSGNode:EventNode,GetData:EventData,GetInfo:EventInfo})
end sub
sub ShowOSD()
end sub
sub FlashAV(message as String)
    m.notice=message
    m.flashes++
end sub
sub RetireVodWatchdog()
    m.vodWatchTimer = invalid
end sub
sub ArmVodWatchdog(kind as String)
    m.armRequests.Push(kind)
    m.vodWatchTimer = {watchKind:kind,vodGeneration:m.vodGen,playbackAttempt:m.audioMenuPlaybackSerial}
end sub
sub SetVodPlaybackState(state as String)
    m.vodPlaybackState=state
end sub
sub AutoSelectSpanishAudio()
end sub
sub SetPlaybackUiState(state as String)
end sub
sub ArrangePause()
    m.video={id:"current",IsSameNode:SameVideo,playbackNoticeEpoch:4,state:"playing",position:30,content:{},control:"play"}
    m.top={displayMode:"fullscreen",state:"playing"}
    m.osd={visible:false}
    m.osdMode="vod"
    m.vodSourceInstalled=true
    m.vodIgnoreTerminal=false
    m.playingVod=false
    m.playingBridge=false
    m.bridgeUsed=false
    m.vodPlaybackState="PLAYBACK_PLAYING"
    m.vodGen=5
    m.audioMenuPlaybackSerial=6
    m.vodRetryProgress={generation:5,attempt:6,position:30}
    m.vodWatchTimer=invalid
    m.armRequests=[]
    m.videoStateHasNoticeEpoch=true
    m.menuOpen=false
    m.uiPaused=false
    m.vodPauseIntent=invalid
    m.notice=""
    m.flashes=0
    m.playStartedAt=0
    m.previousVideoState="playing"
end sub
sub Main()
    m.failures=0
    ArrangePause()
    SendPauseToggle()
    check_value("Physical toggle requests pause without confirming it",true,m.video.control="pause" and not m.uiPaused and m.flashes=0)
    m.video.control="fixture-marker"
    SendPauseToggle()
    check_value("Repeated pending command does not send another pause", "fixture-marker",m.video.control)
    DeliverState("paused",3)
    check_value("Retired epoch cannot acknowledge requested pause",true,not m.uiPaused and m.flashes=0)
    DeliverState("paused",4)
    check_value("Current native pause confirms once",true,m.uiPaused and m.notice="Pausa" and m.flashes=1)
    DeliverState("paused",4)
    check_value("Duplicate pause notice cannot repeat feedback",1,m.flashes)
    SendPauseToggle()
    check_value("Physical resume does not claim playback before notice",true,m.video.control="resume" and m.uiPaused and m.flashes=1)
    DeliverState("playing",4)
    check_value("Current playing notice confirms resume",true,not m.uiPaused and m.notice="Reproduciendo" and m.flashes=2)
    check_value("Established playback does not request a startup deadline on resume",0,m.armRequests.Count())
    ArrangePause()
    m.video.state="none"
    SendPauseToggle()
    check_value("Unknown VOD state cannot accept a speculative toggle","play",m.video.control)
    ArrangePause()
    SendPauseToggle()
    m.audioMenuPlaybackSerial++
    m.video.control="fixture-marker"
    SendPauseToggle()
    check_value("New attempt is not blocked by retired pending command","pause",m.video.control)
    ArrangePause()
    m.vodRetryProgress=invalid
    SendPauseToggle()
    DeliverState("paused",4)
    SendPauseToggle()
    DeliverState("playing",4)
    check_value("Unconfirmed playback resume requests one owned startup deadline",true,m.armRequests.Count()=1 and m.armRequests[0]="startup" and m.vodWatchTimer.vodGeneration=m.vodGen and m.vodWatchTimer.playbackAttempt=m.audioMenuPlaybackSerial)
    print "FAILURES=";m.failures
end sub
