sub SetPlaybackUiState(state as String)
end sub
sub RetireVodSelection()
end sub
sub UpdateVodOsdMeta()
end sub
sub SwitchCase(id as String, capability as Dynamic, direct as Integer, bridge as Integer, position = 5 as Dynamic, expectedSeek = 5 as Integer)
    m.vodVariants = [{codec:"H.264/AVC"}, {codec:"AV1",score:160}]
    m.vodVariantIdx = 0
    m.hardwareInfo = {avc:true,hevc:false,av1:capability}
    m.host = "bridge.invalid"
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
