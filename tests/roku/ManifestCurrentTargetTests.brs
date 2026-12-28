sub Main()
    m.failures = 0
    lf = Chr(10)
    prefix = "#EXTM3U" + lf
    longTarget = "#EXT-X-TARGETDURATION:10" + lf
    shortTarget = "#EXT-X-TARGETDURATION:4" + lf
    first = prefix + longTarget + "#EXT-X-MEDIA-SEQUENCE:7" + lf + "#EXTINF:10," + lf + "https://main.invalid/live_7.ts" + lf
    second = prefix + shortTarget + "#EXT-X-MEDIA-SEQUENCE:8" + lf + "#EXTINF:4," + lf + "https://backup.invalid/live_8.ts" + lf
    ResetWindow()
    m.first = second
    m.second = ""
    initial = AccumulateAndBuild()
    check_value("Initial projection advertises the four-second source target", true, Instr(1, initial, shortTarget) > 0 and m.nextIdx = 1)
    m.hasServedMedia = true
    m.first = first.Replace(":7", ":9").Replace("live_7.ts", "live_9.ts")
    retained = AccumulateAndBuild()
    check_value("An oversized refresh of the active source cannot mutate the published URL", true, retained = initial and m.nextIdx = 1)
    check_value("The warm origin requests native recovery without declaring an immediate handoff", true, m.directHandoffReason = "warm_target_requires_native" and not m.requiresDirectMaster)
    m.second = second.Replace(":8", ":10").Replace("live_8.ts", "live_10.ts")
    advanced = AccumulateAndBuild()
    check_value("A projectable absolute alternate wins without mixing overlimit segments", true, m.candIdx = 1 and Instr(1, advanced, shortTarget) > 0 and Instr(1, advanced, longTarget) = 0 and Instr(1, advanced, "live_9.ts") = 0 and Instr(1, advanced, "live_10.ts") > 0 and m.directHandoffReason = "")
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
