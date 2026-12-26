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
sub Main()
    m.failures = 0
    m.bridgeUsed = false
    m.top = {detectedVideoFormat:"",detectedVideoCodec:"",detectedAudioFormat:""}
    m.video = {id:2,IsSameNode:MatchVideo,content:{},videoFormat:"avc",audioFormat:"aac"}
    retired = {id:1,IsSameNode:MatchVideo}
    OnVideoFormat(FmtEvent(retired,"avc"))
    check_value("A retired node cannot label Video", "", m.top.detectedVideoFormat)
    OnVideoFormat(FmtEvent(m.video,"hevc"))
    check_value("Queued format differing from Video cannot label current content", "", m.top.detectedVideoCodec)
    OnAudioFormat(FmtEvent(m.video,"ac3"))
    check_value("Queued audio cannot label current content", "", m.top.detectedAudioFormat)
    m.video.content = invalid
    OnAudioFormat(FmtEvent(m.video,"aac"))
    check_value("Withdrawn content cannot acquire audio format", "", m.top.detectedAudioFormat)
    m.video.content = {}
    OnVideoFormat(FmtEvent(m.video,"avc"))
    OnAudioFormat(FmtEvent(m.video,"aac"))
    check_value("Current video retains codec projection", "H.264/AVC", m.top.detectedVideoCodec)
    check_value("Current audio retains format projection", "aac", m.top.detectedAudioFormat)
    print "FAILURES="; m.failures.ToStr()
end sub
