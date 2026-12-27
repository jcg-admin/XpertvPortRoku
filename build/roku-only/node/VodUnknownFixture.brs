sub SetPlaybackUiState(state as String)
end sub
sub RetireVodSelection()
end sub
sub UpdateVodOsdMeta()
end sub
sub SwitchCase(id as String, capability as Dynamic, direct as Integer, bridge as Integer, position = 5 as Dynamic, expectedSeek = 5 as Integer, hevc = false as Boolean, host = "bridge.invalid" as String)
    m.vodVariants = [{codec:"H.264/AVC"}, {codec:"AV1",score:160}]
    m.vodVariantIdx = 0
    m.hardwareInfo = {avc:true,hevc:hevc,av1:capability}
    m.host = host
    m.top = {}
    m.video = {control:"play", position: position}
    m.pendingVodSeek = 0
    m.subLangIdx = -1
    m.directCalls = 0
    m.bridgeCalls = 0
    SwitchVodVariantByIndex(1)
    check_value(id + " direct", direct, m.directCalls)
    check_value(id + " bridge", bridge, m.bridgeCalls)
    check_value(id + " resume position", expectedSeek, m.pendingVodSeek)
end sub
sub FlashAV(message as String)
    m.notice = message
end sub
sub RejectUnsupportedWithoutHelper()
    m.osdMode = "vod"
    m.vodVariants = [{codec:"H.264/AVC"},{codec:"AV1",score:20000}]
    m.vodVariantIdx = 0
    m.vodUrlIdx = 1
    m.hardwareInfo = {avc:true,hevc:true,av1:false}
    m.host = ""
    m.top = {detectedVideoCodec:"H.264/AVC"}
    m.video = {control:"play", position:7.5}
    m.playingVod = true
    m.pendingVodSeek = 0
    m.subLangIdx = 0
    m.directCalls = 0
    m.bridgeCalls = 0
    m.notice = ""
    SwitchVodVariantByIndex(1)
    check_value("Unsupported variant never opens a direct or helper route", true, m.directCalls = 0 and m.bridgeCalls = 0)
    check_value("Current source and control remain selected and active", true, m.vodVariantIdx = 0 and m.vodUrlIdx = 1 and m.top.detectedVideoCodec = "H.264/AVC" and m.video.control = "play" and m.playingVod and m.pendingVodSeek = 0 and m.subLangIdx = 0)
    check_value("Incompatibility identifies the selected codec", "Formato incompatible: AV1", m.notice)
end sub
