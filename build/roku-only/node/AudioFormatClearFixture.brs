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
    if CheckFormatEpoch() then CheckFormatEvidenceFromSameVideo()
    print "FAILURES="; m.failures.ToStr()
end sub

function FormatNoticeContext() as Dynamic
    return m.context
end function
function FormatNotice(node as Object, value as String, context as Dynamic) as Object
    notice = FmtEvent(node, value)
    notice.context = context
    notice.GetInfo = FormatNoticeContext
    return notice
end function

sub CheckFormatEvidenceFromSameVideo()
    m.video.playbackNoticeEpoch = 8
    m.video.audioFormat = "aac"
    m.video.videoFormat = "hevc"
    m.audioFormatHasNoticeEpoch = true
    m.videoFormatHasNoticeEpoch = true
    m.bridgeUsed = false
    m.top.detectedAudioFormat = ""
    m.top.detectedVideoFormat = ""
    m.top.detectedVideoCodec = ""
    OnAudioFormat(FormatNotice(m.video,"aac",{playbackNoticeEpoch:7}))
    check_value("Equal audio value cannot revive evidence from a retired attempt", "", m.top.detectedAudioFormat)
    OnVideoFormat(FormatNotice(m.video,"hevc",{playbackNoticeEpoch:7}))
    check_value("Equal video value cannot label a different attempt", true, m.top.detectedVideoFormat = "" and m.top.detectedVideoCodec = "")
    m.top.detectedAudioFormat = ""
    OnAudioFormat(FormatNotice(m.video,"aac",invalid))
    check_value("A missing playback snapshot cannot publish format evidence", "", m.top.detectedAudioFormat)
    OnAudioFormat(FormatNotice(m.video,"aac",{playbackNoticeEpoch:8}))
    OnVideoFormat(FormatNotice(m.video,"hevc",{playbackNoticeEpoch:8}))
    check_value("Current audio and video values still project", true, m.top.detectedAudioFormat = "aac" and m.top.detectedVideoFormat = "hevc")
end sub
