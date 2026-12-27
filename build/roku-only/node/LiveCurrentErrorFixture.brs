sub IgnoreProxyRemoval(field as String)
end sub
function SafeStr(value as Dynamic) as String
    if value = invalid then return ""
    return value.ToStr()
end function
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
sub Main()
    m.failures = 0
    m.osdMode = "live"
    m.acceptLiveVideoEvents = true
    m.liveGen = 11
    m.playStartedAt = 0
    m.playingVod = false
    m.video = {id:"active-video",IsSameNode:match_proxy,state:"buffering", content:{}}
    m.top = {state:"buffering"}
    m.streamHeaders = {fixture:"retained-current"}
    m.liveBackupUrls = ["synthetic-alternate"]
    m.liveBackupHeaders = [{fixture:"alternate-context"}]
    m.routes = []
    OnVideoState({GetRoSGNode:source_node,node:m.video,GetData:state_data,data:"error"})
    check_value("Discrepant Live error leaves the alternate pair pending", true, m.liveBackupUrls.Count() = 1 and m.liveBackupHeaders.Count() = 1)
    check_value("Discrepant Live error does not restart current source", 0, m.routes.Count())
    m.liveBackupUrls = ["synthetic-alternate"]
    m.liveBackupHeaders = [{fixture:"alternate-context"}]
    m.routes = []
    owner = {id:"first-live-proxy", IsSameNode:match_proxy, generation:11, control:"RUN",UnobserveField:IgnoreProxyRemoval}
    m.proxyTask = owner
    m.lastDirectUrl = "synthetic-original"
    m.video.state = "error"
    OnVideoState({GetRoSGNode:source_node,node:m.video,GetData:state_data,data:"error"})
    check_value("Current Live error starts the alternate exactly once", 1, m.routes.Count())
    check_value("Current Live recovery preserves the alternate context", "synthetic-alternate:alternate-context", m.routes[0].url + ":" + m.routes[0].selected)
    check_value("Direct alternate retires previous proxy owner", true, m.proxyTask = invalid and owner.control = "STOP")
    m.video.state = "playing"
    OnProxyError({GetRoSGNode:source_node,node:owner})
    check_value("Late proxy failure cannot displace the direct alternate", 1, m.routes.Count())
    print "FAILURES="; m.failures.ToStr()
end sub
