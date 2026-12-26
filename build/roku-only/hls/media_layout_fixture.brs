function FetchManifest(url as String, headers as Object) as String
    if url = m.alternate then return m.body
    return ""
end function
function same_node(other as Object) as Boolean
    return m.id = other.id
end function
function event_node() as Object
    return m.node
end function
function event_data() as Dynamic
    return m.reason
end function
sub PlayUrl(url as String, headers as Object)
    m.plays.Push({url:url, hint:headers.fixture})
end sub

sub prepare_case()
    reset_window()
    m.plays = []
    m.primary = "https://primary.invalid/live.m3u8"
    m.alternate = "https://alternate.invalid/fmp4/media.m3u8"
    m.candUrls = [m.primary, m.alternate]
    m.candHeaders = [{fixture:"primary"}, {fixture:"alternate"}]
    m.candIdx = 0
    m.liveGen = 2
    m.top = {id:"current",generation:2,isSameNode:same_node}
    m.proxyTask = m.top
    m.lastDirectUrl = m.primary
    m.streamHeaders = m.candHeaders[0]
end sub
sub check_native_layout(label as String, details as String)
    prepare_case()
    m.body = "#EXTM3U" + Chr(13) + Chr(10) + details + Chr(10)
    m.body = m.body + "#EXT-X-MEDIA-SEQUENCE:20" + Chr(10) + "#EXTINF:2," + Chr(10) + "media.m4s" + Chr(10)
    out = AccumulateAndBuild()
    check_value(label + " not rewritten", "", out)
    check_value(label + " has a native handoff", "media_layout_hls_directo", m.top.error)
    check_value(label + " leaves window untouched", 0, m.nextIdx)
    if m.top.error <> invalid
        event = {GetRoSGNode:event_node,GetData:event_data,node:m.top,reason:m.top.error}
        OnProxyError(event)
        OnProxyError(event)
    end if
    check_value(label + " hands off once", 1, m.plays.Count())
    route = m.plays[0]
    if route = invalid then route = {}
    check_value(label + " routes to discovered alternate", m.alternate, route.url)
    check_value(label + " preserves alternate headers", "alternate", route.hint)
end sub
sub Main()
    m.failures = 0
    nl = Chr(10)
    check_native_layout("Initialization map", "#EXT-X-MAP:URI=" + Chr(34) + "init.mp4" + Chr(34))
    check_native_layout("Byte range", "#EXT-X-BYTERANGE:4000@0")
    prepare_case()
    m.body = "#EXTM3U" + nl + "#EXT-X-MEDIA-SEQUENCE:20" + nl
    m.body = m.body + "#EXTINF:2,Title contains #EXT-X-MAP:" + nl + "normal.ts" + nl
    check_value("Ordinary media still proxies", true, Instr(1, AccumulateAndBuild(), "normal.ts") > 0)
    check_value("Title text does not trigger handoff", invalid, m.top.error)
    print "FAILURES="; m.failures.ToStr()
end sub
