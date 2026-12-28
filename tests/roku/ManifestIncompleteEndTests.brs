sub Main()
    m.failures = 0
    lf = Chr(10)
    ending = "#EXT-X-ENDLIST" + lf
    duration = "#EXTINF:6," + lf
    head = "#EXTM3U" + lf + "#EXT-X-TARGETDURATION:6" + lf + "#EXT-X-MEDIA-SEQUENCE:7" + lf
    initial = head + duration + "https://main.invalid/live_7.ts" + lf
    complete = initial + duration + "https://main.invalid/live_8.ts" + lf
    ResetWindow()
    m.first = initial
    retained = AccumulateAndBuild()
    check_value("Initial window remains open", true, Instr(1, retained, ending) = 0 and m.servedN = 1)
    m.hasServedMedia = true
    m.first = initial + duration + ending
    body = AccumulateAndBuild()
    check_value("Incomplete terminal repeat cannot close the retained window", true, body = retained and not m.windowEnded)
    m.first = complete + duration + ending
    body = AccumulateAndBuild()
    check_value("An incomplete refresh can add intact media without signaling end", true, Instr(1, body, "live_8.ts") > 0 and Instr(1, body, ending) = 0 and m.servedN = 2)
    m.first = complete + ending
    body = AccumulateAndBuild()
    check_value("A complete terminal refresh can still close the same window", true, Instr(1, body, ending) > 0 and m.windowEnded and m.servedN = 2)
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
