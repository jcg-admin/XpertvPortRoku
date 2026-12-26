function route_matches(other as Object) as Boolean
    return m.id = other.id
end function
function event_node() as Object
    return m.node
end function
function event_value() as Dynamic
    return m.value
end function
function FetchManifest(url as String, headers as Object) as String
    m.reads.Push({route:"live", uri:url, marker:headers.fixture})
    return m.fixtureMaster
end function
function ReadHlsForSelection(url as String, headers as Object) as String
    m.reads.Push({route:"vod", uri:url, marker:headers.fixture})
    return m.fixtureMaster
end function
sub PlayUrl(uri as String, headers as Object, isLive = true as Boolean, format = "hls" as String)
    m.launches.Push({uri:uri, live:isLive, format:format, marker:headers.fixture})
end sub
sub StopVodDurTask()
end sub
sub StopTsProxy()
end sub
sub StartTsAudioProxy(uri as String, headers as Object, audio as String, target as Integer)
end sub
sub StartVodDurTask(uri as String, headers as Object)
end sub
function TryNextVodVariant(reason as String) as Boolean
    return false
end function
sub SetVodPlaybackState(state as String)
end sub
sub Main()
    m.failures = 0
    m.launches = []
    m.reads = []
    m.master = "http://synthetic.invalid/title/master.m3u8"
    m.child = "http://synthetic.invalid/title/avc.m3u8"
    headers = {fixture:"shared"}
    nl = Chr(10)
    m.fixtureMaster = "#EXTM3U" + nl + "#EXT-X-STREAM-INF:BANDWIDTH=650000,RESOLUTION=640x360,CODECS=" + Chr(34) + "avc1.64001e" + Chr(34) + nl + "avc.m3u8" + nl
    owner = {id:"live",generation:10,control:"RUN",isSameNode:route_matches}
    m.liveGen = 10
    m.top = owner
    m.proxyTask = owner
    m.lastDirectUrl = m.master
    m.streamHeaders = headers
    m.candUrls = [m.master]
    m.candHeaders = [headers]
    m.candIdx = 0
    check_value("Live master is not a media-window playlist", "", AccumulateAndBuild())
    check_value("Live reports the master handoff", "master_hls_directo", owner.error)
    OnProxyError({GetRoSGNode:event_node,GetData:event_value,node:owner,value:owner.error})
    check_value("Live selects original master for Video", m.master, m.launches[0].uri)
    check_value("Live marks Video content as live", true, m.launches[0].live)

    probe = {id:"vod",generation:11,attempt:1,isSameNode:route_matches,hardware:{avc:true,hevc:false},
             headers:headers,headerList:[headers],preferredHeight:360,hlsSelection:true}
    m.top = probe
    m.probeTask = probe
    m.vodGen = 11
    m.vodProbeAttempt = 1
    m.vodProbeOffset = 0
    m.vodUrls = [m.master]
    m.vodUrlHeaders = [headers]
    m.vodVariants = [{format:"hls"}]
    m.vodVariantIdx = 0
    m.spinner = {}
    ProbeCompatibleHls([m.master])
    check_value("VOD parser resolves relative compatible child", m.child, probe.okUrl)
    check_value("VOD selector reports compatible outcome", "selected", probe.selectionStatus)
    OnVodHostPicked({GetRoSGNode:event_node,GetData:event_value,node:probe,value:probe.okUrl})
    check_value("VOD launches selected child, not master", m.child, m.launches[1].uri)
    check_value("VOD marks Video content as non-live", false, m.launches[1].live)
    check_value("Both paths fetch the same synthetic master", m.reads[0].uri, m.reads[1].uri)
    check_value("Routes reuse the same synthetic headers", m.launches[0].marker, m.launches[1].marker)
    check_value("Both route requests remain HLS", "hls|hls", m.launches[0].format + "|" + m.launches[1].format)
    check_value("One launch per route", 2, m.launches.Count())
    probe.hardware = {hevc:false}
    ProbeCompatibleHls([m.master])
    check_value("Unverified AVC capability is not an incompatibility", "unverified", probe.selectionStatus)
    check_value("Unverified VOD retains the original master", m.master, probe.okUrl)
    check_value("Running selector alone does not launch Video", 2, m.launches.Count())
    print "FAILURES="; m.failures.ToStr()
end sub
