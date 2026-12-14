sub RunOuterBoundary()
    listener = m.listener
    mp = invalid
    boundPort = 8889
    while not m.stopFlag
        ProxyWait(250)
        if m.stopFlag then exit while
        if listener.IsReadable()
            c = listener.Accept()
            while c <> invalid and not m.stopFlag
                c.SetMessagePort(mp)
                c.NotifyReadable(true)
                c.NotifyException(true)
                nextClient = ServeClient(c)
                c.Close()
                if m.stopFlag then exit while
                c = nextClient
            end while
        end if
    end while

    listener.Close()
    m.top.ready = false
    m.top.proxyUrl = ""
    print "[XuperTsProxy] stopped port="; boundPort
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

sub OnTsProxyError(event as Object)
    src = event.GetRoSGNode()
    if src = invalid or m.tsProxyTask = invalid then return
    if not src.isSameNode(m.tsProxyTask) then return
    if src.generation <> m.vodGen then return
    print "[XuperTsProxy] Fallback directo error="; SafeStr(event.GetData())
    StopTsProxy()
    m.tsActiveAudioIdx = 0
    m.vodTargetAudioIdx = -1
    m.tsAudioTracks = invalid
    m.manualAudioSet = false
    if SafeStr(m.vodDirectUrl) <> "" then PlayUrl(m.vodDirectUrl, m.vodDirectHeaders, false, "ts")
end sub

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

' Dobles acotados; no se simula el scheduler SceneGraph.
sub Main()
    OuterCase("successor",false)
    OuterCase("no-successor",false)
    OuterCase("stop-with-successor",true)
    ConsumerCase("retired-error")
    ConsumerCase("generation-error")
    ConsumerCase("current-empty-error")
    ConsumerCase("current-ready-false")
    BridgeCase("retired-positive")
    BridgeCase("generation-positive")
    BridgeCase("current-positive")
end sub
sub Ignore(v as Dynamic)
end sub
sub CloseMock()
    m.trace.Push("close:" + m.id)
end sub
function ReadableMock() as Boolean
    return m.queue.Count() > 0
end function
function AcceptMock() as Dynamic
    if m.queue.Count() = 0 then return invalid
    c = m.queue.Shift()
    m.trace.Push("accept:" + c.id)
    return c
end function
function Client(id as String, trace as Object) as Object
    return {id:id,trace:trace,Close:CloseMock,SetMessagePort:Ignore,NotifyReadable:Ignore,NotifyException:Ignore}
end function
sub ProxyWait(ms as Integer)
    m.waits = m.waits + 1
    m.trace.Push("wait:" + m.waits.ToStr())
    if m.waits >= 3 then m.stopFlag = true
end sub
function ServeClient(c as Object) as Dynamic
    m.trace.Push("serve:" + c.id)
    m.trace.Push("ready:" + m.top.ready.ToStr())
    if c.id = "first" and m.mode <> "no-successor"
        if m.stopOnReturn then m.stopFlag = true
        return m.successor
    end if
    return invalid
end function
sub OuterCase(mode as String, stopOnReturn as Boolean)
    m.mode = mode
    m.stopOnReturn = stopOnReturn
    m.trace = []
    m.waits = 0
    m.stopFlag = false
    m.top = {ready:true,proxyUrl:"http://synthetic.invalid",error:""}
    m.successor = Client("successor",m.trace)
    m.listener = {id:"listener",trace:m.trace,queue:[Client("first",m.trace),Client("later",m.trace)],IsReadable:ReadableMock,Accept:AcceptMock,Close:CloseMock}
    RunOuterBoundary()
    print "@" + FormatJson({id:mode,trace:m.trace,ready:m.top.ready,url:m.top.proxyUrl,error:m.top.error})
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
function TaskNode(id as String, generation as Integer, trace as Object) as Object
    return {nodeId:id,generation:generation,trace:trace,IsSameNode:SameNode,UnobserveField:UnobserveMock,proxyUrl:"http://synthetic.invalid/proxy",stopReq:false,control:"RUN",bridgeHost:"synthetic.invalid"}
end function
function SafeStr(v as Dynamic) as String
    if v = invalid then return ""
    return v.ToStr()
end function
sub PlayUrl(url as String, headers as Dynamic, live as Boolean, fmt as String)
    m.plays.Push({url:url,format:fmt})
end sub
sub FlashAV(message as String)
    m.flash = message
end sub
sub SetVodPlaybackState(state as String)
    m.playback = state
end sub
sub ConsumerCase(mode as String)
    m.vodGen = 8
    m.trace = []
    m.plays = []
    cur = TaskNode("current",8,m.trace)
    src = cur
    m.tsProxyTask = cur
    m.tsActiveAudioIdx = 1
    m.vodTargetAudioIdx = 1
    m.tsAudioTracks = [{idx:1}]
    m.manualAudioSet = true
    m.vodDirectUrl = "http://synthetic.invalid/direct"
    m.vodDirectHeaders = invalid
    if mode = "retired-error" then src = TaskNode("retired",8,[])
    if mode = "generation-error" then cur.generation = 7
    if mode = "current-ready-false"
        OnTsProxyReady(Event(src,false))
    else
        OnTsProxyError(Event(src,""))
    end if
    print "@" + FormatJson({id:mode,ownerRetired:m.tsProxyTask=invalid,stop:cur.stopReq,control:cur.control,unobserved:m.trace,plays:m.plays,inventory:m.tsAudioTracks<>invalid,manual:m.manualAudioSet,target:m.vodTargetAudioIdx})
end sub
sub BridgeCase(mode as String)
    m.vodGen = 8
    m.plays = []
    m.bridgeTask = TaskNode("current",8,[])
    m.bridgeSid = "existing"
    m.spinner = {visible:true}
    m.playingBridge = false
    m.top = {}
    m.playback = "unchanged"
    src = m.bridgeTask
    res = {ok:true,generation:8,sid:"response-sid",playUrl:"http://synthetic.invalid/hls",encoder:"H264"}
    if mode = "retired-positive" then src = TaskNode("retired",8,[])
    if mode = "generation-positive" then res.generation = 7
    OnBridgeSessionResult(Event(src,res))
    print "@" + FormatJson({id:mode,sid:m.bridgeSid,playingBridge:m.playingBridge,plays:m.plays,spinner:m.spinner.visible})
end sub
