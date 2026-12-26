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
    m.top = {detectedAudioFormat:"aac"}
    m.video = {id:2,IsSameNode:MatchVideo,content:{},audioFormat:""}
    OnAudioFormat(FmtEvent(m.video,""))
    check_value("Current empty format clears previous audio evidence", "", m.top.detectedAudioFormat)
    m.video.audioFormat = "ac3"
    OnAudioFormat(FmtEvent(m.video,"ac3"))
    check_value("Current positive format updates evidence", "ac3", m.top.detectedAudioFormat)
    OnAudioFormat(FmtEvent(m.video,""))
    check_value("Queued empty format cannot erase a current format", "ac3", m.top.detectedAudioFormat)
    m.video.audioFormat = ""
    retired = {id:1,IsSameNode:MatchVideo}
    OnAudioFormat(FmtEvent(retired,""))
    check_value("Retired node cannot clear current owner's evidence", "ac3", m.top.detectedAudioFormat)
    print "FAILURES="; m.failures.ToStr()
end sub
