function match_proxy(other as Object) as Boolean
    return m.id = other.id
end function
function source_node() as Object
    return m.node
end function
function state_data() as String
    return m.data
end function
sub PlayUrl(url as String, headers as Object)
    m.routes.Push({url:url, selected:headers.fixture})
end sub
function IsFormatError() as Boolean
    return false
end function
sub CapturePlaybackError()
end sub
function TryNextVodVariant(reason as String) as Boolean
    return false
end function
sub SetVodPlaybackState(state as String)
    m.vodPlaybackState = state
end sub
sub PlayVodUrlAt(index as Integer)
end sub
sub AutoSelectSpanishAudio()
end sub
sub UpdateVodOsdMeta()
end sub
function CurPos() as Integer
    return 0
end function
sub UpdateVodProgress(position as Integer)
end sub
sub RenderPlayerMenu()
end sub
sub ShowOSD()
end sub
sub Main()
    m.failures = 0
    m.osdMode = "vod"
    m.vodPlaybackState = "PLAYBACK_LOADING"
    m.vodIgnoreTerminal = false
    m.menuOpen = false
    m.vodGen = 11
    m.liveGen = 11
    m.playStartedAt = 0
    m.playingVod = true
    m.osd = {visible:false}
    m.spinner = {visible:true}
    m.video = {id:"active-video",IsSameNode:match_proxy,state:"buffering",seek:0}
    m.top = {state:"buffering"}
    m.pendingVodSeek = 32
    OnVideoState({GetRoSGNode:source_node,node:m.video,GetData:state_data,data:"playing"})
    check_value("Queued playing does not consume pending VOD seek", 32, m.pendingVodSeek)
    check_value("Queued playing does not hide current loading spinner", true, m.spinner.visible)
    check_value("Queued playing does not publish playback", "PLAYBACK_LOADING", m.vodPlaybackState)
    m.pendingVodSeek = 32
    m.video.state = "playing"
    OnVideoState({GetRoSGNode:source_node,node:m.video,GetData:state_data,data:"playing"})
    check_value("Current playing applies pending seek", 32, m.video.seek)
    check_value("Current playing retires pending seek", 0, m.pendingVodSeek)
    check_value("Current playing publishes playback", "PLAYBACK_PLAYING", m.vodPlaybackState)
    for each oldState in ["playing", "buffering", "paused"]
        m.vodIgnoreTerminal = true
        m.vodSourceInstalled = false
        m.vodPlaybackState = "PLAYBACK_LOADING"
        m.top.state = "loading"
        m.video = {id:"active-video",IsSameNode:match_proxy,state:oldState, content:{title:"previous"}, seek:0}
        m.pendingVodSeek = 32
        m.uiPaused = false
        m.spinner.visible = true
        OnVideoState({GetRoSGNode:source_node,node:m.video,GetData:state_data,data:oldState})
        check_value("Previous " + oldState + " cannot project before source installation", true, m.top.state = "loading" and m.vodPlaybackState = "PLAYBACK_LOADING" and m.vodIgnoreTerminal and m.pendingVodSeek = 32 and m.video.seek = 0 and not m.uiPaused and m.spinner.visible)
    end for
    m.vodSourceInstalled = true
    m.video.state = "playing"
    OnVideoState({GetRoSGNode:source_node,node:m.video,GetData:state_data,data:"playing"})
    check_value("Installed source publishes playing and applies its seek", true, m.top.state = "playing" and m.vodPlaybackState = "PLAYBACK_PLAYING" and m.pendingVodSeek = 0 and m.video.seek = 32)
    m.video.duration = 20
    m.pendingVodSeek = 32
    OnVideoState({GetRoSGNode:source_node,node:m.video,GetData:state_data,data:"playing"})
    check_value("Resume stays within the shorter installed variant", true, m.video.seek = 18 and m.pendingVodSeek = 0)
    m.video.seek = invalid
    OnVideoState({GetRoSGNode:source_node,node:m.video,GetData:state_data,data:"playing"})
    check_value("Duplicate playing does not seek again", invalid, m.video.seek)
    m.video.duration = 2
    m.pendingVodSeek = 32
    OnVideoState({GetRoSGNode:source_node,node:m.video,GetData:state_data,data:"playing"})
    check_value("A two-second variant resumes from its start without a seek command", true, m.video.seek = invalid and m.pendingVodSeek = 0)
    retired = {id:"retired-video", IsSameNode:match_proxy}
    m.vodPlaybackState = "PLAYBACK_LOADING"
    m.top.state = "loading"
    m.video.state = "playing"
    m.video.duration = 120
    m.video.seek = invalid
    m.pendingVodSeek = 32
    OnVideoState({GetRoSGNode:source_node,node:retired,GetData:state_data,data:"playing"})
    check_value("Foreign playing with equal data cannot consume current seek", true, m.top.state = "loading" and m.pendingVodSeek = 32 and m.video.seek = invalid)
    m.vodPlaybackState = "PLAYBACK_LOADING"
    m.top.state = "loading"
    m.video.content = {}
    m.video.state = "error"
    OnVideoState({GetRoSGNode:source_node,node:retired,GetData:state_data,data:"error"})
    check_value("Foreign error with equal data cannot fail current playback", true, m.top.state = "loading" and m.vodPlaybackState = "PLAYBACK_LOADING")
    if CheckFinishedHandoff()
        m.vodPlaybackState = "PLAYBACK_FINISHED"
        m.top.state = "loading"
        m.video.state = "finished"
        OnVideoState({GetRoSGNode:source_node,node:m.video,GetData:state_data,data:"finished"})
        check_value("Consumed finish cannot publish a second terminal state", "loading", m.top.state)
        m.video.state = "playing"
        OnVideoState({GetRoSGNode:source_node,node:m.video,GetData:state_data,data:"playing"})
        check_value("Retired playing cannot reopen a finished generation", true, m.top.state = "loading" and m.vodPlaybackState = "PLAYBACK_FINISHED")
    end if
    if CheckObservedTrace() then CheckOwnedTrace()
    if CheckLegacyVideoTrace() then CheckLegacyOwnedState()
    if CheckAacFormatTrace() then CheckOwnedAacFormats()
    print "FAILURES="; m.failures.ToStr()
end sub

sub CheckOwnedTrace()
    print "FIXTURE_OBSERVATION_START"
    m.vodSourceInstalled = true
    m.vodPlaybackState = "PLAYBACK_LOADING"
    m.pendingVodSeek = 0
    m.previousVideoState = "loading"
    m.video.state = "playing"
    m.video.videoFormat = "H.265/HEVC"
    m.video.audioFormat = "AC-3"
    retired = {id:"retired-video", IsSameNode:match_proxy}
    OnVideoState({GetRoSGNode:source_node,node:retired,GetData:state_data,data:"playing"})
    OnVideoState({GetRoSGNode:source_node,node:m.video,GetData:state_data,data:"playing"})
    OnVideoState({GetRoSGNode:source_node,node:m.video,GetData:state_data,data:"playing"})
    m.video.state = "buffering"
    m.video.videoFormat = "TRACE_PRIVATE_OBSERVED"
    m.video.audioFormat = "TRACE_PRIVATE_AUDIO"
    OnVideoState({GetRoSGNode:source_node,node:m.video,GetData:state_data,data:"buffering"})
    m.video.state = "playing"
    OnVideoState({GetRoSGNode:source_node,node:retired,GetData:state_data,data:"playing"})
    if m.video.videoFormat = "TRACE_PRIVATE_OBSERVED" then
        ' La revisión anterior imprime formatos sólo en playing.
        OnVideoState({GetRoSGNode:source_node,node:m.video,GetData:state_data,data:"playing"})
    end if
end sub

sub CheckLegacyOwnedState()
    print "FIXTURE_LEGACY_START"
    m.osdMode = "live"
    m.acceptLiveVideoEvents = false
    m.video.state = "playing"
    m.video.videoFormat = "TRACE_PRIVATE"
    OnVideoState({GetRoSGNode:source_node,node:m.video,GetData:state_data,data:"playing"})
    m.acceptLiveVideoEvents = true
    OnVideoState({GetRoSGNode:source_node,node:m.video,GetData:state_data,data:"playing"})
    m.video.state = "error"
    m.video.errorCode = -3
    retired = {id:"old-renderer",IsSameNode:match_proxy}
    OnVideoState({GetRoSGNode:source_node,node:retired,GetData:state_data,data:"error"})
    OnVideoState({GetRoSGNode:source_node,node:m.video,GetData:state_data,data:"error"})
    m.video.errorCode = "TRACE_PRIVATE"
    OnVideoState({GetRoSGNode:source_node,node:m.video,GetData:state_data,data:"error"})
    m.osdMode = "vod"
    m.vodSourceInstalled = true
    m.vodPlaybackState = "PLAYBACK_LOADING"
    m.video.errorCode = -5
    OnVideoState({GetRoSGNode:source_node,node:m.video,GetData:state_data,data:"error"})
end sub

sub CheckOwnedAacFormats()
    print "FIXTURE_AAC_FORMAT_START"
    m.vodSourceInstalled = true
    m.pendingVodSeek = 0
    m.video.state = "playing"
    m.video.videoFormat = "avc"
    retired = {id:"retired-video", IsSameNode:match_proxy}
    for each format in ["aac_adif", "aac_adts", "aac_latm", "aac_not_a_roku_format"]
        m.vodPlaybackState = "PLAYBACK_LOADING"
        m.previousVideoState = "loading"
        m.video.audioFormat = format
        OnVideoState({GetRoSGNode:source_node,node:retired,GetData:state_data,data:"playing"})
        OnVideoState({GetRoSGNode:source_node,node:m.video,GetData:state_data,data:"playing"})
    end for
    m.vodPlaybackState = "PLAYBACK_LOADING"
    m.previousVideoState = "loading"
    m.video.audioFormat = "aac_adts"
    m.playingBridge = true
    OnVideoState({GetRoSGNode:source_node,node:m.video,GetData:state_data,data:"playing"})
end sub
