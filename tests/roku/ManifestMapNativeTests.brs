sub Main()
    m.failures = 0
    lf = Chr(10)
    q = Chr(34)
    for each uri in ["init.mp4","https://origin.invalid/init.mp4"]
        ResetWindow()
        m.first = "#EXTM3U" + lf + "#EXT-X-MEDIA-SEQUENCE:7" + lf + "#EXT-X-MAP:URI=" + q + uri + q + ",BYTERANGE=" + q + "40" + q + lf
        m.first = m.first + "#EXTINF:6," + lf + "media_7.m4s" + lf
        body = AccumulateAndBuild()
        check_value("MAP context requires original native route: " + uri, true, body = "" and m.requiresDirectMaster)
    end for
    check_value("MAP handoff has a distinct reason", "init_map_requires_native", m.directHandoffReason)
    ResetWindow()
    m.first = "#EXTM3U" + lf + "#EXT-X-MEDIA-SEQUENCE:7" + lf + "#EXTINF:6," + lf + "live_7.ts" + lf
    body = AccumulateAndBuild()
    check_value("MAP-free media retains legacy projection", true, Instr(1, body, "live_7.ts") > 0 and not m.requiresDirectMaster)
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
