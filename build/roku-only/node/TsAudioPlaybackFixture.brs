function ReadNode() as Object
    return m.node
end function
function ReadData() as Dynamic
    return m.data
end function
function SameNode(node as Object) as Boolean
    return m.identity = node.identity
end function
sub Unobserve(field as String)
    m.removed.Push(field)
end sub
sub RenderPlayerMenu()
end sub
sub PlayUrl(url as String, headers as Dynamic, live as Boolean, fmt as String)
    m.opens.Push({url: url, headers: headers, live: live, fmt: fmt, retired: m.tsProxyTask = invalid})
end sub
function FixtureObserve(field as String, callback as String) as Boolean
    return field <> m.refused
end function
function MakeTsProxyFixture() as Object
    return m.nextProxy
end function
function NewTsProxyFixture(tag as String, refused as String, endpoint as String) as Object
    return {identity:tag, generation:m.vodGen, isSameNode:SameNode, ObserveField:FixtureObserve, UnobserveField:Unobserve, removed:[], refused:refused, proxyUrl:endpoint, control:"INIT"}
end function
function AddTimerField(field as String, kind as String, alwaysNotify as Boolean) as Boolean
    return true
end function
function MakeTsWatchTimer() as Object
    m.nextTimerIdentity += 1
    return {identity: m.nextTimerIdentity, IsSameNode: SameNode, AddField: AddTimerField, ObserveField: FixtureObserve, UnobserveField: Unobserve, removed: []}
end function
sub StopVodDurTask()
end sub
sub StopPcBridge()
end sub
sub SetPlaybackUiState(state as String)
end sub
sub SetVodPlaybackState(state as String)
    m.vodPlaybackState = state
end sub
sub FireTsWatchTimer(timer as Dynamic)
    if timer <> invalid then OnVodWatchdog({GetRoSGNode:ReadNode, node:timer})
end sub
sub CheckTsSetupDeadline()
    m.opens = []
    m.nextTimerIdentity = 0
    m.vodWatchdogEnabled = true
    m.vodPlaybackState = "PLAYBACK_LOADING"
    m.osdMode = "vod"
    m.video = {content:invalid}
    m.nextProxy = NewTsProxyFixture("silent", "", "synthetic-local-proxy")
    StartTsAudioProxy(m.vodDirectUrl, m.vodDirectHeaders, "en,es", 1)
    timer = m.vodWatchTimer
    bounded = false
    if timer <> invalid then bounded = timer.duration = 6 and timer.control = "start"
    check_value("Silent TS setup has a deadline before Video receives content", true, bounded)
    FireTsWatchTimer(timer)
    check_value("Silent TS setup opens the native source with owned headers once", true, m.opens.Count()=1 and m.opens[0].headers.marker="synthetic-context" and m.tsProxyTask=invalid)
    m.opens = []
    m.nextProxy = NewTsProxyFixture("old", "", "synthetic-local-proxy")
    StartTsAudioProxy(m.vodDirectUrl, m.vodDirectHeaders, "en,es", 1)
    oldTimer = m.vodWatchTimer
    m.nextProxy = NewTsProxyFixture("next", "", "synthetic-local-proxy")
    StartTsAudioProxy(m.vodDirectUrl, m.vodDirectHeaders, "en,es", 1)
    nextTimer = m.vodWatchTimer
    FireTsWatchTimer(oldTimer)
    retained = false
    if nextTimer <> invalid then retained = nextTimer.IsSameNode(m.vodWatchTimer)
    check_value("A queued deadline cannot fail the next TS owner", true, retained and m.opens.Count()=0)
    FireTsWatchTimer(nextTimer)
    FireTsWatchTimer(nextTimer)
    check_value("Only the active TS setup can open native playback", 1, m.opens.Count())
    m.opens = []
    m.nextProxy = NewTsProxyFixture("cancel", "", "synthetic-local-proxy")
    StartTsAudioProxy(m.vodDirectUrl, m.vodDirectHeaders, "en,es", 1)
    cancelledTimer = m.vodWatchTimer
    StopTsProxy()
    FireTsWatchTimer(cancelledTimer)
    check_value("Cancelling a TS setup revokes its deadline", true, m.vodWatchTimer=invalid and m.opens.Count()=0)
end sub

sub Main()
    m.failures = 0
    m.opens = []
    m.menuOpen = false
    m.vodGen = 2
    m.audioMenuPlaybackSerial = 0
    m.vodTargetAudioIdx = 1
    m.manualAudioSet = true
    m.vodDirectUrl = "synthetic-ts-source"
    m.vodDirectHeaders = { marker: "synthetic-context" }
    raw = FormatJson([{lang: "en"}, {lang: "es"}])
    owner = {identity: "current", generation: 2, isSameNode: SameNode, UnobserveField: Unobserve, removed: [], proxyUrl: "synthetic-local-proxy", detectedTracksJson: raw, selectedAudioIdx: 1}
    other = {identity: "retired", generation: 2, isSameNode: SameNode}
    m.tsProxyTask = owner
    OnTsProxyReady({GetRoSGNode: ReadNode, GetData: ReadData, node: other, data: true})
    check_value("Foreign ready event cannot launch playback", 0, m.opens.Count())
    owner.generation = 1
    OnTsProxyReady({GetRoSGNode: ReadNode, GetData: ReadData, node: owner, data: true})
    check_value("Retired generation cannot launch playback", 0, m.opens.Count())
    owner.generation = 2
    OnTsProxyReady({GetRoSGNode: ReadNode, GetData: ReadData, node: owner, data: true})
    check_value("Owned ready starts finite TS with original local route", true, m.opens.Count() = 1 and m.opens[0].url = "synthetic-local-proxy" and m.opens[0].fmt = "ts" and not m.opens[0].live)
    OnTsProxyTracks({GetRoSGNode: ReadNode, GetData: ReadData, node: owner, data: "[]"})
    check_value("Queued track list cannot substitute current result", invalid, m.tsAudioTracks)
    OnTsProxyTracks({GetRoSGNode: ReadNode, GetData: ReadData, node: owner, data: raw})
    check_value("Current track list publishes validated selection", true, m.tsAudioTracks.Count() = 2 and m.tsActiveAudioIdx = 1)
    OnTsProxyError({GetRoSGNode: ReadNode, GetData: ReadData, node: owner, data: "synthetic_failure"})
    check_value("Owned error retires task before restoring direct source and context", true, m.opens.Count() = 2 and m.opens[1].retired and m.opens[1].url = "synthetic-ts-source" and m.opens[1].headers.marker = "synthetic-context")
    check_value("Retirement clears track selection and removes three observers", true, owner.stopReq and owner.control = "STOP" and owner.removed.Count() = 3 and m.tsAudioTracks = invalid and m.vodTargetAudioIdx = -1 and not m.manualAudioSet)
    OnTsProxyError({GetRoSGNode: ReadNode, GetData: ReadData, node: owner, data: "synthetic_duplicate"})
    check_value("Retired error cannot relaunch direct source", 2, m.opens.Count())
    m.opens = []
    m.nextProxy = NewTsProxyFixture("denied-ready", "ready", "synthetic-local-proxy")
    StartTsAudioProxy(m.vodDirectUrl, m.vodDirectHeaders, "en,es", 1)
    check_value("Refused readiness observation immediately opens the owned TS directly", true, m.opens.Count()=1 and m.opens[0].headers.marker="synthetic-context")
    check_value("Unobservable proxy never enters RUN or owns playback", true, m.tsProxyTask=invalid and m.nextProxy.control="STOP")
    m.opens = []
    m.nextProxy = NewTsProxyFixture("denied-error", "error", "synthetic-local-proxy")
    StartTsAudioProxy(m.vodDirectUrl, m.vodDirectHeaders, "en,es", 1)
    check_value("Refused error observation cannot leave playback waiting indefinitely", true, m.opens.Count()=1 and m.tsProxyTask=invalid)

    m.opens = []
    m.nextProxy = NewTsProxyFixture("accepted", "detectedTracksJson", "synthetic-local-proxy")
    StartTsAudioProxy(m.vodDirectUrl, m.vodDirectHeaders, "en,es", 1)
    check_value("Track metadata remains optional when both lifecycle observers exist", true, m.nextProxy.control="RUN" and m.opens.Count()=0)
    notice = {GetRoSGNode:ReadNode, GetData:ReadData, node:m.nextProxy, data:true}
    OnTsProxyReady(notice)
    OnTsProxyReady(notice)
    check_value("Repeated readiness cannot reopen the active source", 1, m.opens.Count())

    m.opens = []
    m.nextProxy = NewTsProxyFixture("missing-route", "", "")
    StartTsAudioProxy(m.vodDirectUrl, m.vodDirectHeaders, "en,es", 1)
    OnTsProxyReady({GetRoSGNode:ReadNode,GetData:ReadData,node:m.nextProxy,data:true})
    check_value("Ready without a local URL falls back instead of leaving the spinner waiting", true, m.opens.Count()=1 and m.tsProxyTask=invalid)
    if IncludeTsSetupDeadline() then CheckTsSetupDeadline()
    print "FAILURES="; m.failures.ToStr()
end sub
