sub Main()
    m.failures = 0
    lf = Chr(10)
    target = "#EXT-X-TARGETDURATION:6" + lf
    version = "#EXT-X-VERSION:3" + lf
    firstSegment = "#EXTINF:6," + lf + "video_7.ts" + lf
    gapSegment = "#EXTINF:6," + lf + "#EXT-X-GAP" + lf + "video_8.ts" + lf
    head = "#EXTM3U" + lf
    sequence = "#EXT-X-MEDIA-SEQUENCE:7" + lf
    for each placement in ["after", "before"]
        ResetWindow()
        m.second = ""
        m.first = head + sequence + firstSegment + target + version + gapSegment
        if placement = "before" then m.first = head + target + version + sequence + firstSegment + gapSegment
        body = AccumulateAndBuild()
        headerAt = Instr(1, body, "#EXT-X-MEDIA-SEQUENCE:")
        check_value(placement + ": target duration is emitted in the playlist header", true, Instr(1, body, target) > 0 and Instr(1, body, target) < headerAt)
        check_value(placement + ": version is emitted in the playlist header", true, Instr(1, body, version) > 0 and Instr(1, body, version) < headerAt)
        check_value(placement + ": gap stays attached to its segment", true, Instr(1, body, gapSegment) > headerAt)
        check_value(placement + ": both segments are accepted without a native handoff", true, m.servedN = 2 and not m.requiresDirectMaster)
    end for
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
    m.windowEnded = false
end sub

function FetchManifest(url as String, headers as Object) as String
    m.requests.Push(url)
    if url = m.primary then return m.first
    return m.second
end function
