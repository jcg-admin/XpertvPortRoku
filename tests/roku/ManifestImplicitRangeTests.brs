sub Main()
    m.failures = 0
    ResetWindow()
    lf = Chr(10)
    header = "#EXTM3U" + lf + "#EXT-X-VERSION:4" + lf + "#EXT-X-TARGETDURATION:6" + lf + "#EXT-X-MEDIA-SEQUENCE:42" + lf
    head = "#EXTINF:6," + lf + "#EXT-X-BYTERANGE:500@0" + lf + "synthetic.ts" + lf
    implicitRange = "#EXTINF:6," + lf + "#EXT-X-BYTERANGE:400" + lf + "synthetic.ts" + lf
    m.first = header + head
    for i = 1 to 6
        m.first = m.first + implicitRange
    end for
    body = AccumulateAndBuild()
    retainedFirst = "#EXTINF:6," + lf + "#EXT-X-BYTERANGE:400@500" + lf + "synthetic.ts" + lf
    prefix = "#EXT-X-MEDIA-SEQUENCE:1" + lf + retainedFirst
    check_value("First retained range has a usable explicit offset", true, Instr(1, body, prefix) > 0)
    check_value("The first source segment was removed from output", true, Instr(1, body, head) = 0)
    check_value("Output serves its bounded six-segment window", 6, m.servedN)
    ResetWindow()
    m.first = header + head + "#EXTINF:6," + lf + "#EXT-X-BYTERANGE:400@500" + lf + "synthetic.ts" + lf
    body = AccumulateAndBuild()
    check_value("Explicit ranges remain intact without eviction", true, Instr(1, body, head + retainedFirst) > 0)
    ResetWindow()
    differentResource = "#EXTINF:6," + lf + "#EXT-X-BYTERANGE:400" + lf + "other.ts" + lf
    m.first = header + head + differentResource
    body = AccumulateAndBuild()
    check_value("Different URI cannot supply an implicit offset", true, Instr(1, body, differentResource) > 0)
    ResetWindow()
    m.first = header + head + "#EXT-X-DISCONTINUITY" + lf + implicitRange
    body = AccumulateAndBuild()
    check_value("No range offset is inferred across a discontinuity", true, Instr(1, body, implicitRange) > 0)
    ResetWindow()
    m.first = header + head
    body = AccumulateAndBuild()
    m.first = header.Replace(":42",":43") + implicitRange
    body = AccumulateAndBuild()
    check_value("A prior playlist cannot supply an implicit offset", true, Instr(1, body, implicitRange) > 0)
    ResetWindow()
    firstLarge = "#EXTINF:6," + lf + "#EXT-X-BYTERANGE:4@16777217" + lf + "synthetic.ts" + lf
    m.first = header + firstLarge + implicitRange
    body = AccumulateAndBuild()
    check_value("Large offsets preserve precision above the float boundary", true, Instr(1, body, "#EXT-X-BYTERANGE:400@16777221" + lf) > 0)
    ResetWindow()
    tooLarge = "#EXTINF:6," + lf + "#EXT-X-BYTERANGE:40@2147483646" + lf + "synthetic.ts" + lf
    m.first = header + tooLarge + implicitRange
    body = AccumulateAndBuild()
    check_value("Overflow cannot invent a range offset", true, Instr(1, body, implicitRange) > 0)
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
