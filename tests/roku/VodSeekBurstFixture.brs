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
    m.vodPostSeekSample=invalid
    m.vodRetryProgress=invalid
    m.observed=0
end sub
sub Main()
    m.failures=0
    m.seekRegistry = {raw:invalid,rejectWrite:false,rejectFlush:false,Exists:SeekRegistryExists,Read:SeekRegistryRead,Write:SeekRegistryWrite,Delete:SeekRegistryDelete,Flush:SeekRegistryFlush}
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
    if CheckPostSeekObservation() then CheckPostSeekAdvance()
    if CheckPostSeekObservation() then CheckNearEndSeekBurst()
    if CheckPostSeekSwitch() then CheckSourceSwitchAfterLanding()
    if CheckSeekIntervals() then CheckSeekIntervalCommands()
    if CheckSeekIntervalStorage() then CheckSeekIntervalRegistry()
    print "FAILURES=";m.failures
end sub

function FakeSeekIntervalRegistry() as Dynamic
    return m.seekRegistry
end function
function SeekRegistryExists(key as String) as Boolean
    return key="seek_interval_seconds" and m.raw<>invalid
end function
function SeekRegistryRead(key as String) as String
    return m.raw
end function
function SeekRegistryWrite(key as String, value as String) as Boolean
    if key<>"seek_interval_seconds" or m.rejectWrite then return false
    m.raw=value
    return true
end function
function SeekRegistryDelete(key as String) as Boolean
    if key<>"seek_interval_seconds" then return false
    m.raw=invalid
    return true
end function
function SeekRegistryFlush() as Boolean
    return m.rejectFlush<>true
end function
sub CheckSeekIntervalCommands()
    for each item in [{raw:"10",delta:10},{raw:"15",delta:15},{raw:"30",delta:30},{raw:"60",delta:60},{raw:"30seconds",delta:15}]
        m.seekRegistry.raw=item.raw
        ArrangeSeek()
        m.video.position=60
        m.video.duration=180
        SendSeek("seekfwd")
        check_value("Selected forward step "+item.raw,60+item.delta,m.video.seek)
        ArrangeSeek()
        m.video.position=90
        SendSeek("seekback")
        check_value("Selected backward step "+item.raw,90-item.delta,m.video.seek)
    end for
    m.seekRegistry.raw="60"
    ArrangeSeek()
    m.video.position=100
    m.video.state="paused"
    m.video.control="pause"
    SendSeek("seekfwd")
    check_value("Selected seek is clamped without resuming",true,m.video.seek=118 and m.video.control="pause")
    ArrangeSeek()
    SendSeek("seekback")
    check_value("Selected rewind clamps at zero",0,m.video.seek)
    m.seekRegistry.raw="10"
    ArrangeSeek()
    SendSeek("seekfwd")
    m.seekRegistry.raw="30"
    SendSeek("seekfwd")
    check_value("New preference applies to the next owned pending step",60,m.video.seek)
    ArrangeSeek()
    m.osdMode="live"
    SendSeek("seekfwd")
    check_value("Live cannot seek with the local VOD preference",invalid,m.video.seek)
end sub
sub CheckSeekIntervalRegistry()
    m.seekRegistry.raw=invalid
    check_value("Missing local key defaults to fifteen",15,SeekIntervalPreference())
    m.seekRegistry.raw="060"
    check_value("Noncanonical stored value defaults to fifteen",15,SeekIntervalPreference())
    check_value("Unsupported integer cannot be saved",false,SaveSeekIntervalPreference(45))
    check_value("Noninteger input cannot be coerced into admitted enum",false,SaveSeekIntervalPreference(30.5))
    check_value("String input cannot be coerced into admitted enum",false,SaveSeekIntervalPreference("30"))
    check_value("Valid step persists and reads back",true,SaveSeekIntervalPreference(30) and SeekIntervalPreference()=30)
    m.seekRegistry.rejectWrite=true
    check_value("Rejected write leaves prior step",true,not SaveSeekIntervalPreference(60) and SeekIntervalPreference()=30)
    m.seekRegistry.rejectWrite=false
    m.seekRegistry.rejectFlush=true
    check_value("Failed flush restores prior step",true,not SaveSeekIntervalPreference(10) and SeekIntervalPreference()=30)
    m.seekRegistry.raw=invalid
    check_value("Failed first save does not leave changed preference",true,not SaveSeekIntervalPreference(60) and SeekIntervalPreference()=15)
    m.seekRegistry=invalid
    check_value("Unavailable storage defaults without accepting write",true,SeekIntervalPreference()=15 and not SaveSeekIntervalPreference(60))
end sub

sub CheckPostSeekAdvance()
    ArrangeSeek()
    SendSeek("seekfwd")
    DeliverPosition(35)
    DeliverPosition(35)
    check_value("Duplicate landing cannot confirm native retry progress",true,m.vodRetryProgress=invalid and m.observed=0)
    DeliverPosition(36)
    check_value("Following advance confirms exact current position",true,m.vodRetryProgress.position=36)
    for each waitState in ["paused","buffering"]
        ArrangeSeek()
        m.video.state=waitState
        m.video.control=waitState
        SendSeek("seekfwd")
        DeliverPosition(35)
        DeliverPosition(36)
        m.video.state="playing"
        DeliverPosition(36)
        check_value(waitState + " position readback is not playback advance after resume",true,m.vodRetryProgress=invalid and m.observed=0 and m.video.control=waitState)
        DeliverPosition(37)
        check_value(waitState + " recovery accepts owned advance",true,m.vodRetryProgress.position=37)
    end for
    ArrangeSeek()
    SendSeek("seekfwd")
    m.vodManualSeek.issuedAt=CreateObject("roDateTime").AsSeconds()-4
    DeliverPosition(21)
    DeliverPosition(21)
    check_value("Repeated expired seek observation cannot seed retry progress",true,m.vodRetryProgress=invalid and m.observed=0)
    DeliverPosition(22)
    check_value("Natural advancement after expiration can seed current progress",true,m.vodRetryProgress.position=22)
    ArrangeSeek()
    SendSeek("seekfwd")
    DeliverPosition(35)
    m.audioMenuPlaybackSerial++
    DeliverPosition(10)
    check_value("Previous attempt post-seek sample cannot block successor observations",true,m.vodRetryProgress.position=10 and m.vodRetryProgress.attempt=m.audioMenuPlaybackSerial)
end sub

sub CheckSourceSwitchAfterLanding()
    ArrangeSeek()
    DeliverPosition(20)
    SendSeek("seekfwd")
    DeliverPosition(35)
    DeliverPosition(35)
    check_value("Quality or TS audio successor uses last confirmed time after landing",20,VodSourceSwitchPosition())
    DeliverPosition(36)
    check_value("A source change can use actual post-seek advance",36,VodSourceSwitchPosition())
end sub

sub CheckNearEndSeekBurst()
    for each waitState in ["paused","buffering"]
        ArrangeSeek()
        m.video.state=waitState
        m.video.control=waitState
        m.video.position=110
        SendSeek("seekfwd")
        check_value(waitState + " seek clamps to last safe position",118,m.video.seek)
        SendSeek("seekfwd")
        check_value(waitState + " repeated forward at the clamp preserves target and intent",true,m.video.seek=118 and m.vodManualSeek.target=118 and m.video.control=waitState)
        SendSeek("seekback")
        check_value(waitState + " reversal uses pending destination without resuming",true,m.video.seek=103 and m.video.control=waitState)
    end for
end sub
