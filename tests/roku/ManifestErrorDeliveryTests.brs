sub IgnoreProxyRemoval(field as String)
end sub
function IsReadable() as Boolean
    return true
end function
function Receive(buf as Dynamic, offset as Integer, size as Integer) as Integer
    return m.received
end function
sub Close()
    m.timeline.Push("close:" + m.top.error)
end sub
sub SendManifest(client as Object, body as String)
    m.timeline.Push("send:" + body)
end sub
function AccumulateAndBuild() as String
    m.requiresDirectMaster = m.testMaster
    m.directHandoffReason = m.testReason
    return m.testBody
end function
function SameNode(other as Object) as Boolean
    return m.identity = other.identity
end function
function EventNode() as Object
    return m.sender
end function
sub PlayUrl(url as String, headers as Object)
    m.calls.Push(url + ":" + headers.fixture)
    m.retiredBeforePlay = m.proxyTask = invalid
end sub
sub Main()
    m.failures = 0
    for each scenario in [{bytes:1, master:true, body:""}, {bytes:1, master:true, body:"", reason:"init_map_requires_native"}, {bytes:1, master:false, body:"media"}, {bytes:0, master:false, body:""}]
        m.top = {error:""}
        m.timeline = []
        m.hits = 0
        m.buf = invalid
        m.testMaster = scenario.master
        m.testReason = scenario.reason
        m.testBody = scenario.body
        client = {IsReadable:IsReadable, Receive:Receive, Close:Close, received:scenario.bytes}
        client.top = m.top
        client.timeline = m.timeline
        ServeOne(client)
        if scenario.master
            pendingError = m.top.error
            check_value("Master notification follows response and close", "send:|close:", m.timeline.Join("|"))
            expectedReason = scenario.reason
            if expectedReason = invalid then expectedReason = "master_playlist_requires_native"
            check_value("Manifest emits its delegation reason", expectedReason, pendingError)
        else if scenario.bytes > 0
            check_value("Media response does not delegate", "", m.top.error)
        else
            check_value("Disconnected client does not delegate", "", m.top.error)
        end if
    end for
    m.calls = []
    m.liveGen = 13
    m.lastDirectUrl = "https://source.invalid/original.m3u8"
    m.streamHeaders = {fixture:"original"}
    owner = {generation:13, identity:"current", control:"RUN", IsSameNode:SameNode, UnobserveField:IgnoreProxyRemoval}
    m.proxyTask = owner
    stale = {generation:12, identity:"retired", control:"RUN", IsSameNode:SameNode}
    OnProxyError({GetRoSGNode:EventNode,sender:stale})
    check_value("Retired owner cannot delegate", 0, m.calls.Count())
    notice = {GetRoSGNode:EventNode,sender:owner}
    OnProxyError(notice)
    check_value("Owned error delegates to original URL and headers", "https://source.invalid/original.m3u8:original", m.calls[0])
    check_value("Proxy revoked before direct playback", true, m.retiredBeforePlay and owner.control = "STOP")
    OnProxyError(notice)
    check_value("Duplicate error cannot replay", 1, m.calls.Count())
    print "FAILURES="; m.failures
end sub
