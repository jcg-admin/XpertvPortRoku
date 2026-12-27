sub Main()
    m.failures = 0
    ResetWindow()
    lf = Chr(10)
    prefix = "#EXTM3U" + lf + "#EXT-X-TARGETDURATION:6" + lf
    current = prefix + "#EXT-X-MEDIA-SEQUENCE:7" + lf + "#EXTINF:6," + lf + "main_7.ts" + lf
    ending = "#EXT-X-ENDLIST" + lf
    m.first = current + ending
    body = AccumulateAndBuild()
    check_value("Closed media window retains ENDLIST after its final segment", true, Right(body, Len(ending)) = ending)
    ResetWindow()
    m.first = current
    body = AccumulateAndBuild()
    m.first = current + ending
    body = AccumulateAndBuild()
    check_value("A terminal update can finish the same last sequence", true, Right(body, Len(ending)) = ending)
    m.first = prefix + "#EXT-X-MEDIA-SEQUENCE:8" + lf + "#EXTINF:6," + lf + "main_8.ts" + lf
    body = AccumulateAndBuild()
    check_value("A genuinely advancing open window is not marked terminal", false, Instr(1, body, ending) > 0)
    m.first = current + ending
    body = AccumulateAndBuild()
    check_value("An older terminal window cannot close the current sequence", false, Instr(1, body, ending) > 0)
    ResetWindow()
    m.first = prefix + ending
    body = AccumulateAndBuild()
    check_value("A header with ENDLIST but no media is not a window", "", body)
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
    m.windowEnded = false
    m.requests = []
    m.second = ""
end sub

function FetchManifest(url as String, headers as Object) as String
    m.requests.Push(url)
    if url = m.primary then return m.first
    return m.second
end function
