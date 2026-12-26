function PROXY_PORT() as Integer
    return 8765
end function
function live_match(other as Object) as Boolean
    return m.id = other.id
end function
function live_node() as Object
    return m.node
end function
function route_data() as Dynamic
    return m.data
end function
sub PlayUrl(url as String, headers = invalid as Dynamic, isLive = true as Boolean, fmt = "hls" as String)
    m.routes.Push({uri:url, live:isLive})
end sub
sub ClosePlayerMenu()
end sub
sub RetireVodSelection()
end sub
sub SetVodPlaybackState(state as String)
end sub
sub ClearPlaybackError()
end sub
sub Main()
    m.failures = 0
    m.routes = []
    m.liveGen = 7
    m.vodGen = 8
    m.liveOsd = {}
    m.osdTitle = {}
    m.osdCategory = {}
    m.osdProgram = {}
    m.osdChNumber = {}
    m.liveBadge = {}
    m.liveBadgeLbl = {}
    m.top = {vodTitle:"synthetic"}
    m.lastDirectUrl = "http://live.invalid/stream.m3u8"
    m.streamHeaders = {}
    first = {id:"old-live", generation:7, control:"RUN", isSameNode:live_match}
    m.proxyTask = first
    m.osdMode = "live"
    vod = "http://vod.invalid/video.m3u8"
    OnVodUrlSet({GetData:route_data,data:vod})
    check_value("VOD starts on the requested route", vod, m.routes[0].uri)
    check_value("VOD starts as non-live", false, m.routes[0].live)
    check_value("Former live proxy is stopped on VOD entry", "STOP", first.control)
    OnProxyReady({GetRoSGNode:live_node,GetData:route_data,node:first,data:true})
    OnProxyError({GetRoSGNode:live_node,GetData:route_data,node:first,data:"socket_fallo"})
    check_value("Former live callbacks cannot relaunch playback", 1, m.routes.Count())
    check_value("VOD remains as the latest selected route", vod, m.routes.Peek().uri)
    print "FAILURES="; m.failures.ToStr()
end sub
