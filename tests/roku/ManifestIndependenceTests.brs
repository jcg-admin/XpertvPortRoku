sub Main()
    m.failures = 0
    lf = Chr(10)
    header = "#EXTM3U" + lf + "#EXT-X-TARGETDURATION:6" + lf
    primary = header + "#EXT-X-MEDIA-SEQUENCE:7" + lf + "#EXTINF:6," + lf + "https://main.invalid/live_7.ts" + lf
    independent = "#EXT-X-INDEPENDENT-SEGMENTS" + lf
    fallback = header + independent + "#EXT-X-MEDIA-SEQUENCE:8" + lf + "#EXTINF:6," + lf + "https://backup.invalid/live_8.ts" + lf
    ResetWindow()
    m.candHeaders = [{fixture:"primary"},{fixture:"alternate"}]
    m.first = primary
    m.second = ""
    initial = AccumulateAndBuild()
    m.hasServedMedia = true
    m.second = fallback
    duplicate = AccumulateAndBuild()
    check_value("A repeated media list keeps ownership and the existing window", true, duplicate = initial and m.candIdx = 0 and m.nextIdx = 1)
    m.first = ""
    body = AccumulateAndBuild()
    check_value("An alternate does not assert independence for retained primary segments", true, Instr(1, body, independent) = 0 and Instr(1, body, "https://main.invalid/live_7.ts") > 0 and Instr(1, body, "https://backup.invalid/live_8.ts") > 0 and m.nextIdx = 2)
    check_value("A promoted alternate keeps its URL and own headers", true, m.candIdx = 1 and m.srcUrl = m.secondary and m.headers <> invalid and m.headers.fixture = "alternate")
    ResetWindow()
    m.first = primary
    m.second = ""
    initial = AccumulateAndBuild()
    m.hasServedMedia = true
    m.first = primary.Replace(":7", ":6").Replace("live_7.ts", "live_6.ts")
    retained = AccumulateAndBuild()
    check_value("With no usable alternate the proxy keeps the same absolute window", true, retained = initial and m.candIdx = 0 and m.nextIdx = 1)
    print "FAILURES="; m.failures
end sub

sub ResetWindow()
    m.hasServedMedia = false
    m.primary = "https://main.invalid/video"
    m.secondary = "https://backup.invalid/video"
    m.candUrls = [m.primary, m.secondary]
    m.candHeaders = [{}, {}]
    m.candIdx = 0
    m.srcUrl = m.primary
    m.segmentOrigin = ""
    m.lastSourceSeq = -1
    m.lastSourceDisc = -1
    m.hiNum = -1.0
    m.nextIdx = 0
    m.headerTpl = ""
    m.segKeys = []
    m.segBlk = {}
    m.idxOf = {}
    m.discBefore = {}
    m.discNext = 0
    m.emitDiscSeq = false
    m.requests = []
    m.windowEnded = false
end sub

function FetchManifest(url as String, headers as Object) as String
    m.requests.Push(url)
    if url = m.primary then return m.first
    return m.second
end function
