function SameVideo(other as Object) as Boolean
    return m.id=other.id
end function
function PositionNode() as Object
    return m.node
end function
function PositionData() as Dynamic
    return m.position
end function
function TransportData() as String
    return m.command
end function
sub SendSeek(command as String)
    OnTransport({command:command,GetData:TransportData})
end sub
sub DeliverPosition(value as Dynamic)
    m.video.position=value
    OnPosition({node:m.video,position:value,GetRoSGNode:PositionNode,GetData:PositionData})
end sub
sub SyncVodDurationFromVideo()
    m.vodDuration=m.video.duration
end sub
sub ShowOSD()
end sub
sub RenderSubAt(position as Dynamic)
end sub
sub ObserveVodWatchProgress(progress as Object, now as Integer)
    m.observed++
end sub
sub AutoSelectSpanishAudio()
end sub
function SafeStr(value as Dynamic) as String
    if value=invalid then return ""
    return value.ToStr()
end function
sub ArrangeSeek()
    m.osdMode="vod"
    m.vodSourceInstalled=true
    m.vodPlaybackState="PLAYBACK_PLAYING"
    m.video={id:"current",IsSameNode:SameVideo,position:20,duration:120,state:"playing",content:{},control:"play"}
    m.top={displayMode:"fullscreen",vodContentId:"movie",vodSeriesContentId:""}
    m.vodGen=5
    m.audioMenuPlaybackSerial=6
    m.rendererVodTitle="movie"
    m.rendererVodSeries=""
    m.osd={visible:false}
    m.menuOpen=false
    m.autoAudioPicked=true
    m.vodManualSeek=invalid
    m.vodRetryProgress=invalid
    m.observed=0
end sub
sub Main()
    m.failures=0
    ArrangeSeek()
    SendSeek("seekfwd")
    check_value("First physical shortcut requests observed position plus step",35,m.video.seek)
    SendSeek("seekfwd")
    check_value("Second pending shortcut accumulates from destination",50,m.video.seek)
    SendSeek("seekback")
    check_value("Reverse shortcut adjusts pending destination not stale position",35,m.video.seek)
    check_value("Position and playback control remain observed",true,m.video.position=20 and m.video.control="play")
    DeliverPosition(21)
    check_value("Intermediate old position cannot confirm seek progress",true,m.vodRetryProgress=invalid and m.observed=0)
    DeliverPosition(35)
    check_value("Landing itself does not confirm playback advance",true,m.vodRetryProgress=invalid and m.observed=0)
    DeliverPosition(36)
    check_value("Next observed advance is eligible for current progress",true,m.vodRetryProgress<>invalid and m.vodRetryProgress.position=36 and m.observed=1)
    SendSeek("seekback")
    SendSeek("seekback")
    check_value("Repeated backward steps accumulate while playing",6,m.video.seek)
    ArrangeSeek()
    SendSeek("seekfwd")
    SendSeek("seekback")
    check_value("Opposite command can return to observed origin despite outstanding seek",20,m.video.seek)
    ArrangeSeek()
    m.video.state="paused"
    m.video.control="pause"
    SendSeek("seekfwd")
    SendSeek("seekfwd")
    check_value("Paused burst does not resume playback",true,m.video.seek=50 and m.video.control="pause")
    m.audioMenuPlaybackSerial++
    SendSeek("seekfwd")
    check_value("Successor attempt starts from its own observed position",35,m.video.seek)
    ArrangeSeek()
    SendSeek("seekfwd")
    m.vodManualSeek.issuedAt=CreateObject("roDateTime").AsSeconds()-4
    SendSeek("seekfwd")
    check_value("Expired target cannot accumulate a later unrelated shortcut",35,m.video.seek)
    ArrangeSeek()
    SendSeek("seekfwd")
    m.vodManualSeek.issuedAt=CreateObject("roDateTime").AsSeconds()-4
    DeliverPosition(21)
    check_value("Expiry notice does not fabricate confirmed progress",true,m.vodRetryProgress=invalid and m.vodManualSeek=invalid)
    print "FAILURES=";m.failures
end sub
