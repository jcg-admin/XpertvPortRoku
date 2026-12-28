sub Main()
    m.failures = 0
    lf = Chr(10)
    head = "#EXTM3U" + lf + "#EXT-X-TARGETDURATION:6" + lf
    rangeVersion = "#EXT-X-VERSION:4" + lf
    olderVersion = "#EXT-X-VERSION:3" + lf
    rangeBlock = "#EXTINF:6," + lf + "#EXT-X-BYTERANGE:500@0" + lf + "https://main.invalid/video_7.ts" + lf
    alternative = "#EXT-X-MEDIA-SEQUENCE:8" + lf + "#EXTINF:6," + lf + "https://backup.invalid/video_8.ts" + lf
    for each version in [olderVersion, ""]
        ResetWindow()
        m.first = head + rangeVersion + "#EXT-X-MEDIA-SEQUENCE:7" + lf + rangeBlock
        m.second = ""
        initial = AccumulateAndBuild()
        if version <> "" then check_value("Initial ranged playlist advertises version four", true, Instr(1, initial, rangeVersion) > 0 and Instr(1, initial, rangeBlock) > 0)
        m.hasServedMedia = true
        m.first = ""
        m.second = head + version + alternative
        body = AccumulateAndBuild()
        label = "An alternate without a version cannot under-declare the retained ranged block"
        if version <> "" then label = "An older declared version cannot under-declare the retained ranged block"
        check_value(label, true, Instr(1, body, rangeVersion) > 0 and Instr(1, body, olderVersion) = 0 and Instr(1, body, rangeBlock) > 0 and Instr(1, body, "video_8.ts") > 0 and m.candIdx = 1)
    end for
    ResetWindow()
    m.first = head + olderVersion + alternative
    m.second = ""
    initial = AccumulateAndBuild()
    check_value("A fresh short playlist keeps its own earlier version", true, Instr(1, initial, olderVersion) > 0 and Instr(1, initial, rangeVersion) = 0)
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
