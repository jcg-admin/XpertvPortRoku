function SafeStr(value as Dynamic) as String
    if value = invalid then return ""
    return value.ToStr()
end function
function PcBridge_LoadHost() as String
    return m.host
end function
function ObserveField(field as String, callback as String) as Boolean
    m.callback = callback
    return m.refuseObserver <> true
end function
function CreateVideoBridgeTask() as Dynamic
    m.constructors = m.constructors + 1
    if not m.hasBridge then return invalid
    return {ObserveField:ObserveField, control:"", refuseObserver:m.rejectBridgeObserver}
end function
sub RetireVodSelection()
    m.bridgeUsed = false
    m.bridgeTask = invalid
end sub
sub SetVodPlaybackState(value as String)
    m.videoState = value
end sub
sub SetPlaybackUiState(value as String)
    m.uiState = value
end sub
sub FlashAV(value as String)
    m.flash = value
end sub
sub Main()
    m.failures = 0
    m.constructors = 0
    m.host = ""
    m.hasBridge = false
    m.top = {channelName:"Fixture title"}
    m.vodGen = 3
    m.pendingVodSeek = 19
    variant = {urls:["https://fixture.invalid/start"],headers:{},urlHeaders:[],audioInfo:""}
    TryStartVodViaBridge(variant)
    check_value("Unconfigured optional Bridge does not construct a task", 0, m.constructors)
    m.host = "fixture.invalid:8787"
    phase = "run-phase"
    if phase <> "stop-red"
        TryStartVodViaBridge(variant)
        check_value("Unavailable composition never claims Bridge playback", true, not m.bridgeUsed and m.top.state = "nocodec" and m.videoState = "PLAYBACK_FAILED")
        check_value("Unavailable composition does not consume a pending seek", 19, m.pendingVodSeek)
    end if
    if phase <> "start-red"
        m.bridgeSessionHost = "fixture.invalid:8787"
        m.bridgeSid = "fixture-session"
        StopPcBridge()
        check_value("Unavailable stop still retires local ownership", true, m.bridgeSessionHost = "" and m.bridgeSid = "" and m.bridgeStopTask = invalid)
    end if
    m.hasBridge = true
    TryStartVodViaBridge(variant)
    check_value("Optional Bridge still launches the session", true, m.bridgeTask.action = "session" and m.bridgeTask.generation = 3 and m.bridgeTask.control = "RUN")
    check_value("Optional Bridge receives the same seek position", 19, m.bridgeTask.payload.startSec)
    m.bridgeSessionHost = "fixture.invalid:8787"
    m.bridgeSid = "fixture-session"
    m.host = "changed.invalid:8787"
    StopPcBridge()
    check_value("Optional Bridge stop retains the original host and SID", true, m.bridgeStopTask.bridgeHost = "fixture.invalid:8787" and m.bridgeStopTask.payload.sid = "fixture-session" and m.bridgeStopTask.control = "RUN")
    if phase = "owner-red" or phase = "green" or phase = "bounded" or Left(phase, 9) = "observer-"
        priorConstructors = m.constructors
        m.bridgeSid = "unbound-session"
        StopPcBridge()
        check_value("A saved host does not supply missing owner identity", priorConstructors, m.constructors)
        priorConstructors = m.constructors
        m.bridgeSessionHost = "fixture.invalid:8787"
        StopPcBridge()
        check_value("A missing SID does not stop the host globally", priorConstructors, m.constructors)
        check_value("Incomplete identities still retire locally", true, m.bridgeSid = "" and m.bridgeSessionHost = "")
    end if
    if phase = "bounded"
        m.vodRetrySeek = { generation:3, position:45 }
        TryStartVodViaBridge(variant)
        check_value("Unbound historical ticket becomes only the Bridge start offset", true, m.bridgeTask.payload.startSec = 45 and m.pendingVodSeek = 0 and m.vodRetrySeek = invalid)
        TryStartVodViaBridge(variant)
        check_value("A consumed ticket cannot start Bridge at the same offset twice", 0, m.bridgeTask.payload.startSec)
        m.vodRetrySeek = { generation:3, position:45, attempt:6 }
        TryStartVodViaBridge(variant)
        check_value("A ticket bound to an earlier native source cannot offset Bridge", 0, m.bridgeTask.payload.startSec)
    end if
    if Left(phase, 9) = "observer-"
        m.rejectBridgeObserver = true
        m.pendingVodSeek = 31
        TryStartVodViaBridge(variant)
        check_value("A session is not started if its result cannot be observed", true, m.bridgeTask = invalid and m.bridgeUsed <> true)
        check_value("Rejected setup reports failure and preserves seek", true, m.videoState = "PLAYBACK_FAILED" and m.uiState = "nocodec" and m.pendingVodSeek = 31)
    end if
    print "FAILURES=";m.failures
end sub
