function FetchManifest(url as String, headers as Object) as String
    m.fetches.Push({url: url, marker: headers.fixture})
    if url <> m.alternate then return ""
    nl = Chr(10)
    return "#EXTM3U" + nl + "#EXT-X-STREAM-INF:BANDWIDTH=650000" + nl + "variant.m3u8" + nl
end function
function same_node(other as Object) as Boolean
    return other.id = m.id
end function
function event_node() as Object
    return m.node
end function
function event_data() as String
    return m.reason
end function
sub PlayUrl(url as String, headers as Object)
    m.plays.Push({url: url, marker: headers.fixture})
end sub
sub Main()
    m.failures = 0
    m.fetches = []
    m.plays = []
    m.primary = "http://primary.invalid/live.m3u8"
    m.alternate = "http://alternate.invalid/live.m3u8"
    m.top = {id: "active", generation: 2, isSameNode: same_node}
    m.candUrls = [m.primary, m.alternate]
    m.candHeaders = [{fixture: "primary"}, {fixture: "alternate"}]
    m.candIdx = 0
    m.liveGen = 2
    m.proxyTask = m.top
    m.lastDirectUrl = m.primary
    m.streamHeaders = m.candHeaders[0]
    result = AccumulateAndBuild()
    check_value("Master not proxied as a segment list", "", result)
    check_value("Primary retried before alternate master", 4, m.fetches.Count())
    check_value("Alternate request retains its own headers", "alternate", m.fetches[3].marker)
    check_value("Master handoff signal", "master_hls_directo", m.top.error)
    OnProxyError({GetRoSGNode: event_node, GetData: event_data, node: m.top, reason: m.top.error})
    check_value("Master handoff plays once", 1, m.plays.Count())
    check_value("Direct player receives encountered master", m.alternate, m.plays[0].url)
    check_value("Direct player receives encounter-specific headers", "alternate", m.plays[0].marker)
    OnProxyError({GetRoSGNode: event_node, GetData: event_data, node: {id: "retired",generation: 2,isSameNode:same_node}, reason: m.top.error})
    OnProxyError({GetRoSGNode: event_node, GetData: event_data, node: {id: "active",generation: 1,isSameNode:same_node}, reason: m.top.error})
    check_value("Retired node and generation cannot play", 1, m.plays.Count())
    ' Un callback ordinario corresponde a un proxy nuevo, no al ya retirado.
    m.proxyTask = {id: "ordinary", generation: 2, isSameNode: same_node}
    OnProxyError({GetRoSGNode: event_node, GetData: event_data, node: m.proxyTask, reason: "socket_fallo"})
    check_value("Ordinary proxy failure still plays primary", m.primary, m.plays[1].url)
    check_value("Ordinary proxy failure retains primary headers", "primary", m.plays[1].marker)
    print "FAILURES="; m.failures.ToStr()
end sub
