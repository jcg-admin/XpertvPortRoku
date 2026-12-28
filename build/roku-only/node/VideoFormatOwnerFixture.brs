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
    m.osdMode = "vod"
    m.vodIgnoreTerminal = true
    m.vodSourceInstalled = false
    m.top.detectedVideoFormat = ""
    m.top.detectedVideoCodec = ""
    m.top.detectedAudioFormat = ""
    OnVideoFormat(FmtEvent(m.video,"avc"))
    OnAudioFormat(FmtEvent(m.video,"aac"))
    check_value("Old Video format cannot label replacement before installation", true, m.top.detectedVideoFormat = "" and m.top.detectedVideoCodec = "")
    check_value("Old audio cannot label replacement before installation", "", m.top.detectedAudioFormat)
    m.vodSourceInstalled = true
    OnVideoFormat(FmtEvent(m.video,"avc"))
    OnAudioFormat(FmtEvent(m.video,"aac"))
    check_value("Installed replacement may publish matching formats", true, m.top.detectedVideoCodec = "H.264/AVC" and m.top.detectedAudioFormat = "aac")
    if CheckTerminalFormats() then CheckFormatAfterFailure()
    if CheckFinishedFormats() then CheckFormatAfterFinish()
    print "FAILURES="; m.failures.ToStr()
end sub


sub CheckFormatAfterFailure()
    m.vodPlaybackState = "PLAYBACK_FAILED"
    m.video.videoFormat = "hevc"
    m.video.audioFormat = "eac3"
    OnVideoFormat(FmtEvent(m.video,"hevc"))
    OnAudioFormat(FmtEvent(m.video,"eac3"))
    check_value("Failed VOD preserves its previous codec and video evidence", true, m.top.detectedVideoCodec = "H.264/AVC" and m.top.detectedVideoFormat = "avc")
    check_value("Failed VOD preserves its previous audio evidence", "aac", m.top.detectedAudioFormat)
    m.vodPlaybackState = "PLAYBACK_CANCELLED"
    m.video.videoFormat = "h264"
    OnVideoFormat(FmtEvent(m.video,"h264"))
    check_value("Cancelled VOD rejects retained renderer format", "avc", m.top.detectedVideoFormat)

    m.vodPlaybackState = "PLAYBACK_LOADING"
    m.video.videoFormat = "hevc"
    OnVideoFormat(FmtEvent(m.video,"hevc"))
    OnAudioFormat(FmtEvent(m.video,"eac3"))
    check_value("Replacement can publish fresh codec and audio evidence", true, m.top.detectedVideoCodec = "H.265/HEVC" and m.top.detectedAudioFormat = "eac3")
end sub

sub CheckFormatAfterFinish()
    ' Un fin normal conserva el contenido y su mismo renderer.
    m.vodPlaybackState = "PLAYBACK_FINISHED"
    m.video.videoFormat = ""
    m.video.audioFormat = ""
    OnVideoFormat(FmtEvent(m.video,""))
    OnAudioFormat(FmtEvent(m.video,""))
    check_value("Finished VOD keeps its last observed video format", "hevc", m.top.detectedVideoFormat)
    check_value("Finished VOD keeps its last observed audio format", "eac3", m.top.detectedAudioFormat)

    m.vodPlaybackState = "PLAYBACK_LOADING"
    m.video.content = {}
    m.video.videoFormat = "avc"
    m.video.audioFormat = "aac"
    OnVideoFormat(FmtEvent(m.video,"avc"))
    OnAudioFormat(FmtEvent(m.video,"aac"))
    check_value("A later loading attempt still publishes its own formats", true, m.top.detectedVideoFormat = "avc" and m.top.detectedVideoCodec = "H.264/AVC" and m.top.detectedAudioFormat = "aac")
end sub
