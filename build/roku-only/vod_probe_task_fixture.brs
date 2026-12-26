function ReadHlsForSelection(url as String, headers as Object) as String
    m.fetched.Push(headers.fixture)
    return m.bodies[url]
end function
function Master(codec as String) as String
    nl = Chr(10)
    return "#EXTM3U" + nl + "#EXT-X-STREAM-INF:BANDWIDTH=1000000,CODECS=" + Chr(34) + codec + Chr(34) + nl + "child.m3u8" + nl
end function
sub Main()
    m.failures = 0
    m.fetched = []
    a = "http://synthetic.invalid/primary/index.m3u8"
    b = "http://synthetic.invalid/alternate/index.m3u8"
    m.top = {headers:{fixture:"default"}, headerList:[{fixture:"first"},{fixture:"second"}], hardware:{avc:true,hevc:false}, preferredHeight:720}
    m.bodies = {}
    m.bodies[a] = "not a manifest"
    m.bodies[b] = Master("avc1.640028")
    ProbeCompatibleHls([a,b])
    check_value("Malformed first response does not stop fallback", 1, m.top.pickedIndex)
    check_value("Alternate keeps its own request metadata", "first|second", m.fetched[0] + "|" + m.fetched[1])
    check_value("Explicit AVC resolved on alternate base", "http://synthetic.invalid/alternate/child.m3u8", m.top.okUrl)
    check_value("Alternate is selected", "selected", m.top.selectionStatus)
    m.bodies[b] = Master("hvc1.1.6")
    ProbeCompatibleHls([a,b])
    check_value("Malformed plus HEVC does not establish incompatibility", "transport_unverified", m.top.selectionStatus)
    check_value("Unverified failure does not launch a route", "", m.top.okUrl)
    m.bodies[a] = m.bodies[b]
    ProbeCompatibleHls([a,b])
    check_value("All explicit HEVC rejections establish incompatibility", "incompatible", m.top.selectionStatus)
    print "FAILURES="; m.failures.ToStr()
end sub
