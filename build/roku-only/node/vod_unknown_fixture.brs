sub SetPlaybackUiState(state as String)
end sub
sub RetireVodSelection()
end sub
function CurPos() as Integer
    return 5
end function
sub UpdateVodOsdMeta()
end sub
sub SwitchCase(id as String, capability as Dynamic, direct as Integer, bridge as Integer)
    m.vodVariants = [{codec:"H.264/AVC"}, {codec:"AV1",score:160}]
    m.vodVariantIdx = 0
    m.hardwareInfo = {avc:true,hevc:false,av1:capability}
    m.host = "bridge.invalid"
    m.top = {}
    m.video = {control:"play"}
    m.subLangIdx = -1
    m.directCalls = 0
    m.bridgeCalls = 0
    SwitchVodVariantByIndex(1)
    check_value(id + " direct", direct, m.directCalls)
    check_value(id + " bridge", bridge, m.bridgeCalls)
end sub
