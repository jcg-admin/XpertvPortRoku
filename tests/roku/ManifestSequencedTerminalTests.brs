sub Main()
    m.failures = 0
    lf = Chr(10)
    prefix = "#EXTM3U" + lf + "#EXT-X-TARGETDURATION:6" + lf
    sequence = "#EXT-X-MEDIA-SEQUENCE:"
    ending = "#EXT-X-ENDLIST" + lf
    segment = "#EXTINF:6," + lf
    for each case in [{label:"URI query", kept:"video_7.ts?part=a", changed:"video_7.ts?part=b"}, {label:"byte range", kept:"#EXT-X-BYTERANGE:40@0" + lf + "video_7.ts", changed:"#EXT-X-BYTERANGE:40@40" + lf + "video_7.ts"}]
        ResetWindow()
        header = prefix + sequence + "7" + lf
        m.first = header + segment + case.kept + lf
        initial = AccumulateAndBuild()
        m.first = header + segment + case.changed + lf + ending
        body = AccumulateAndBuild()
        check_value(case.label + ": changed segment does not close the retained window", true, body = initial and not m.windowEnded)
        m.first = header + segment + case.kept + lf + ending
        body = AccumulateAndBuild()
        check_value(case.label + ": exact terminal replay still closes", true, body = initial + ending and m.windowEnded)
    end for
    m.first = prefix + sequence + "8" + lf + segment + "video_8.ts" + lf + ending
    body = AccumulateAndBuild()
    check_value("New terminal segment advances and closes the window", true, Instr(1, body, "video_8.ts") > 0 and Right(body, Len(ending)) = ending)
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
    m.first = ""
    m.second = ""
    m.windowEnded = false
    m.requiresDirectMaster = false
end sub

function FetchManifest(url as String, headers as Object) as String
    m.requests.Push(url)
    if url = m.primary then return m.first
    return m.second
end function
