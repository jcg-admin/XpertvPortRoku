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

sub CheckRejectedAudioChoice()
    m.osdMode = "vod"
    m.vodVariants = [{codec:"H.264/AVC"},{codec:"AV1"}]
    m.vodVariantIdx = 0
    m.hardwareInfo = {avc:true,av1:false}
    m.host = ""
    m.top = {}
    m.video = {control:"pause",position:5}
    m.subLangIdx = -1
    m.manualAudioSet = false
    m.directCalls = 0
    ApplyAudioChoice({kind:"variant",varIdx:0,label:"active"})
    check_value("Selecting the active variant is not a new manual choice", true, not m.manualAudioSet)
    m.manualAudioSet = false
    ApplyAudioChoice({kind:"variant",varIdx:1,label:"unsupported"})
    check_value("Rejected variant does not disable current automatic audio", true, not m.manualAudioSet)
    m.hardwareInfo.av1 = true
    ApplyAudioChoice({kind:"variant",varIdx:1,label:"supported"})
    if IsHistoricalAudioVariantCase()
        check_value("Accepted variant still selects manual audio", true, m.manualAudioSet and m.directCalls = 1 and m.vodVariantIdx = 1)
    else
        check_value("Even a supported variant cannot be selected as a native audio track", true, not m.manualAudioSet and m.directCalls = 0 and m.vodVariantIdx = 0)
    end if
end sub

sub CheckSwitchFormatOwnership()
    m.vodVariants = [{codec:"H.264/AVC"}, {codec:""}]
    m.vodVariantIdx = 0
    m.hardwareInfo = {avc:true}
    m.host = ""
    m.top = {detectedVideoCodec:"H.264/AVC", detectedVideoFormat:"avc", detectedAudioFormat:"aac"}
    m.video = {control:"play", position:5}
    m.osdMode = "vod"
    m.subLangIdx = -1
    m.directCalls = 0
    SwitchVodVariantByIndex(1)
    check_value("Unknown quality still switches natively with its resume point", true, m.directCalls = 1 and m.vodVariantIdx = 1 and m.pendingVodSeek = 5)
    check_value("New quality does not inherit unobserved formats from the retired source", true, m.top.detectedVideoCodec = "" and m.top.detectedVideoFormat = "" and m.top.detectedAudioFormat = "")
end sub

sub CheckQualitySeekOwnership()
    m.osdMode = "vod"
    m.vodPlaybackState = "PLAYBACK_FAILED"
    m.vodVariants = [{codec:"H.264/AVC"}, {codec:""}]
    m.vodVariantIdx = 0
    m.hardwareInfo = {avc:true}
    m.host = ""
    m.top = {}
    m.video = {control:"stop", position:1}
    m.pendingVodSeek = 42
    m.subLangIdx = -1
    m.directCalls = 0
    SwitchVodVariantByIndex(1)
    check_value("Manual quality is accepted after the old attempt fails", true, m.directCalls = 1 and m.vodVariantIdx = 1)
    check_value("The new attempt does not inherit an unexecuted seek from the failed source", 0, m.pendingVodSeek)
end sub
