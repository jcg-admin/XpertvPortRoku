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
    m.routes = []
    m.osdMode = "live"
    m.acceptLiveVideoEvents = true
    m.playingVod = false
    m.playStartedAt = 0
    m.liveGen = 11
    m.spinner = {}
    m.video = {errorCode:-3}
    m.top = {}
    m.lastDirectUrl = "http://primary.invalid/live.m3u8"
    m.streamHeaders = {fixture:"primary"}
    alternate = "http://alternate.invalid/live.m3u8"
    m.liveBackupUrls = [alternate]
    m.liveBackupHeaders = [{fixture:"alternate"}]
    old = {id:"old",generation:11,control:"RUN",isSameNode:match_proxy}
    m.proxyTask = old
    m.video.state = "buffering"
    OnVideoState({GetData:state_data,data:"error"})
    check_value("Queued mismatching error cannot switch routes", 0, m.routes.Count())
    check_value("Queued mismatching error preserves backup", 1, m.liveBackupUrls.Count())
    m.routes = []
    m.liveBackupUrls = [alternate]
    m.liveBackupHeaders = [{fixture:"alternate"}]
    m.proxyTask = old
    old.control = "RUN"
    m.video.state = "error"
    OnVideoState({GetData:state_data,data:"error"})
    check_value("Video error takes the alternate route", alternate, m.routes[0].url)
    check_value("Video alternate retains its own request headers", "alternate", m.routes[0].selected)
    check_value("Video failover stops former proxy", "STOP", old.control)
    OnProxyError({GetData:state_data,GetRoSGNode:source_node,data:"socket_fallo",node:old})
    check_value("Former proxy cannot relaunch after Video failover", 1, m.routes.Count())
    check_value("The current route remains the alternate", alternate, m.routes.Peek().url)
    check_value("Alternate removed from retry list", 0, m.liveBackupUrls.Count())
    print "FAILURES="; m.failures.ToStr()
end sub
