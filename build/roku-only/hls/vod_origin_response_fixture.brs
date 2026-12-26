function ReadHlsForSelection(uri as String, headers as Object) as String
    m.reads.Push(headers.fixture)
    return m.responses[uri]
end function

sub PrepareProbe()
    m.reads = []
    m.top = {headers:{fixture:"default"}, headerList:[{fixture:"first"}, {fixture:"second"}],
             hardware:{avc:true, hevc:false}, preferredHeight:720, pickedIndex:-1}
end sub

function Master(codec as String) as String
    nl = Chr(10)
    return "#EXTM3U" + nl + "#EXT-X-STREAM-INF:BANDWIDTH=1000000,RESOLUTION=1280x720,CODECS=" + Chr(34) + codec + Chr(34) + nl + "child.m3u8" + nl
end function

sub Main()
    m.failures = 0
    first = "https://first.invalid/path/master.m3u8"
    second = "https://second.invalid/path/master.m3u8"
    m.responses = {}
    m.responses[first] = "<html>fixture status</html>"
    m.responses[second] = Master("avc1.64001e")
    PrepareProbe()
    ProbeCompatibleHls([first, second])
    check_value("non-HLS body tries the alternate with its own headers", "first|second", m.reads.Join("|"))
    check_value("non-HLS body cannot own playback", 1, m.top.pickedIndex)
    check_value("valid alternate resolves child URI", "https://second.invalid/path/child.m3u8", m.top.okUrl)
    check_value("valid alternate classifies selected", "selected", m.top.selectionStatus)

    m.responses[second] = Master("hvc1.1.6.L120")
    PrepareProbe()
    ProbeCompatibleHls([first, second])
    check_value("mixed invalid and incompatible remains unresolved", "transport_unverified", m.top.selectionStatus)
    check_value("no URL is promoted from non-HLS response", "", m.top.okUrl)

    m.responses[first] = Master("synthetic-unknown-codec")
    PrepareProbe()
    ProbeCompatibleHls([first, second])
    check_value("valid master with unknown codec still delegates", first, m.top.okUrl)
    check_value("unknown codec does not imply invalid playlist", "unverified", m.top.selectionStatus)

    m.responses[first] = "#EXTM3U" + Chr(10) + "#EXT-X-STREAM-INF:BANDWIDTH=100000"
    PrepareProbe()
    ProbeCompatibleHls([first])
    check_value("unrecognized HLS with header remains delegated", first, m.top.okUrl)
    check_value("partial HLS syntax is not explicit codec rejection", "unverified", m.top.selectionStatus)

    PrepareProbe()
    ProbeCompatibleHls([second])
    check_value("explicit incompatibility still rejects single source", "incompatible", m.top.selectionStatus)
    check_value("explicit rejection has no URL", "", m.top.okUrl)
    print "FAILURES="; m.failures.ToStr()
end sub
