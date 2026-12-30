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
    if m.audioSelections <> invalid then m.audioSelections = m.audioSelections + 1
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
function IgnoreObserve(field as String, handler as String) as Boolean
    return true
end function
sub SetVodPlaybackState(state as String)
    m.vodPlaybackState = state
end sub
sub SetPlaybackUiState(state as String)
end sub
sub FlashAV(message as String)
end sub
sub Main()
    m.failures = 0
    m.persistCalls = 0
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
    if CheckPositionEpoch() then CheckPositionInReusedVideo()
    if CheckTerminalPosition() then CheckPositionAfterFailure()
    print "FAILURES="; m.failures.ToStr()
end sub

function ReadPositionContext() as Dynamic
    return m.context
end function
function PositionWithContext(src as Object, pos as Dynamic, context as Dynamic) as Object
    notice = PositionEvent(src, pos)
    notice.GetInfo = ReadPositionContext
    notice.context = context
    return notice
end function
sub CheckPositionInReusedVideo()
    m.positionHasNoticeEpoch = true
    m.video.playbackNoticeEpoch = 8
    m.vodSourceInstalled = true
    m.vodIgnoreTerminal = false
    m.vodPlaybackState = "PLAYBACK_PLAYING"
    m.playingBridge = false
    m.bridgeUsed = false
    m.bridgeTask = invalid
    m.top.vodContentId = "current-title"
    m.audioMenuPlaybackSerial = 8
    m.subPos = 0
    m.progress = 0
    m.vodRetryProgress = invalid
    m.persistCalls = 0
    m.video.state = "playing"
    OnPosition(PositionWithContext(m.video,7.5,{playbackNoticeEpoch:7}))
    check_value("Queued equal position cannot update captions or current retry progress", true, m.progress = 0 and m.subPos = 0 and m.vodRetryProgress = invalid)
    m.subPos = 0
    m.progress = 0
    m.vodRetryProgress = invalid
    OnPosition(PositionWithContext(m.video,7.5,invalid))
    check_value("Missing context cannot publish a position on an epoch-aware observer", true, m.progress = 0 and m.subPos = 0 and m.vodRetryProgress = invalid)
    OnPosition(PositionWithContext(m.video,7.5,{playbackNoticeEpoch:8}))
    check_value("Current fractional position updates display and current retry snapshot", true, m.progress = 7.5 and m.subPos = 7.5 and m.vodRetryProgress.position = 7 and m.vodRetryProgress.contentId = "current-title")
    if CheckPersistenceNotice() then check_value("Only current epoch reaches persistence service", 1, m.persistCalls)
end sub


sub CheckPositionAfterFailure()
    m.vodPlaybackState = "PLAYBACK_FAILED"
    m.positionHasNoticeEpoch = true
    m.video.playbackNoticeEpoch = 12
    m.vodIgnoreTerminal = false
    m.vodSourceInstalled = true
    m.vodRetryProgress = {position:42}
    m.audioSelections = 0
    m.subPos = 42
    m.progress = 42
    notice = PositionWithContext(m.video,7.5,{playbackNoticeEpoch:12})
    OnPosition(notice)
    check_value("Terminal VOD keeps its last captions and progress", true, m.subPos = 42 and m.progress = 42)
    check_value("Terminal VOD neither auto-selects audio nor overwrites retry progress", true, m.audioSelections = 0 and m.vodRetryProgress.position = 42)

    m.vodPlaybackState = "PLAYBACK_PLAYING"
    m.playingBridge = false
    m.bridgeUsed = false
    m.audioMenuPlaybackSerial = 12
    m.top.vodContentId = "replacement"
    m.video.state = "playing"
    OnPosition(notice)
    check_value("An explicit replacement still publishes its position", true, m.subPos = 7.5 and m.progress = 7.5 and m.vodRetryProgress.contentId = "replacement")
end sub
