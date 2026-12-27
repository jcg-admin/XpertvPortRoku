sub Main()
    m.failures = 0
    lf = Chr(10)
    crlf = Chr(13) + lf
    foreignBody = "Temporarily unavailable" + lf + "https://fixture.invalid/live_99.ts" + lf
    valid = "#EXTM3U" + crlf + "#EXT-X-TARGETDURATION:6" + crlf + "#EXT-X-MEDIA-SEQUENCE:10" + crlf + "#EXTINF:6," + crlf + "live_10.ts" + crlf
    ResetWindow()
    m.first = foreignBody
    m.second = ""
    body = AccumulateAndBuild()
    check_value("A transport body containing a TS URI cannot open a window", true, body = "" and m.servedN = 0)
    ResetWindow()
    m.first = valid
    m.second = ""
    original = AccumulateAndBuild()
    check_value("An exact HLS header with CRLF still opens a window", true, m.servedN = 1 and Instr(1, original, "live_10.ts") > 0)
    m.first = ""
    m.second = foreignBody
    current = AccumulateAndBuild()
    check_value("A foreign replacement cannot evict the warm window", true, current = original and m.nextIdx = 1 and m.candIdx = 0)
    m.first = "#EXTM3U-error" + lf + foreignBody
    m.second = valid.Replace(":10", ":11").Replace("live_10.ts", "live_11.ts")
    current = AccumulateAndBuild()
    check_value("An HLS-like error header cannot prevent a valid fallback", true, Instr(1, current, "live_99.ts") = 0 and Instr(1, current, "live_11.ts") > 0 and m.candIdx = 1)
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
