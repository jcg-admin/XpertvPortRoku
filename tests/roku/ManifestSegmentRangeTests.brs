sub Main()
    m.failures = 0
    ResetWindow()
    lf = Chr(10)
    firstSegment = "#EXTINF:6," + lf + "#EXT-X-BYTERANGE:500@0" + lf + "synthetic.ts" + lf
    nextSegment = "#EXTINF:6," + lf + "#EXT-X-BYTERANGE:400@500" + lf + "synthetic.ts" + lf
    m.first = "#EXTM3U" + lf + "#EXT-X-TARGETDURATION:6" + lf + "#EXT-X-MEDIA-SEQUENCE:42" + lf + firstSegment + nextSegment
    body = AccumulateAndBuild()
    check_value("First explicit range stays attached to its segment", true, Instr(1, body, firstSegment) > 0)
    check_value("Second explicit range stays attached to repeated URI", true, Instr(1, body, nextSegment) > 0)
    check_value("Repeated URI still produces two sequenced entries", 2, m.servedN)
    check_value("Retained window still contains the normalized sequence header", true, Instr(1, body, "#EXT-X-MEDIA-SEQUENCE:0" + lf) > 0)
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
