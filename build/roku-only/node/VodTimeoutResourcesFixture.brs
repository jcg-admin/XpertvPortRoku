function ReadTimeoutNode() as Object
    return m.node
end function
function ReadTimeoutData() as Dynamic
    return m.data
end function
function SameTimeoutNode(other as Object) as Boolean
    return m.identity = other.identity
end function
sub RemoveTimeoutObserver(field as String)
    m.observersRemoved.Push(field)
end sub
function TimeoutEvent(node as Object, data = invalid as Dynamic) as Object
    return { node:node, data:data, GetRoSGNode:ReadTimeoutNode, GetData:ReadTimeoutData }
end function
function TimeoutNode(identity as String) as Object
    return { identity:identity, generation:2, IsSameNode:SameTimeoutNode, UnobserveField:RemoveTimeoutObserver, observersRemoved:[] }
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
sub PlayUrl(url as String, headers as Dynamic, isLive as Boolean, format as String)
    m.playRequests.Push(url)
end sub
sub UpdateVodOsdMeta()
    m.durationUpdates = m.durationUpdates + 1
end sub
sub UpdateVodProgress(position as Integer)
end sub
sub RenderPlayerMenu()
end sub
function CurPos() as Integer
    return 0
end function
sub Main()
    m.failures = 0
    m.osdMode = "vod"
    m.vodGen = 2
    m.audioMenuPlaybackSerial = 9
    m.vodPlaybackState = "PLAYBACK_LOADING"
    m.vodSourceInstalled = true
    m.video = { content:{}, state:"buffering" }
    m.top = {}
    m.vodDirectUrl = "fixture-direct"
    m.playRequests = []
    m.durationUpdates = 0
    m.vodDuration = 0
    proxy = TimeoutNode("proxy")
    proxy.proxyUrl = "fixture-proxy"
    duration = TimeoutNode("duration")
    m.tsProxyTask = proxy
    m.vodDurTask = duration
    timer = TimeoutNode("current-timer")
    timer.vodGeneration = 2
    timer.playbackAttempt = 9
    timer.watchKind = "startup"
    m.vodWatchTimer = timer
    OnVodWatchdog(TimeoutEvent(TimeoutNode("retired-timer")))
    check_value("Retired VOD timer cannot stop successor resources", true, m.tsProxyTask.IsSameNode(proxy) and m.vodDurTask.IsSameNode(duration) and m.vodWatchTimer.IsSameNode(timer))
    m.osdMode = "live"
    OnVodWatchdog(TimeoutEvent(timer))
    check_value("A VOD callback in Live has no terminal playback effect", true, m.tsProxyTask.IsSameNode(proxy) and m.vodDurTask.IsSameNode(duration) and m.video.content <> invalid and m.top.state = invalid)
    m.osdMode = "vod"
    m.vodWatchTimer = timer
    OnVodWatchdog(TimeoutEvent(timer))
    check_value("Owned timeout still publishes failure and clears Video", true, m.vodPlaybackState = "PLAYBACK_FAILED" and m.video.content = invalid and m.top.lastErrorDetail = "vod_timeout_startup")
    check_value("Timeout stops and detaches TS producer", true, m.tsProxyTask = invalid and proxy.stopReq = true and proxy.control = "STOP" and proxy.observersRemoved.Count() = 3)
    check_value("Timeout stops and detaches duration producer", true, m.vodDurTask = invalid and duration.cancelled = true and duration.control = "STOP" and duration.observersRemoved.Count() = 1)
    OnTsProxyError(TimeoutEvent(proxy, "fixture-error"))
    OnTsProxyReady(TimeoutEvent(proxy, true))
    check_value("Late TS notice cannot restart playback after timeout", 0, m.playRequests.Count())
    OnVodDurDone(TimeoutEvent(duration, 450))
    check_value("Late duration cannot update the failed attempt", 0, m.durationUpdates)
    m.playRequests = []
    m.durationUpdates = 0
    m.vodPlaybackState = "PLAYBACK_LOADING"
    newProxy = TimeoutNode("new-proxy")
    newProxy.proxyUrl = "fixture-retry"
    m.tsProxyTask = newProxy
    m.vodDurTask = TimeoutNode("new-duration")
    OnTsProxyReady(TimeoutEvent(newProxy, true))
    OnVodDurDone(TimeoutEvent(m.vodDurTask, 500))
    check_value("New attempt still accepts its TS and duration producers", true, m.playRequests.Count() = 1 and m.playRequests[0] = "fixture-retry" and m.durationUpdates = 1 and m.vodDuration = 500)
    print "FAILURES=";m.failures
end sub
