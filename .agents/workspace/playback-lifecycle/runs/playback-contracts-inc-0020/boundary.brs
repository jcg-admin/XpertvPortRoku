sub TryStartVodViaBridge(variant as Object)
    RetireVodSelection()
    host = PcBridge_LoadHost()
    if host = "" or variant = invalid
        SetVodPlaybackState("PLAYBACK_FAILED")
        m.top.state = "nocodec"
        return
    end if
    m.bridgeUsed = true
    m.bridgeSid = ""
    m.bridgeSessionHost = host
    m.playingVod = false
    m.playingBridge = false
    m.spinner.visible = true
    SetVodPlaybackState("PLAYBACK_LOADING")
    FlashAV("Conectando con Puente PC (" + host + ")...")
    seekStart = 0
    if m.pendingVodSeek <> invalid and m.pendingVodSeek > 0
        seekStart = m.pendingVodSeek
        m.pendingVodSeek = 0
    end if
    t = MockTask("BridgeTask")
    t.generation = m.vodGen
    t.action = "session"
    t.bridgeHost = host
    t.payload = {
        urls: variant.urls,
        headerList: variant.urlHeaders,
        headers: variant.headers,
        title: SafeStr(m.top.channelName),
        audioInfo: SafeStr(variant.audioInfo),
        startSec: seekStart
    }
    t.ObserveField("result", "OnBridgeSessionResult")
    m.bridgeTask = t
    t.control = "RUN"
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

function TryNextVodVariant(reason as String) as Boolean
    nextIdx = m.vodVariantIdx + 1
    if m.vodVariants = invalid then return false
    if nextIdx < m.vodVariants.Count()
        RetireVodSelection()
        m.vodVariantIdx = nextIdx
        m.vodUrlIdx = 0
        m.vodIgnoreTerminal = true
        m.playingVod = false
        SetVodPlaybackState("PLAYBACK_LOADING")
        m.spinner.visible = true
        m.vodFallbackTimer = MockTask("Timer")
        m.vodFallbackTimer.duration = 0.25
        m.vodFallbackTimer.repeat = false
        m.vodFallbackTimer.ObserveField("fire", "OnVodFallbackTimer")
        m.vodFallbackTimer.control = "start"
        return true
    end if
    if not m.bridgeUsed and m.bestBridgeVariant <> invalid and PcBridge_LoadHost() <> ""
        print "[XuperBridge] Pistas directas fallaron ("; reason; "); intentando Puente PC"
        TryStartVodViaBridge(m.bestBridgeVariant)
        return true
    end if
    return false
end function

sub LaunchVodStream(url as String, headers as Dynamic, fmt as String)
    StopVodDurTask()
    m.tsSelectable = (fmt = "ts" and Left(LCase(url), 7) = "http://")
    m.tsActiveAudioIdx = 0
    m.vodDirectUrl = url
    m.vodDirectHeaders = headers
    m.tsAudioTracks = invalid
    useProxy = false
    if m.tsSelectable
        tokens = VodVariantAudioTokens()
        if tokens.Count() > 1
            if m.vodTargetAudioIdx >= 0
                useProxy = true
            else
                audStr = ""
                if m.vodVariants <> invalid and m.vodVariantIdx >= 0 and m.vodVariantIdx < m.vodVariants.Count()
                    audStr = SafeStr(m.vodVariants[m.vodVariantIdx].audioInfo)
                end if
                if AudioTokenPenalty(tokens[0]) > 200 and VodAudioPenalty(audStr) <= 200
                    useProxy = true
                end if
            end if
        end if
    end if
    if useProxy
        audStr = ""
        if m.vodVariants <> invalid and m.vodVariantIdx >= 0 and m.vodVariantIdx < m.vodVariants.Count()
            audStr = SafeStr(m.vodVariants[m.vodVariantIdx].audioInfo)
        end if
        StartTsAudioProxy(url, headers, audStr, m.vodTargetAudioIdx)
    else
        StopTsProxy()
        PlayUrl(url, headers, false, fmt)
    end if
    if fmt = "ts" and (m.vodDuration = invalid or m.vodDuration <= 60)
        StartVodDurTask(url, headers)
    end if
end sub

sub OnVideoState(event as Object)
    state = event.GetData()
    if state = "error"
        print "[XuperVideo] state=error mode="; m.osdMode; " errCode="; m.video.errorCode
    else if state = "playing"
        print "[XuperVideo] state=playing mode="; m.osdMode; " videoFormat="; m.video.videoFormat; " audioFormat="; m.video.audioFormat
    end if
    if m.osdMode = "live" and not m.acceptLiveVideoEvents then return
    elapsed = 0
    if m.playStartedAt > 0 then elapsed = CreateObject("roDateTime").AsSeconds() - m.playStartedAt
    opLabel = "LIVE"
    opGen = m.liveGen
    if m.osdMode = "vod"
        opLabel = "VOD"
        opGen = m.vodGen
    end if
    m.previousVideoState = state
    if m.osdMode = "vod" and m.vodIgnoreTerminal
        if state = "error" or state = "finished" or state = "stopped" or state = "closed"
            return
        end if
    end if
    if m.osdMode = "vod" and (state = "buffering" or state = "playing") then m.vodIgnoreTerminal = false
    if m.osdMode = "vod" and m.vodPlaybackState = "PLAYBACK_FAILED"
        if state = "finished" or state = "stopped" or state = "closed"
            return
        end if
    end if
    if state = "error" and m.playingVod = true and IsFormatError()
        CapturePlaybackError()
        m.playingVod = false
        if TryNextVodVariant("format") then return
        SetVodPlaybackState("PLAYBACK_FAILED")
        m.top.state = "nocodec"
        return
    end if
    if state = "error" and m.playingVod = true and m.vodUrls <> invalid
        m.vodUrlIdx = m.vodUrlIdx + 1
        if m.vodUrlIdx < m.vodUrls.Count()
            m.spinner.visible = true
            PlayVodUrlAt(m.vodUrlIdx)
            return
        end if
        if TryNextVodVariant("hosts_agotados") then return
    end if
    if state = "error" and m.osdMode = "live" and m.liveBackupUrls <> invalid and m.liveBackupUrls.Count() > 0
        nextLiveUrl = m.liveBackupUrls.Shift()
        nextLiveHeaders = m.streamHeaders
        if m.liveBackupHeaders <> invalid and m.liveBackupHeaders.Count() > 0
            nextLiveHeaders = m.liveBackupHeaders.Shift()
        end if
        if nextLiveUrl <> invalid and nextLiveUrl <> ""
            m.spinner.visible = true
            PlayUrl(nextLiveUrl, nextLiveHeaders)
            return
        end if
    end if
    if state = "playing" or state = "error" or state = "closed" then m.playingVod = false
    if m.osdMode = "vod"
        if state = "playing"
            SetVodPlaybackState("PLAYBACK_PLAYING")
        else if state = "error"
            CapturePlaybackError()
            SetVodPlaybackState("PLAYBACK_FAILED")
        else if state = "finished"
            SetVodPlaybackState("PLAYBACK_FINISHED")
        end if
    end if
    if state = "playing"
        m.uiPaused = false
        AutoSelectSpanishAudio()
        if m.osdMode = "vod" and m.pendingVodSeek <> invalid and m.pendingVodSeek > 0
            seekTarget = m.pendingVodSeek
            m.pendingVodSeek = 0
            m.video.seek = seekTarget
        end if
        if m.osdMode = "vod" and m.osd.visible
            UpdateVodOsdMeta()
            UpdateVodProgress(CurPos())
            if m.osdTimer <> invalid
                m.osdTimer.control = "stop"
                m.osdTimer.control = "start"
            end if
        end if
        if m.menuOpen then RenderPlayerMenu()
    else if state = "paused" and m.osdMode = "vod"
        m.uiPaused = true
        if not m.menuOpen then ShowOSD()
    end if
    m.top.stateGeneration = m.liveGen
    m.top.state = state
    if state = "playing"
        m.spinner.visible = false
    else if state = "buffering"
        m.spinner.visible = true
    end if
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

sub StartTsAudioProxy(url as String, headers as Dynamic, audioInfo as String, targetIdx as Integer)
    StopTsProxy()
    t = MockTask("TsAudioProxy")
    if t = invalid
        PlayUrl(url, headers, false, "ts")
        return
    end if
    t.generation = m.vodGen
    t.srcUrl = url
    t.headers = headers
    t.audioInfo = audioInfo
    t.targetAudioIdx = targetIdx
    t.ObserveField("ready", "OnTsProxyReady")
    t.ObserveField("error", "OnTsProxyError")
    t.ObserveField("detectedTracksJson", "OnTsProxyTracks")
    m.tsProxyTask = t
    m.audioMenuPlaybackSerial = m.audioMenuPlaybackSerial + 1
    t.control = "RUN"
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

function SafeStr(v as Dynamic) as String
    if v = invalid then return ""
    return v.ToStr()
end function
sub StartVodDurTask(url as String, headers as Dynamic)
end sub
function VodVariantAudioTokens() as Object
    return []
end function
function AudioTokenPenalty(token as String) as Integer
    return 0
end function
function VodAudioPenalty(audio as String) as Integer
    return 0
end function
function CurPos() as Integer
    return m.video.position
end function
function SameNode(other)
    return m.nodeId = other.nodeId
end function
function EventNode()
    return m.node
end function
function EventData()
    return m.payload
end function
function NewEvent(node, payload)
    return {node:node, payload:payload, GetRoSGNode:EventNode, GetData:EventData}
end function
sub ObserveMock(field, handler)
end sub
sub UnobserveMock(field)
end sub
function MockTask(kind)
    m.taskSeq = m.taskSeq + 1
    return {nodeId:m.taskSeq, IsSameNode:SameNode, ObserveField:ObserveMock, UnobserveField:UnobserveMock}
end function
function NoNode(name)
    return invalid
end function
function PcBridge_LoadHost()
    return m.host
end function
sub SetVodPlaybackState(state)
    m.vodPlaybackState = state
end sub
sub FlashAV(text)
end sub
sub PlayVodUrlAt(idx)
    m.launches = m.launches + 1
end sub
sub PlayVodUrl()
    m.launches = m.launches + 1
end sub
sub PlayUrl(url, headers, live, fmt)
    m.launches = m.launches + 1
    m.lastUrl = url
end sub
sub UpdateVodOsdMeta()
end sub
sub UpdateVodProgress(pos)
end sub
function Hardware_CodecSupported(info, codec)
    return true
end function
sub StopVodDurTask()
    m.vodDurTask = invalid
end sub
sub StopPcBridge()
    m.stopCalls = m.stopCalls + 1
    m.bridgeSid = ""
end sub
sub ClosePlayerMenu()
    m.menuOpen = false
end sub
sub ResetSubContent()
end sub
sub ClearPlaybackError()
end sub
sub ApplyVodCoverUrls(urls)
end sub
function GetCachedSlb()
    return invalid
end function
function Api_OpTask(op, args)
    return invalid
end function
function IsFormatError()
    return m.formatError
end function
sub CapturePlaybackError()
end sub
sub AutoSelectSpanishAudio()
end sub
sub RenderPlayerMenu()
    m.renders = m.renders + 1
end sub
sub ShowOSD()
end sub
sub InitSeek(pos, pending)
    m.taskSeq = 0
    m.video = {position:pos, seek:-777, content:{url:"first"}, videoFormat:"ts", audioFormat:"aac", errorCode:0}
    m.top = {channelName:"synthetic", channelCategory:"test", channelNumber:"1", channelLogo:"", requestGeneration:20, FindNode:NoNode}
    m.pendingVodSeek = pending
    m.spinner = {}
    m.osd = {visible:false}
    m.osdMode = "vod"
    m.vodGen = 8
    m.liveGen = 4
    m.playGeneration = 1
    m.playStartedAt = 0
    m.acceptLiveVideoEvents = true
    m.vodIgnoreTerminal = false
    m.playingVod = false
    m.playingBridge = false
    m.bridgeUsed = false
    m.bridgeSid = ""
    m.bridgeSessionHost = ""
    m.bridgeTask = invalid
    m.tsProxyTask = invalid
    m.vodDurTask = invalid
    m.vodFallbackTimer = invalid
    m.probeTask = invalid
    m.slbTask = invalid
    m.licTask = invalid
    m.proxyTask = invalid
    m.tsSelectable = true
    m.vodUrlIdx = 0
    m.vodVariantIdx = 0
    m.subLangIdx = -1
    m.vodPlaybackState = "PLAYBACK_LOADING"
    m.menuOpen = false
    m.formatError = false
    m.launches = 0
    m.stopCalls = 0
    m.lastUrl = ""
    m.host = "synthetic.invalid"
    m.hardwareInfo = {hevc:true}
    v = {urls:["http://synthetic.invalid"], headers:{}, urlHeaders:[{}], codec:"h264", score:20000, audioInfo:"spa"}
    m.vodVariants = [v,v,v]
    m.bestBridgeVariant = v
    m.vodUrls = v.urls
    m.liveOsd = {} : m.liveOsdTitle = {} : m.liveOsdCategory = {} : m.liveOsdLogo = {}
    m.osdTitle = {} : m.osdCategory = {} : m.osdProgram = {} : m.osdChNumber = {} : m.osdLogo = {}
    m.liveBadge = {} : m.liveBadgeLbl = {} : m.directoBadge = {} : m.directoLbl = {} : m.progressFill = {}
end sub
sub BridgeRow(id as String, old as Object)
    print "@" + FormatJson({id:id, generation:m.vodGen, variant:m.vodVariantIdx, pending:m.pendingVodSeek, seek:m.video.seek, owner:m.bridgeTask<>invalid, oldControl:old.control, launches:m.launches, sid:m.bridgeSid, state:m.vodPlaybackState, stops:m.stopCalls})
end sub
sub BridgeBoundary()
    InitSeek(11,13)
    TryStartVodViaBridge(m.vodVariants[0])
    old = m.bridgeTask
    print "@" + FormatJson({id:"bridge-start",startSec:old.payload.startSec,pending:m.pendingVodSeek,launches:m.launches})
    yes = {ok:true,generation:8,sid:"sid-a",playUrl:"http://synthetic.invalid/hls",encoder:"H264"}
    OnBridgeSessionResult(NewEvent(old,yes))
    BridgeRow("positive-before-playing",old)
    m.pendingVodSeek = 31
    advanced = TryNextVodVariant("synthetic")
    if not advanced then stop
    BridgeRow("fallback-retired",old)
    LaunchVodStream("http://synthetic.invalid/direct",invalid,"hls")
    BridgeRow("direct-launched",old)
    OnBridgeSessionResult(NewEvent(old,yes))
    BridgeRow("retired-positive",old)
    foreign = {nodeId:999}
    OnVideoState(NewEvent(foreign,"playing"))
    BridgeRow("foreign-playing",old)
    m.video.seek = -777
    OnVideoState(NewEvent(m.video,"playing"))
    BridgeRow("current-playing",old)
end sub
sub TrackRow(id as String)
    count = -1
    pid = -1
    label = ""
    if m.tsAudioTracks <> invalid
        count = m.tsAudioTracks.Count()
        if m.tsActiveAudioIdx >= 0 and m.tsActiveAudioIdx < count
            track = m.tsAudioTracks[m.tsActiveAudioIdx]
            pid = track.pid
            label = track.label
        end if
    end if
    print "@" + FormatJson({id:id,count:count,pid:pid,label:label,index:m.tsActiveAudioIdx,target:m.vodTargetAudioIdx,renders:m.renders})
end sub
sub PublishTracks(node as Object, raw as String, idx as Integer)
    node.detectedTracksJson = raw
    node.selectedAudioIdx = idx
    OnTsProxyTracks(NewEvent(node,raw))
end sub
sub InventoryBoundary()
    InitSeek(11,0)
    m.audioMenuPlaybackSerial = 0
    m.renders = 0
    m.menuOpen = true
    m.vodTargetAudioIdx = 1
    m.tsAudioTracks = invalid
    m.tsActiveAudioIdx = -1
    StartTsAudioProxy("http://synthetic.invalid/a",invalid,"spa",1)
    old = m.tsProxyTask
    TrackRow("initial-unknown")
    a = FormatJson([{idx:0,pid:258,lang:"spa",label:"same"},{idx:1,pid:257,lang:"spa",label:"original"}])
    b = FormatJson([{idx:0,pid:258,lang:"spa",label:"same"},{idx:1,pid:257,lang:"spa",label:"replacement"}])
    PublishTracks(old,a,1)
    TrackRow("old-observed")
    StartTsAudioProxy("http://synthetic.invalid/b",invalid,"spa",1)
    current = m.tsProxyTask
    TrackRow("new-owner-retained")
    OnTsProxyTracks(NewEvent(old,a))
    TrackRow("retired-event")
    PublishTracks(current,b,1)
    TrackRow("pid-reused")
    PublishTracks(current,b,-1)
    TrackRow("nonempty-unselected")
    PublishTracks(current,"[]",0)
    TrackRow("empty-invalid-index")
    PublishTracks(current,"[]",-1)
    TrackRow("observed-empty")
    PublishTracks(current,b,1)
    TrackRow("content-reappears")
    LaunchVodStream("http://synthetic.invalid/direct",invalid,"hls")
    TrackRow("launch-unknown")
    print "@" + FormatJson({id:"retirement-control",old:old.control,current:current.control,owner:m.tsProxyTask<>invalid,serial:m.audioMenuPlaybackSerial})
end sub
sub Main()
    BridgeBoundary()
    InventoryBoundary()
end sub
