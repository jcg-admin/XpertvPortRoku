function CurPos() as Integer
    p = m.video.position
    if p = invalid then return 0
    return p
end function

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
    t = MockBridgeTask()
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
function SafeStr(val as Dynamic) as String
    if val = invalid then return ""
    return val.ToStr()
end function
sub RetireVodSelection()
    m.retired = m.retired + 1
end sub
function PcBridge_LoadHost()
    return "synthetic.invalid"
end function
sub SetVodPlaybackState(state)
    m.playState = state
end sub
sub FlashAV(text)
end sub
sub PlayVodUrlAt(idx)
    m.playCalls = m.playCalls + 1
end sub
sub PlayVodUrl()
    m.playCalls = m.playCalls + 1
end sub
sub UpdateVodOsdMeta()
end sub
function Hardware_CodecSupported(info, codec)
    return true
end function
sub ObserveMock(field, handler)
end sub
function MockBridgeTask()
    return {ObserveField:ObserveMock}
end function
sub InitPosition(value, pending)
    m.video = {position:value}
    m.pendingVodSeek = pending
    m.top = {channelName:"synthetic"}
    m.spinner = {}
    m.vodGen = 8
    m.vodUrlIdx = 0
    m.tsSelectable = true
    m.subLangIdx = -1
    m.retired = 0
    m.playCalls = 0
    m.vodVariantIdx = 0
    m.hardwareInfo = {hevc:false}
    variant = {urls:["http://synthetic.invalid"], headers:{}, urlHeaders:[{}], codec:"h264", score:20000, audioInfo:"spa"}
    m.vodVariants = [variant, variant]
end sub
sub ShowPosition(id)
    print "@" + FormatJson({id:id, pending:m.pendingVodSeek, startSec:m.bridgeTask.payload.startSec, retired:m.retired, playCalls:m.playCalls})
end sub
sub Main()
    InitPosition(-1, 0)
    ApplyAudioChoice({kind:"tsidx", idx:0, label:"synthetic"})
    TryStartVodViaBridge(m.vodVariants[0])
    ShowPosition("C01-negative-audio")
    InitPosition(-1, 0)
    SwitchVodVariantByIndex(1)
    ShowPosition("C02-negative-variant")
    InitPosition(4, 0)
    SwitchVodVariantByIndex(1)
    ShowPosition("C03-positive-variant")
    InitPosition(-1, -1)
    TryStartVodViaBridge(m.vodVariants[0])
    ShowPosition("C04-negative-pending")
    InitPosition(-1, 12)
    ApplyAudioChoice({kind:"tsidx", idx:0, label:"synthetic"})
    TryStartVodViaBridge(m.vodVariants[0])
    ShowPosition("C05-existing-positive-pending")
end sub
