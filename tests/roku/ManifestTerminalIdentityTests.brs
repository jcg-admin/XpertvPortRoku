sub Main()
    m.failures = 0
    lf = Chr(10)
    ResetWindow()
    header = "#EXTM3U" + lf + "#EXTINF:6," + lf
    m.first = header + "live_7.ts" + lf
    body = AccumulateAndBuild()
    check_value("Implicit sequence starts an open media window", true, Instr(1, body, "live_7.ts") > 0 and not m.windowEnded)
    m.first = header + "other_7.ts" + lf + "#EXT-X-ENDLIST" + lf
    body = AccumulateAndBuild()
    check_value("Equal filename counter does not terminate a different retained segment", false, m.windowEnded)
    m.first = header + "live_7.ts" + lf + "#EXT-X-ENDLIST" + lf
    body = AccumulateAndBuild()
    check_value("An unchanged retained segment accepts terminal replay without explicit sequence", true, m.windowEnded and Instr(1, body, "#EXT-X-ENDLIST") > 0)
    ResetWindow()
    m.first = header + "#EXT-X-BYTERANGE:40@0" + lf + "live_7.ts" + lf
    body = AccumulateAndBuild()
    m.first = header + "#EXT-X-BYTERANGE:40@40" + lf + "live_7.ts" + lf + "#EXT-X-ENDLIST" + lf
    body = AccumulateAndBuild()
    check_value("A different range of the same URI cannot end the retained window", false, m.windowEnded)
    m.first = header + "#EXT-X-BYTERANGE:40@0" + lf + "live_7.ts" + lf + "#EXT-X-ENDLIST" + lf
    body = AccumulateAndBuild()
    check_value("Exact retained range can end the same window", true, m.windowEnded and Instr(1, body, "#EXT-X-ENDLIST") > 0)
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
