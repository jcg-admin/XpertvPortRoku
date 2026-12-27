sub Main()
    m.failures = 0
    ResetWindow()
    lf = Chr(10)
    header = "#EXTM3U" + lf + "#EXT-X-TARGETDURATION:6" + lf + "#EXT-X-MEDIA-SEQUENCE:42" + lf
    first = "#EXTINF:6," + lf + "fragmentA?part=one" + lf
    second = "#EXTINF:6," + lf + "fragmentB" + lf
    third = "#EXTINF:6," + lf + "known.ts" + lf
    m.first = header + first + second + third
    body = AccumulateAndBuild()
    check_value("Opaque relative media keeps its exact URI and query", first, m.segBlk["0"])
    check_value("Opaque relative media is not merged into the next segment", 3, m.servedN)
    check_value("Legacy extension-based media stays admitted", true, Instr(1, body, third) > 0)
    ResetWindow()
    IngestManifest(header + "notASegment" + lf, m.primary)
    check_value("An opaque line without EXTINF is not admitted", 0, m.nextIdx)
    print "FAILURES="; m.failures
end sub
sub ResetWindow()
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
end sub

function FetchManifest(url as String, headers as Object) as String
    m.requests.Push(url)
    if url = m.primary then return m.first
    return m.second
end function
