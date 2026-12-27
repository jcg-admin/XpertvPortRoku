sub Main()
    m.failures = 0
    lf = Chr(10)
    prefix = "#EXTM3U" + lf
    longTarget = "#EXT-X-TARGETDURATION:10" + lf
    shortTarget = "#EXT-X-TARGETDURATION:4" + lf
    first = prefix + longTarget + "#EXT-X-MEDIA-SEQUENCE:7" + lf + "#EXTINF:10," + lf + "https://main.invalid/live_7.ts" + lf
    second = prefix + shortTarget + "#EXT-X-MEDIA-SEQUENCE:8" + lf + "#EXTINF:4," + lf + "https://backup.invalid/live_8.ts" + lf
    ResetWindow()
    m.first = first
    m.second = ""
    initial = AccumulateAndBuild()
    check_value("Initial playlist uses its own declared target", true, Instr(1, initial, longTarget) > 0)
    m.first = ""
    m.second = second
    body = AccumulateAndBuild()
    check_value("Fallback cannot lower target underneath the retained long segment", true, Instr(1, body, longTarget) > 0 and Instr(1, body, shortTarget) = 0 and Instr(1, body, "live_7.ts") > 0 and Instr(1, body, "live_8.ts") > 0)
    m.second = second.Replace(":8", ":9").Replace("live_8.ts", "live_9.ts")
    refreshed = AccumulateAndBuild()
    check_value("The same proxy keeps that target on the next current refresh", true, Instr(1, refreshed, longTarget) > 0 and Instr(1, refreshed, shortTarget) = 0 and m.candIdx = 1)
    ResetWindow()
    m.first = second
    m.second = ""
    independent = AccumulateAndBuild()
    check_value("An independent new window does not inherit the old target", true, Instr(1, independent, shortTarget) > 0 and Instr(1, independent, longTarget) = 0)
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
