sub OnBridgeSessionResult(event as Object)
    if m.bridgeTask = invalid or not m.bridgeTask.IsSameNode(event.GetRoSGNode()) then return
    res = event.GetData()
    if res = invalid or res.generation <> m.vodGen then return
    if res.ok = true and SafeStr(res.playUrl) <> ""
        m.bridgeSid = SafeStr(res.sid)
        m.bridgeSessionHost = m.bridgeTask.bridgeHost
        m.spinner.visible = false
        m.playingBridge = true
        enc = SafeStr(res.encoder)
        if enc = "" then enc = "H.264"
        FlashAV("Puente PC activo (" + enc + ")")
        print "[XuperBridge] Playing HLS enc="; enc
        PlayUrl(SafeStr(res.playUrl), invalid, false, "hls")
        return
    end if
    print "[XuperBridge] Error: "; SafeStr(res.error)
    m.spinner.visible = false
    m.playingBridge = false
    SetVodPlaybackState("PLAYBACK_FAILED")
    m.top.lastErrorCode = -1005
    m.top.lastErrorMessage = "Puente PC no disponible (" + SafeStr(res.error) + ")"
    m.top.state = "nocodec"
end sub

sub RetireVodSelection()
    StopVodDurTask()
    StopTsProxy()
    m.tsSelectable = false
    m.vodTargetAudioIdx = -1
    m.tsAudioTracks = invalid
    m.vodDirectUrl = ""
    m.vodDirectHeaders = invalid
    if m.vodFallbackTimer <> invalid then m.vodFallbackTimer.control = "stop"
    m.vodFallbackTimer = invalid
    if m.probeTask <> invalid then m.probeTask.control = "STOP"
    m.probeTask = invalid
    if m.bridgeTask <> invalid then m.bridgeTask.control = "STOP"
    m.bridgeTask = invalid
    if SafeStr(m.bridgeSid) <> "" then StopPcBridge()
    m.playingBridge = false
    m.bridgeUsed = false
end sub

sub StopTsProxy()
    if m.tsProxyTask <> invalid
        m.tsProxyTask.UnobserveField("ready")
        m.tsProxyTask.UnobserveField("error")
        m.tsProxyTask.UnobserveField("detectedTracksJson")
        m.tsProxyTask.stopReq = true
        m.tsProxyTask.control = "STOP"
        m.tsProxyTask = invalid
    end if
end sub

sub OnTsProxyReady(event as Object)
    src = event.GetRoSGNode()
    if src = invalid or m.tsProxyTask = invalid then return
    if not src.isSameNode(m.tsProxyTask) then return
    if src.generation <> m.vodGen or event.GetData() <> true then return
    pUrl = SafeStr(src.proxyUrl)
    if pUrl <> ""
        PlayUrl(pUrl, invalid, false, "ts")
    end if
end sub

sub OnTsProxyTracks(event as Object)
    src = event.GetRoSGNode()
    if src = invalid or m.tsProxyTask = invalid then return
    if not src.isSameNode(m.tsProxyTask) then return
    if src.generation <> m.vodGen then return
    raw = SafeStr(event.GetData())
    ' Una notificación anterior no debe mezclar inventario antiguo con
    ' el índice actual. Los campos de Task no son una transacción nativa.
    currentRaw = src.detectedTracksJson
    if currentRaw = invalid or raw <> currentRaw then return
    if raw = "" then return
    parsed = ParseJson(raw)
    if type(parsed) <> "roArray" then return
    selIdx = src.selectedAudioIdx
    if raw <> src.detectedTracksJson then return
    if selIdx = invalid then return
    if selIdx < -1 or selIdx >= parsed.Count() then return
    m.tsAudioTracks = parsed
    m.tsActiveAudioIdx = selIdx
    if m.menuOpen then RenderPlayerMenu()
end sub

sub PublishBoundary(audioEntries as Object, pickIdx as Integer)
    audioCount = audioEntries.Count()
    trackList = []
    for i = 0 to audioEntries.Count() - 1
        ae = audioEntries[i]
        lblCode = ae.lang
        if (lblCode = "" or lblCode = "und") and i < m.varTokens.Count()
            lblCode = LCase(m.varTokens[i])
        end if
        trackList.Push({ idx: i, pid: ae.pid, lang: lblCode })
    end for
    report = FormatJson(trackList)
    changed = (m.top.detectedTracksJson <> report or m.top.selectedAudioIdx <> pickIdx)
    if not m.reportedPmt or changed
        m.reportedPmt = true
        m.top.selectedAudioIdx = pickIdx
        m.top.detectedTracksJson = report
        print "[XuperTsProxy] PMT tracks="; audioCount; " pickedIdx="; pickIdx
    end if
end sub

' Eventos y nodos controlados; efectos registrados, no nativos.
sub Main()
    BridgeSequence()
    ReadySequence()
    TracksSequence()
    PublicationSequence()
end sub
function SameNode(other as Object) as Boolean
    return m.nodeId = other.nodeId
end function
function EventNode() as Object
    return m.node
end function
function EventData() as Dynamic
    return m.payload
end function
function Event(node as Object, payload as Dynamic) as Object
    return {node:node,payload:payload,GetRoSGNode:EventNode,GetData:EventData}
end function
sub UnobserveMock(field as String)
    m.trace.Push(field)
end sub
function TaskNode(id as String) as Object
    return {nodeId:id,generation:8,trace:[],IsSameNode:SameNode,UnobserveField:UnobserveMock,bridgeHost:"synthetic.invalid",control:"RUN",ready:true,proxyUrl:"http://synthetic.invalid/a",detectedTracksJson:"",selectedAudioIdx:-1,stopReq:false}
end function
function SafeStr(v as Dynamic) as String
    if v = invalid then return ""
    return v.ToStr()
end function
sub PlayUrl(url as String, headers as Dynamic, live as Boolean, fmt as String)
    m.plays.Push({url:url,format:fmt})
end sub
sub FlashAV(message as String)
end sub
sub SetVodPlaybackState(state as String)
    m.playback = state
end sub
sub StopVodDurTask()
end sub
sub StopPcBridge()
    m.stops.Push(m.bridgeSid)
    m.bridgeSid = ""
end sub
sub RenderPlayerMenu()
    m.renders = m.renders + 1
end sub
sub BridgeRow(id as String, old as Object)
    print "@" + FormatJson({id:id,plays:m.plays.Count(),sid:m.bridgeSid,playing:m.playingBridge,playback:m.playback,owner:m.bridgeTask<>invalid,oldControl:old.control,stops:m.stops.Count(),topState:SafeStr(m.top.state)})
end sub
sub BridgeSequence()
    m.vodGen = 8
    m.plays = []
    m.stops = []
    m.bridgeTask = TaskNode("bridge-a")
    old = m.bridgeTask
    m.bridgeSid = ""
    m.spinner = {visible:true}
    m.playingBridge = false
    m.top = {state:"loading"}
    m.playback = "PLAYBACK_LOADING"
    m.tsProxyTask = invalid
    m.vodFallbackTimer = invalid
    m.probeTask = invalid
    yes = {ok:true,generation:8,sid:"sid-a",playUrl:"http://synthetic.invalid/hls",encoder:"H264"}
    no = {ok:false,generation:8,error:"synthetic"}
    OnBridgeSessionResult(Event(old,yes))
    OnBridgeSessionResult(Event(old,no))
    BridgeRow("positive-then-error",old)
    OnBridgeSessionResult(Event(old,yes))
    BridgeRow("positive-after-error",old)
    RetireVodSelection()
    OnBridgeSessionResult(Event(old,yes))
    BridgeRow("positive-after-retire",old)
    m.bridgeTask = TaskNode("bridge-b")
    OnBridgeSessionResult(Event(m.bridgeTask,yes))
    BridgeRow("equal-positive-new-owner",old)
end sub
sub ReadySequence()
    m.vodGen = 8
    m.plays = []
    node = TaskNode("proxy-a")
    m.tsProxyTask = node
    node.ready = false
    node.proxyUrl = "http://synthetic.invalid/b"
    OnTsProxyReady(Event(node,true))
    print "@" + FormatJson({id:"retained-ready",plays:m.plays.Count(),url:m.plays[0].url,currentReady:node.ready})
    OnTsProxyReady(Event(node,false))
    print "@" + FormatJson({id:"false-after-retained-ready",plays:m.plays.Count()})
    node.proxyUrl = ""
    OnTsProxyReady(Event(node,true))
    print "@" + FormatJson({id:"true-with-cleared-url",plays:m.plays.Count()})
end sub
sub TracksRow(id as String)
    count = -1
    pid = -1
    if m.tsAudioTracks <> invalid
        count = m.tsAudioTracks.Count()
        if count > 0 and m.tsActiveAudioIdx >= 0 then pid = m.tsAudioTracks[m.tsActiveAudioIdx].pid
    end if
    print "@" + FormatJson({id:id,count:count,pid:pid,index:m.tsActiveAudioIdx,renders:m.renders,target:m.vodTargetAudioIdx})
end sub
sub TracksSequence()
    m.vodGen = 8
    m.renders = 0
    m.menuOpen = true
    m.tsAudioTracks = invalid
    m.tsActiveAudioIdx = 0
    m.vodTargetAudioIdx = 1
    node = TaskNode("proxy-a")
    m.tsProxyTask = node
    raw = FormatJson([{idx:0,pid:257,lang:"spa"},{idx:1,pid:258,lang:"spa"}])
    node.detectedTracksJson = raw
    node.selectedAudioIdx = 1
    OnTsProxyTracks(Event(node,raw))
    OnTsProxyTracks(Event(node,raw))
    TracksRow("equal-observations")
    reordered = FormatJson([{idx:0,pid:258,lang:"spa"},{idx:1,pid:257,lang:"spa"}])
    node.detectedTracksJson = reordered
    OnTsProxyTracks(Event(node,raw))
    TracksRow("retained-inventory")
    OnTsProxyTracks(Event(node,reordered))
    TracksRow("reordered-equal-labels")
    StopTsProxy()
    m.tsProxyTask = TaskNode("proxy-b")
    OnTsProxyTracks(Event(node,reordered))
    TracksRow("retired-inventory")
    m.tsProxyTask.detectedTracksJson = "[]"
    OnTsProxyTracks(Event(m.tsProxyTask,"[]"))
    TracksRow("new-owner-observed-empty")
end sub
sub PublicationSequence()
    m.top = {detectedTracksJson:"",selectedAudioIdx:-1}
    m.varTokens = []
    m.reportedPmt = false
    a = [{pid:257,lang:"spa"},{pid:258,lang:"spa"}]
    print "#first"
    PublishBoundary(a,0)
    print "#equal"
    PublishBoundary(a,0)
    print "#index-only"
    PublishBoundary(a,1)
    print "#empty"
    PublishBoundary([],-1)
    print "#return"
    PublishBoundary(a,1)
    print "#end"
    print "@" + FormatJson({id:"publication-final",count:ParseJson(m.top.detectedTracksJson).Count(),index:m.top.selectedAudioIdx})
end sub
