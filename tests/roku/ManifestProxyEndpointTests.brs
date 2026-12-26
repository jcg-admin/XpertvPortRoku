function FixtureAddress() as Object
    return {port:0, SetPort:SetFixturePort}
end function
sub SetFixturePort(port as Integer)
    m.port = port
end sub
function FixtureSocket() as Object
    return {recorded:m.recorded, SetMessagePort:Ignore, SetAddress:OnBind, NotifyReadable:Ignore, Listen:Ignore, eOK:SocketRefuses}
end function
sub Ignore(value as Dynamic)
end sub
sub OnBind(address as Object)
    m.recorded.port = address.port
end sub
function SocketRefuses() as Boolean
    return false
end function
function SameNode(other as Object) as Boolean
    return m.id = other.id
end function
function EventNode() as Object
    return m.source
end function
function EventData() as Dynamic
    return m.value
end function
sub PlayUrl(url as String, headers as Object)
    m.openUrl = url
    m.openCalls += 1
    m.openHeader = headers.marker
end sub
sub Main()
    m.failures = 0
    m.recorded = {port:0}
    m.top = {srcUrl:"fixture-only",headers:{}}
    RunProxy()
    check_value("Manifest listener requests configured port", 8888, m.recorded.port)
    check_value("Inert bind failure preserves normal error", "socket_bind_failed", m.top.error)
    m.openUrl = ""
    m.openCalls = 0
    m.streamHeaders = {marker:"synthetic"}
    m.liveGen = 3
    m.proxyTask = {id:"current", generation:3, IsSameNode:SameNode}
    event = {source:m.proxyTask, value:true, GetRoSGNode:EventNode, GetData:EventData}
    OnProxyReady(event)
    check_value("Player uses the same port and unchanged loopback path", "http://127.0.0.1:8888/live.m3u8", m.openUrl)
    check_value("Player preserves headers", "synthetic", m.openHeader)
    event.source = {id:"other", generation:3, IsSameNode:SameNode}
    OnProxyReady(event)
    check_value("Foreign proxy cannot open playback", 1, m.openCalls)
    event.source = m.proxyTask
    event.value = false
    OnProxyReady(event)
    check_value("Unready proxy cannot open playback", 1, m.openCalls)
    print "FAILURES="; m.failures
end sub
