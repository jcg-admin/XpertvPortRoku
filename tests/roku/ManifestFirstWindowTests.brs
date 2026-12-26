sub Main()
    m.failures = 0
    ResetWindow()
    m.first = "#EXTM3U" + Chr(10) + "#EXT-X-TARGETDURATION:6" + Chr(10)
    m.second = "#EXTM3U" + Chr(10) + "#EXT-X-MEDIA-SEQUENCE:7" + Chr(10) + "alt_7.ts" + Chr(10)
    body = AccumulateAndBuild()
    check_value("Empty first origin does not suppress working alternate", true, Instr(1, body, "alt_7.ts") > 0)
    check_value("Only useful origin is retained", 1, m.candIdx)
    check_value("Empty origin retries then tries alternate", 4, m.requests.Count())

    ResetWindow()
    m.first = "#EXTM3U" + Chr(10) + "#EXT-X-MEDIA-SEQUENCE:7" + Chr(10) + "main_7.ts" + Chr(10)
    body = AccumulateAndBuild()
    check_value("Initial playable playlist stays on primary", 0, m.candIdx)
    check_value("Repeated primary returns the retained segment", body, AccumulateAndBuild())
    check_value("Repeated current source keeps its origin", m.primary, m.segmentOrigin)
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
