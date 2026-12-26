function EventValue() as String
    return m.value
end function
function EventNode() as Object
    return m.src
end function
function MatchVideo(other as Object) as Boolean
    return m.id = other.id
end function
function FmtEvent(src as Object, value as String) as Object
    return {src:src,value:value,GetData:EventValue,GetRoSGNode:EventNode}
end function
sub SubOff()
end sub
sub UpdateVodProgress(pos as Dynamic)
end sub
sub ApplyScreenFormat()
end sub
sub SetPlaybackUiState(state as String)
end sub
sub ShowOSD()
end sub
sub Main()
    m.failures = 0
    m.top = {detectedVideoFormat:"hevc",detectedAudioFormat:"ac3",detectedVideoCodec:"H.264/AVC"}
    m.video = {id:2,IsSameNode:MatchVideo,content:{},state:"playing",videoFormat:"avc",audioFormat:"aac"}
    m.bridgeUsed = false
    m.menuOpen = true
    m.audioMenuPlaybackSerial = 4
    PlayUrl("https://synthetic.invalid/next.m3u8",invalid,true,"hls")
    check_value("Retry no longer exposes former native video format", "", m.top.detectedVideoFormat)
    check_value("Retry no longer exposes former native audio format", "", m.top.detectedAudioFormat)
    check_value("Declared codec is not erased by the source launch", "H.264/AVC", m.top.detectedVideoCodec)
    OnVideoFormat(FmtEvent(m.video,"avc"))
    OnAudioFormat(FmtEvent(m.video,"aac"))
    check_value("Fresh video observation repopulates format", "avc", m.top.detectedVideoFormat)
    check_value("Fresh audio observation repopulates format", "aac", m.top.detectedAudioFormat)
    print "FAILURES="; m.failures.ToStr()
end sub
