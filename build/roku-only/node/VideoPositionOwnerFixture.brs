function MatchVideo(other as Object) as Boolean
    return m.id = other.id
end function
function PositionValue() as Dynamic
    return m.pos
end function
function PositionNode() as Object
    return m.src
end function
function PositionEvent(src as Object, pos as Dynamic) as Object
    return {src:src,pos:pos,GetData:PositionValue,GetRoSGNode:PositionNode}
end function
sub AutoSelectSpanishAudio()
end sub
sub RenderSubAt(pos as Dynamic)
    m.subPos = pos
end sub
sub UpdateVodProgress(pos as Dynamic)
    m.progress = pos
end sub
sub RetireVodSelection()
end sub
function SafeStr(value as Dynamic) as String
    if value = invalid then return ""
    return value.ToStr()
end function
function ReadVideoBridgeHost() as String
    return m.bridgeHost
end function
function CreateVideoBridgeTask() as Object
    return {ObserveField: IgnoreObserve}
end function
sub IgnoreObserve(field as String, handler as String)
end sub
sub SetVodPlaybackState(state as String)
    m.vodPlaybackState = state
end sub
sub SetPlaybackUiState(state as String)
end sub
sub FlashAV(message as String)
end sub
sub Main()
    m.failures = 0
    m.osdMode = "vod"
    m.osd = {visible:true}
    m.video = {id:2,IsSameNode:MatchVideo,content:{},position:21.5}
    old = {id:1,IsSameNode:MatchVideo}
    m.progress = 0
    OnPosition(PositionEvent(old,21.5))
    check_value("Retired node cannot move the progress bar", 0, m.progress)
    m.subPos = 0
    OnPosition(PositionEvent(m.video,20.5))
    check_value("Delayed position cannot displace current subtitles", 0, m.subPos)
    m.video.content = invalid
    m.progress = 0
    OnPosition(PositionEvent(m.video,21.5))
    check_value("Withdrawn content cannot update progress", 0, m.progress)
    m.video.content = {}
    OnPosition(PositionEvent(m.video,21.5))
    check_value("Current source still updates progress", 21.5, m.progress)
    m.vodIgnoreTerminal = true
    m.vodSourceInstalled = false
    m.video.position = 7.5
    m.subPos = 0
    m.progress = 0
    OnPosition(PositionEvent(m.video,7.5))
    check_value("Previous content cannot move subtitles or progress before replacement", true, m.subPos = 0 and m.progress = 0)
    m.vodSourceInstalled = true
    OnPosition(PositionEvent(m.video,7.5))
    check_value("Installed replacement may publish same fractional clock value", true, m.subPos = 7.5 and m.progress = 7.5)
    m.top = {channelName:"synthetic"}
    m.vodGen = 1
    m.vodIgnoreTerminal = false
    m.vodSourceInstalled = true
    m.bridgeHost = ""
    TryStartVodViaBridge({})
    check_value("Absent optional bridge does not start a session", true, m.bridgeTask = invalid)
    m.bridgeHost = "synthetic-helper"
    m.subPos = 0
    m.progress = 0
    TryStartVodViaBridge({})
    OnPosition(PositionEvent(m.video,7.5))
    check_value("Pending optional route does not project previous direct position", true, m.progress = 0 and m.subPos = 0)
    check_value("Configured optional helper still starts its request", true, m.bridgeTask.control = "RUN" and m.bridgeTask.bridgeHost = "synthetic-helper" and m.vodPlaybackState = "PLAYBACK_LOADING")
    print "FAILURES="; m.failures.ToStr()
end sub
