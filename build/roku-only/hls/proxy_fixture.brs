function FetchManifest(url as String, headers as Object) as String
    return m.body
end function
sub IngestManifest(body as String, origin as String)
    m.ingested = m.ingested + 1
    if m.nextIdx = 0 then m.nextIdx = 1
end sub
sub Main()
    m.failures = 0
    m.ingested = 0
    m.nextIdx = 0
    m.candIdx = 0
    m.candUrls = ["https://origin.invalid/live.m3u8"]
    m.candHeaders = [{}]
    m.top = {}
    m.segKeys = []
    m.body = "#EXTM3U" + Chr(10) + "#EXT-X-STREAM-INF:BANDWIDTH=2000000,CODECS=" + Chr(34) + "avc1.640028" + Chr(34) + Chr(10) + "child.m3u8" + Chr(10)
    check_value("master never becomes rewritten media", "", AccumulateAndBuild())
    check_value("master never enters segment accumulator", 0, m.ingested)
    check_value("live path requests native master handling", "master_hls_directo", m.top.error)
    m.body = "#EXTM3U" + Chr(10) + "#EXT-X-TARGETDURATION:2" + Chr(10) + "#EXTINF:2," + Chr(10) + "seg0.ts"
    m.top.error = ""
    AccumulateAndBuild()
    check_value("media playlist reaches segment accumulator", true, m.ingested > 0)
    print "FAILURES="; m.failures
end sub
