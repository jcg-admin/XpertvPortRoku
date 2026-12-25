function SafeStr(value as Dynamic) as String
    if value = invalid then return ""
    return value.ToStr()
end function
sub StopVodDurTask()
end sub
sub StopTsProxy()
end sub
sub PlayUrl(url as String, headers as Dynamic, seek as Boolean, fmt as String)
    m.urls.Push(url)
end sub
sub PlayVodUrl()
    LaunchVodStream(m.variants[m.vodVariantIdx], {}, "hls")
end sub
sub StopPcBridge()
    m.bridgeCalls = m.bridgeCalls + 1
end sub
sub SetVodPlaybackState(state as String)
    m.playbackState = state
end sub
function NodeMatch(node as Object) as Boolean
    return m.id = node.id
end function
sub IgnoreUnobserve(field as String)
end sub
sub IgnoreObserve(field as String, handler as String)
end sub
function FakeTimer() as Object
    return {id: "timer-current", isSameNode: NodeMatch, ObserveField: IgnoreObserve}
end function
function EventNode() as Object
    return m.node
end function
function EventData() as Object
    return m.cues
end function
function NewEvent(id as String, cues as Object) as Object
    node = {id: id, url: id + ".srt", isSameNode: NodeMatch, UnobserveField: IgnoreUnobserve}
    return {node: node, cues: cues, GetRoSGNode: EventNode, GetData: EventData}
end function
sub RenderSubAt(position as Integer)
    m.trace.Push("cue:" + m.subCues[0].text)
end sub
sub FlashAV(text as String)
end sub
sub Main()
    m.failures = 0
    m.urls = []
    m.trace = []
    m.bridgeCalls = 0
    m.vodVariantIdx = 0
    m.vodVariants = [{}, {}]
    m.variants = ["http://source.invalid/first.m3u8", "http://source.invalid/second.m3u8"]
    m.video = {position: 7}
    m.spinner = {visible: false}
    m.subGroup = {visible: false}
    m.subCache = {}
    m.bridgeSid = ""
    m.srtTask = NewEvent("srt-current", []).node
    PlayVodUrl()
    check_value("Initial HLS reaches direct effect", m.variants[0], m.urls[0])
    check_value("Fallback enters second variant", true, TryNextVodVariant("synthetic decode"))
    check_value("Pending fallback awaits timer", 1, m.urls.Count())
    check_value("Fallback uses loading state", "PLAYBACK_LOADING", m.playbackState)
    OnVodFallbackTimer(NewEvent("timer-retired", []))
    check_value("Retired timer cannot launch second HLS", 1, m.urls.Count())
    timer = NewEvent("timer-current", [])
    OnVodFallbackTimer(timer)
    check_value("Current timer launches second HLS", m.variants[1], m.urls[1])
    OnVodFallbackTimer(timer)
    check_value("Duplicate timer cannot relaunch HLS", 2, m.urls.Count())
    OnSrtParsed(NewEvent("srt-retired", [{text: "wrong"}]))
    check_value("Late retired SRT cannot draw on second HLS", 0, m.trace.Count())
    OnSrtParsed(NewEvent("srt-current", [{text: "same-title"}]))
    check_value("Pending same-title SRT survives format substitution", "cue:same-title", m.trace[0])
    check_value("Retired SRT did not contaminate cache", true, m.subCache["srt-retired.srt"] = invalid)
    check_value("Delivery of cues does not reroute HLS", 2, m.urls.Count())
    check_value("No Bridge path selected during substitution", 0, m.bridgeCalls)
    print "FAILURES="; m.failures
end sub
