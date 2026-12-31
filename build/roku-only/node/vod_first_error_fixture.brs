function match_proxy(other as Object) as Boolean
    return m.id = other.id
end function
function source_node() as Object
    return m.node
end function
function state_data() as String
    return m.data
end function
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
    m.hostStarts.Push(index)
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
sub SubOff()
end sub
sub ApplyScreenFormat()
end sub
sub InitFixture()
    m.osdMode = "vod"
    m.vodPlaybackState = "PLAYBACK_LOADING"
    m.vodIgnoreTerminal = true
    m.vodSourceInstalled = false
    m.vodGen = 11
    m.liveGen = 11
    m.playStartedAt = 0
    m.playingVod = true
    m.video = {id:"active-video",IsSameNode:match_proxy,state:"error",content:{}}
    m.top = {state:"buffering"}
    m.vodUrlIdx = 0
    m.vodUrls = ["fixture-current", "fixture-alternate"]
    m.hostStarts = []
    m.preserveSubsOnPlay = false
    m.vodDuration = 0
    m.progressFill = {}
    m.menuOpen = true
    m.audioMenuPlaybackSerial = 4
end sub
sub Main()
    m.failures = 0
    InitFixture()
    OnVideoState({GetRoSGNode:source_node,node:m.video,GetData:state_data,data:"error"})
    check_value("Old Video error before a replacement is installed is ignored", 0, m.hostStarts.Count())
    PlayUrl("https://synthetic.invalid/next.mp4", invalid, false, "mp4")
    m.video.state = "error"
    OnVideoState({GetRoSGNode:source_node,node:m.video,GetData:state_data,data:"error"})
    check_value("Replacement error before buffering starts its next origin", 1, m.hostStarts.Count())
    InitFixture()
    PlayUrl("https://synthetic.invalid/next.mp4", invalid, false, "mp4")
    m.video.state = "buffering"
    OnVideoState({GetRoSGNode:source_node,node:m.video,GetData:state_data,data:"error"})
    check_value("Discrepant late error cannot consume replacement alternate", 0, m.hostStarts.Count())
    m.video.state = "stopped"
    OnVideoState({GetRoSGNode:source_node,node:m.video,GetData:state_data,data:"stopped"})
    check_value("Transient stopped remains suppressed during replacement", "buffering", m.top.state)
    if CheckAccessErrors() then CheckNativeAccessErrors()
    print "FAILURES="; m.failures.ToStr()
end sub

sub CheckNativeAccessErrors()
    for each category in ["drm", "http"]
        InitFixture()
        PlayUrl("https://synthetic.invalid/next.mp4", invalid, false, "mp4")
        m.video.state = "error"
        m.video.errorInfo = {category:category,errcode:0,dbgmsg:"http 403"}
        OnVideoState({GetRoSGNode:source_node,node:m.video,GetData:state_data,data:"error"})
        check_value("Access or ambiguous HTTP cannot consume alternate: " + category,0,m.hostStarts.Count())
        check_value("Access or ambiguous HTTP reaches terminal failure: " + category,"PLAYBACK_FAILED",m.vodPlaybackState)
    end for
    InitFixture()
    PlayUrl("https://synthetic.invalid/next.mp4", invalid, false, "mp4")
    m.video.state = "error"
    m.video.errorInfo = {category:"mediaplayer",errcode:1}
    OnVideoState({GetRoSGNode:source_node,node:m.video,GetData:state_data,data:"error"})
    check_value("Existing non-access startup fallback remains available",1,m.hostStarts.Count())
end sub
