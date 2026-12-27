function ReadBridgeTimeoutNode() as Object
    return m.node
end function
function ReadBridgeTimeoutData() as Object
    return m.data
end function
function MatchBridgeTimeoutNode(other as Object) as Boolean
    return m.key = other.key
end function
sub DropBridgeTimeoutObserver(field as String)
    m.removed.Push(field)
end sub
function BridgeTimeoutNotice(node as Object, data = invalid as Dynamic) as Object
    return { node:node, data:data, GetRoSGNode:ReadBridgeTimeoutNode, GetData:ReadBridgeTimeoutData }
end function
function BridgeTimeoutNode(key as String) as Object
    return { key:key, IsSameNode:MatchBridgeTimeoutNode, UnobserveField:DropBridgeTimeoutObserver, removed:[] }
end function
function CreateVideoBridgeTask() as Object
    t = BridgeTimeoutNode("retire")
    m.closes.Push(t)
    return t
end function
function SafeStr(value as Dynamic) as String
    if value = invalid then return ""
    return value.ToStr()
end function
sub SetVodPlaybackState(value as String)
    m.vodPlaybackState = value
end sub
sub SetPlaybackUiState(value as String)
    m.ui = value
end sub
sub StopTsProxy()
end sub
sub StopVodDurTask()
end sub
sub FlashAV(message as String)
end sub
sub PlayUrl(url as String, headers as Dynamic, isLive as Boolean, format as String)
    m.launches.Push(url)
end sub
sub SetBridgeTimeoutScene()
    m.osdMode = "vod"
    m.vodGen = 2
    m.audioMenuPlaybackSerial = 9
    m.vodPlaybackState = "PLAYBACK_LOADING"
    m.video = { content:{}, state:"buffering" }
    m.top = {}
    m.playingBridge = false
    m.bridgeUsed = false
    m.bridgeTask = invalid
    m.bridgeSid = ""
    m.bridgeSessionHost = ""
    m.vodWatchTimer = BridgeTimeoutNode("timer")
    m.vodWatchTimer.vodGeneration = 2
    m.vodWatchTimer.playbackAttempt = 9
    m.vodWatchTimer.watchKind = "startup"
end sub
sub DeliverBridgeSession(host as String, sid as String)
    t = BridgeTimeoutNode(sid)
    t.bridgeHost = host
    m.bridgeUsed = true
    m.bridgeTask = t
    OnBridgeSessionResult(BridgeTimeoutNotice(t, { generation:2, ok:true, playUrl:"fixture-bridge", sid:sid }))
end sub
sub Main()
    m.failures = 0
    m.closes = []
    m.launches = []
    SetBridgeTimeoutScene()
    DeliverBridgeSession("fixture-previous-host", "sid-previous")
    m.configuredBridgeHost = "fixture-unrelated-preference"
    check_value("Response installs Bridge and releases its request", true, m.bridgeTask = invalid and m.playingBridge and m.launches.Count() = 1)
    timer = m.vodWatchTimer
    OnVodWatchdog(BridgeTimeoutNotice(timer))
    retiring = m.bridgeStopTask
    correctClose = false
    if retiring <> invalid
        correctClose = retiring.action = "stop" and retiring.control = "RUN" and retiring.bridgeHost = "fixture-previous-host" and retiring.payload.sid = "sid-previous" and m.closes.Count() = 1
    end if
    check_value("Install timeout requests one stop on the installed host and SID", true, correctClose)
    check_value("Timeout ends local Bridge ownership", true, m.bridgeSid = "" and m.bridgeSessionHost = "" and not m.playingBridge and not m.bridgeUsed)
    OnVodWatchdog(BridgeTimeoutNotice(timer))
    check_value("Duplicate fire cannot send a second Bridge stop", 1, m.closes.Count())
    SetBridgeTimeoutScene()
    DeliverBridgeSession("fixture-next-host", "sid-next")
    if retiring <> invalid then retiring.result = { ok:true }
    check_value("Successor installs separately from the unobserved old stop result", true, m.bridgeSid = "sid-next" and m.bridgeSessionHost = "fixture-next-host" and m.playingBridge and m.launches.Count() = 2)
    m.closes = []
    SetBridgeTimeoutScene()
    OnVodWatchdog(BridgeTimeoutNotice(m.vodWatchTimer))
    check_value("Direct timeout does not start Bridge stop", true, m.closes.Count() = 0 and m.top.state = "error")
    SetBridgeTimeoutScene()
    DeliverBridgeSession("fixture-next-host", "sid-next")
    m.osdMode = "live"
    OnVodWatchdog(BridgeTimeoutNotice(m.vodWatchTimer))
    check_value("Live callback cannot stop an installed Bridge", true, m.closes.Count() = 0 and m.bridgeSid = "sid-next")
    SetBridgeTimeoutScene()
    DeliverBridgeSession("", "sid-unscoped")
    OnVodWatchdog(BridgeTimeoutNotice(m.vodWatchTimer))
    check_value("Missing host cannot issue an unscoped stop", 0, m.closes.Count())
    print "FAILURES=";m.failures
end sub
