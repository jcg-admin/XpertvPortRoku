sub SwitchVodVariantByIndex(targetIdx as Integer)
    if m.vodVariants = invalid or targetIdx < 0 or targetIdx >= m.vodVariants.Count() then return
    if targetIdx = m.vodVariantIdx then return
    cur = CurPos()
    if cur > 3 then m.pendingVodSeek = cur
    m.preserveSubsOnPlay = (m.subLangIdx >= 0)
    m.vodVariantIdx = targetIdx
    m.vodUrlIdx = 0
    m.vodIgnoreTerminal = true
    m.playingVod = false
    RetireVodSelection()
    if m.video <> invalid then m.video.control = "stop"
    SetVodPlaybackState("PLAYBACK_LOADING")
    m.spinner.visible = true
    hevcOk = (m.hardwareInfo <> invalid and m.hardwareInfo.hevc = true)
    vSel = m.vodVariants[targetIdx]
    if SafeStr(vSel.codec) <> "" then m.top.detectedVideoCodec = SafeStr(vSel.codec)
    UpdateVodOsdMeta()
    if not hevcOk and (vSel.score >= 20000 or not Hardware_CodecSupported(m.hardwareInfo, SafeStr(vSel.codec))) and PcBridge_LoadHost() <> ""
        TryStartVodViaBridge(vSel)
    else
        PlayVodUrl()
    end if
end sub

sub ApplyAudioChoice(it as Object)
    if it = invalid then return
    if it.kind = "native" and SafeStr(it.trackId) <> ""
        m.manualAudioSet = true
        m.video.audioTrack = SafeStr(it.trackId)
        FlashAV("Audio: " + SafeStr(it.label))
    else if it.kind = "tsidx" and it.idx <> invalid and m.tsSelectable = true
        m.manualAudioSet = true
        m.vodTargetAudioIdx = it.idx
        resumePos = CurPos()
        if resumePos > 3 then m.pendingVodSeek = resumePos
        m.preserveSubsOnPlay = true
        FlashAV("Audio: " + SafeStr(it.label))
        PlayVodUrlAt(m.vodUrlIdx)
    else if it.kind = "variant" and it.varIdx <> invalid
        m.manualAudioSet = true
        FlashAV("Cambiando audio: " + SafeStr(it.label))
        SwitchVodVariantByIndex(it.varIdx)
    else
        FlashAV("Audio único disponible")
    end if
end sub

function CurPos() as Integer
    p = m.video.position
    if p = invalid then return 0
    return p
end function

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

sub OnControlChanged(event as Object)
    if event.GetData() = "stop"
        ClosePlayerMenu()
        m.pendingVodSeek = 0
        m.preserveSubsOnPlay = false
        m.vodGen = m.vodGen + 1
        m.liveGen = m.liveGen + 1
        m.acceptLiveVideoEvents = false
        if m.vodPlaybackState <> "PLAYBACK_FAILED" then SetVodPlaybackState("PLAYBACK_CANCELLED")
        if m.slbTask <> invalid then m.slbTask.control = "STOP"
        if m.licTask <> invalid then m.licTask.control = "STOP"
        if m.probeTask <> invalid then m.probeTask.control = "STOP"
        if m.bridgeTask <> invalid then m.bridgeTask.control = "STOP"
        StopTsProxy()
        StopVodDurTask()
        if m.vodFallbackTimer <> invalid then m.vodFallbackTimer.control = "stop"
        m.slbTask = invalid
        m.licTask = invalid
        m.probeTask = invalid
        m.bridgeTask = invalid
        m.vodFallbackTimer = invalid
        m.vodIgnoreTerminal = false
        m.video.control = "stop"
        m.video.content = invalid
        ResetSubContent()
        m.nativeSubTrack = ""
        if m.bridgeUsed
            m.bridgeUsed = false
            m.playingBridge = false
            ' Sin SID, la solicitud pendiente no identifica al productor remoto.
            if SafeStr(m.bridgeSid) <> ""
                StopPcBridge()
            else
                m.bridgeSessionHost = ""
            end if
        end if
        if m.proxyTask <> invalid
            m.proxyTask.control = "STOP"
            m.proxyTask = invalid
        end if
    end if
end sub

sub OnChannelCodeSet(event as Object)
    channelCode = event.GetData()
    if channelCode = "" then return
    ClosePlayerMenu()
    ResetSubContent()
    m.pendingVodSeek = 0
    m.preserveSubsOnPlay = false
    m.autoAudioPicked = false
    m.manualAudioSet = false
    m.nativeSubTrack = ""
    m.liveGen = m.top.requestGeneration
    m.vodGen = m.vodGen + 1
    m.acceptLiveVideoEvents = false
    RetireVodSelection()
    m.video.control = "stop"
    m.video.content = invalid
    m.playGeneration = m.playGeneration + 1
    m.playStartedAt = CreateObject("roDateTime").AsSeconds()
    m.osdMode = "live"
    m.top.detectedVideoCodec = ""
    m.osd.visible = false
    m.spinner.visible = true
    backHint = m.top.FindNode("backHint")
    if backHint <> invalid then backHint.text = "OK Menú   ·   Atrás salir"
    m.liveOsdTitle.text = m.top.channelName
    m.liveOsdCategory.text = SafeStr(m.top.channelCategory)
    m.liveOsdLogo.uri = SafeStr(m.top.channelLogo)
    m.osdTitle.text    = m.top.channelName
    m.osdCategory.text = SafeStr(m.top.channelCategory)
    m.osdChNumber.text = "Canal " + SafeStr(m.top.channelNumber)
    m.osdLogo.uri       = SafeStr(m.top.channelLogo)
    m.liveBadge.visible = true
    m.liveBadgeLbl.visible = true
    m.directoBadge.visible = true
    m.directoLbl.visible = true
    m.progressFill.visible = true
    m.slbData  = invalid
    m.liveAddr = invalid
    m.liveChannelCode = channelCode
    columnId = m.top.columnId
    if columnId = invalid then columnId = 76182
    m.liveColumnId = columnId
    m.liveLicAttempt = 0
    cachedSlb = GetCachedSlb()
    if cachedSlb <> invalid
        m.slbData = cachedSlb
    else
        slb = Api_OpTask("slbInfo", {})
        if slb = invalid
            m.top.stateGeneration = m.liveGen
            m.top.state = "error"
            return
        end if
        slb.generation = m.liveGen
        if m.slbTask <> invalid then m.slbTask.control = "STOP"
        m.slbTask = slb
        m.slbTask.ObserveField("rawResp", "OnSlbResp")
        m.slbTask.ObserveField("error",   "OnStreamError")
        m.slbTask.control = "RUN"
    end if
    lic = Api_OpTask("startPlayLive", { channelCode: channelCode, columnId: columnId })
    if lic = invalid
        m.top.stateGeneration = m.liveGen
        m.top.state = "error"
        return
    end if
    lic.generation = m.liveGen
    if m.licTask <> invalid then m.licTask.control = "STOP"
    m.licTask = lic
    m.licTask.ObserveField("rawResp", "OnLicResp")
    m.licTask.ObserveField("error",   "OnStreamError")
    m.licTask.control = "RUN"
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

sub OnVodContentSet(event as Object)
    contentId = event.GetData()
    if contentId = "" then return
    ClosePlayerMenu()
    ResetSubContent()
    m.vodGen = m.vodGen + 1
    RetireVodSelection()
    m.vodVariants = []
    m.vodVariantIdx = 0
    SetVodPlaybackState("PLAYBACK_LOADING")
    ClearPlaybackError()
    m.acceptLiveVideoEvents = false
    if m.video <> invalid
        m.video.control = "stop"
        m.video.content = invalid
    end if
    m.osdMode = "vod"
    m.pendingVodSeek = 0
    m.preserveSubsOnPlay = false
    m.autoAudioPicked = false
    m.manualAudioSet = false
    m.nativeSubTrack = ""
    m.top.detectedVideoCodec = ""
    m.liveOsd.visible = false
    m.spinner.visible = true
    m.osdTitle.text    = m.top.channelName
    catTxt = SafeStr(m.top.channelCategory).Trim()
    if catTxt = "" then catTxt = "VOD"
    m.osdCategory.text = UCase(catTxt)
    m.osdProgram.text  = catTxt
    m.osdChNumber.text = ""
    logoUri = SafeStr(m.top.channelLogo)
    m.osdLogo.uri      = logoUri
    ApplyVodCoverUrls(m.top.vodPosterUrls)
    m.vodDuration = 0
    m.liveBadge.visible = false
    m.liveBadgeLbl.visible = false
    m.directoBadge.visible = false
    m.directoLbl.visible = false
    m.progressFill.width = 0
    m.progressFill.visible = true
    if m.progressKnob <> invalid
        m.progressKnob.translation = [420, 935]
        m.progressKnob.visible = false
    end if
    if m.progressKnobHalo <> invalid
        m.progressKnobHalo.translation = [416, 931]
        m.progressKnobHalo.visible = false
    end if
    if m.vodElapsedLbl <> invalid then m.vodElapsedLbl.text = "0:00"
    if m.vodTotalLbl <> invalid then m.vodTotalLbl.text = "--:--"
    m.uiPaused = false
    backHint = m.top.FindNode("backHint")
    if backHint <> invalid then backHint.text = "OK Menú   ·   « Retroceder  ·  Adelantar »   ·   Play/Pausa   ·   Atrás Salir"
    m.vodUrls           = invalid
    m.vodUrlHeaders     = invalid
    m.slbDataVod        = invalid
    m.vodLicense        = invalid
    m.bridgeUsed        = false
    m.bridgeSid = ""
    m.bridgeSessionHost = ""
    m.playingBridge     = false
    m.bestBridgeVariant = invalid
    m.vodTargetAudioIdx = -1
    m.tsAudioTracks     = invalid
    m.tsActiveAudioIdx  = 0
    m.vodDirectUrl      = ""
    m.vodDirectHeaders  = invalid

    columnId = m.top.columnId
    if columnId = invalid then columnId = 87026
    seriesContentId = SafeStr(m.top.vodSeriesContentId)   ' "" = película; <serie> = episodio
    op = "playVod"
    args = { contentId: contentId, columnId: columnId }
    if IsValidStr(seriesContentId)
        op = "playVodEp"
        args.seriesContentId = seriesContentId
    end if
    cachedSlb = GetCachedSlb()
    if cachedSlb <> invalid
        m.slbDataVod = cachedSlb
    else
        slb = Api_OpTask("slbInfo", {})
        if slb = invalid
            m.top.state = "error"
            return
        end if
        slb.generation = m.vodGen
        if m.slbTask <> invalid then m.slbTask.control = "STOP"
        m.slbTask = slb
        m.slbTask.ObserveField("rawResp", "OnVodSlbResp")
        m.slbTask.ObserveField("error",   "OnVodStreamError")
        m.slbTask.control = "RUN"
    end if
    lic = Api_OpTask(op, args)
    if lic = invalid
        m.top.state = "error"
        return
    end if
    lic.generation = m.vodGen
    if m.licTask <> invalid then m.licTask.control = "STOP"
    m.licTask = lic
    m.licTask.ObserveField("rawResp", "OnVodLicResp")
    m.licTask.ObserveField("error",   "OnVodStreamError")
    m.licTask.control = "RUN"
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

sub OnVodFallbackTimer(event as Object)
    if m.vodFallbackTimer = invalid then return
    if not m.vodFallbackTimer.isSameNode(event.GetRoSGNode()) then return
    m.vodFallbackTimer.control = "stop"
    m.vodFallbackTimer = invalid
    PlayVodUrl()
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
function SafeStr(val as Dynamic) as String
    if val = invalid then return ""
    return val.ToStr()
end function

function IsValidStr(s as Dynamic) as Boolean
    return s <> invalid and Type(s) = "String" and s <> ""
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
sub SeekTrace(id)
    startSec = invalid
    owner = invalid
    if m.bridgeTask <> invalid
        startSec = m.bridgeTask.payload.startSec
        owner = m.bridgeTask.nodeId
    end if
    timerOwner = invalid
    if m.vodFallbackTimer <> invalid then timerOwner = m.vodFallbackTimer.nodeId
    contentUrl = invalid
    if m.video.content <> invalid then contentUrl = m.video.content.url
    print "@" + FormatJson({id:id, timerOwner:timerOwner, contentUrl:contentUrl, variant:m.vodVariantIdx, generation:m.vodGen, position:m.video.position, pending:m.pendingVodSeek, seek:m.video.seek, startSec:startSec, owner:owner, launches:m.launches, stopCalls:m.stopCalls, state:m.vodPlaybackState, mode:m.osdMode})
end sub
sub Main()
    InitSeek(3,0)
    SwitchVodVariantByIndex(1)
    SeekTrace("SK01-threshold")
    m.video.position = 4
    SwitchVodVariantByIndex(2)
    SeekTrace("SK01-capture")
    m.video.position = 9
    SwitchVodVariantByIndex(9)
    SeekTrace("SK01-invalid")
    m.tsSelectable = true
    ApplyAudioChoice({kind:"tsidx",idx:0,label:"test"})
    SeekTrace("SK01-consecutive")
    InitSeek(10,12)
    OnVideoState(NewEvent(m.video,"playing"))
    SeekTrace("SK02-first")
    m.video.seek = -777
    OnVideoState(NewEvent(m.video,"playing"))
    SeekTrace("SK02-repeat")
    InitSeek(10,12)
    TryStartVodViaBridge(m.vodVariants[0])
    SeekTrace("SK03-bridge")
    OnVideoState(NewEvent(m.video,"playing"))
    SeekTrace("SK03-direct-after")
    InitSeek(10,12)
    OnVideoState(NewEvent(m.video,"playing"))
    TryStartVodViaBridge(m.vodVariants[0])
    SeekTrace("SK03-bridge-after-direct")
    InitSeek(10,12)
    OnControlChanged(NewEvent(m.video,"stop"))
    OnVideoState(NewEvent(m.video,"playing"))
    SeekTrace("SK04-stop-late")
    InitSeek(10,12)
    OnChannelCodeSet(NewEvent(m.video,"channel-b"))
    OnVideoState(NewEvent(m.video,"playing"))
    SeekTrace("SK04-channel-late")
    InitSeek(10,12)
    OnVodContentSet(NewEvent(m.video,"content-b"))
    OnVideoState(NewEvent(m.video,"playing"))
    SeekTrace("SK04-content-late")
    InitSeek(10,12)
    RetireVodSelection()
    SeekTrace("SK05-retire")
    m.playingVod = true
    m.formatError = true
    OnVideoState(NewEvent(m.video,"error"))
    SeekTrace("SK05-fallback")
    timer = m.vodFallbackTimer
    OnVodFallbackTimer(NewEvent(timer, true))
    OnVodFallbackTimer(NewEvent(timer, true))
    SeekTrace("SK05-timer-repeat")
    OnVideoState(NewEvent(m.video,"playing"))
    SeekTrace("SK05-playing-after-fallback")
    InitSeek(10,12)
    TryStartVodViaBridge(m.vodVariants[0])
    retired = m.bridgeTask
    OnBridgeSessionResult(NewEvent(retired,{generation:8,ok:false,error:"synthetic"}))
    SeekTrace("SK05-bridge-error")
    OnVodContentSet(NewEvent(m.video,"content-b"))
    OnBridgeSessionResult(NewEvent(retired,{generation:8,ok:true,playUrl:"http://old.invalid",sid:"old"}))
    SeekTrace("SK05-old-bridge-after-new")
    ' Intercalado hipotético: el mismo Video no aporta identidad del intento.
    m.video.content = {url:"new-content"}
    m.tsSelectable = true
    m.video.position = 19
    ApplyAudioChoice({kind:"tsidx",idx:0,label:"new-intent"})
    SeekTrace("SK05-new-intent")
    OnVideoState(NewEvent(m.video,"playing"))
    SeekTrace("SK05-untagged-playing")
end sub
