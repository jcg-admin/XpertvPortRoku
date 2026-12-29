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
function SendManifest(client as Object, body as String) as Boolean
    m.timeline.Push("send:" + body)
    return true
end function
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
sub PlayUrl(url as String, headers as Object, isLive = true as Boolean, format = "hls" as String)
    m.dashFormat = format
    m.dashIsLive = isLive
    m.dashUrl = url
    m.dashHeaders = headers
    m.calls.Push(url + ":" + headers.fixture)
    m.retiredBeforePlay = m.proxyTask = invalid
end sub
sub Main()
    m.failures = 0
    for each scenario in [{bytes:1, master:true, body:""}, {bytes:1, master:true, body:"", reason:"init_map_requires_native"}, {bytes:1, master:false, body:"https://media.invalid/clip.ts"}, {bytes:0, master:false, body:""}]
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
    CheckInitialOriginRelativePaths()
    if CheckProxyStartup() then CheckNativeWhenProxyUnobserved()
    if CheckDashStartup() then CheckNativeDashStartup()
    print "FAILURES="; m.failures
end sub

sub CheckInitialOriginRelativePaths()
    lineBreak = Chr(10)
    for each segmentUri in ["fragments/first.ts?part=1", "/live/first.ts", "//media.invalid/live/first.ts", "https://media.invalid/live/first.ts"]
        m.top = {error:""}
        m.timeline = []
        m.candIdx = 0
        m.hasServedMedia = false
        m.testMaster = false
        m.testReason = ""
        m.testBody = "#EXTM3U" + lineBreak + "#EXTINF:6," + lineBreak + segmentUri + lineBreak
        client = {IsReadable:IsReadable, Receive:Receive, Close:Close, received:1, top:m.top, timeline:m.timeline}
        ServeOne(client)
        if Left(segmentUri, 8) = "https://"
            check_value("Absolute primary segments still use the projected window", true, m.top.error = "" and Instr(1,m.timeline[0],segmentUri) > 0)
        else
            check_value("Initial relative URI delegates after closing loopback response: " + segmentUri, true, m.top.error = "relative_segments_require_native" and m.timeline.Join("|") = "send:|close:")
        end if
    end for
end sub

function MakeFixtureProxy() as Object
    return m.nextProxy
end function
function ObserveFixtureProxy(field as String, callback as String) as Boolean
    return field <> m.rejected
end function
sub CheckNativeWhenProxyUnobserved()
    sourceUrl = "https://media.invalid/live.m3u8"
    headers = {fixture:"primary"}
    for each field in ["ready", "error"]
        m.calls = []
        rejected = {rejected:field, ObserveField:ObserveFixtureProxy, UnobserveField:IgnoreProxyRemoval}
        m.nextProxy = rejected
        StartLive(sourceUrl, headers)
        direct = m.calls.Count() = 1 and m.proxyTask = invalid and rejected.control <> "RUN"
        if direct then direct = m.calls[0] = sourceUrl + ":primary"
        check_value("Unobserved proxy starts native once when rejecting " + field, true, direct)
    end for
    m.calls = []
    accepted = {rejected:"", ObserveField:ObserveFixtureProxy, UnobserveField:IgnoreProxyRemoval}
    m.nextProxy = accepted
    StartLive(sourceUrl, headers)
    check_value("Observed proxy owns startup without direct play", true, m.calls.Count() = 0 and accepted.control = "RUN" and accepted.generation = m.liveGen)
end sub

sub CheckNativeDashStartup()
    RetireProxyForVod()
    m.dashFormat = ""
    url = "https://fixture.invalid/live.MPD?token=synthetic"
    headers = {Synthetic:"source", fixture:"primary"}
    m.nextProxy = {rejected:"", ObserveField:ObserveFixtureProxy, UnobserveField:IgnoreProxyRemoval}
    StartLive(url, headers)
    check_value("Explicit live MPD retains URL and headers and bypasses the HLS proxy", true, m.proxyTask = invalid and m.dashFormat = "dash" and m.dashIsLive and m.dashUrl = url and m.dashHeaders.Synthetic = "source")
end sub
