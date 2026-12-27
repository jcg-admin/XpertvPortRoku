sub Main()
    m.failures = 0
    lf = Chr(10)
    master = "#EXTM3U" + lf + "#EXT-X-STREAM-INF:BANDWIDTH=1200000" + lf + "video/low.m3u8" + lf
    media = "#EXTM3U" + lf + "#EXT-X-MEDIA-SEQUENCE:7" + lf + "#EXTINF:6," + lf + "live_7.ts" + lf
    ResetWindow()
    m.first = master
    body = AccumulateAndBuild()
    check_value("Master cannot supply a local media window", "", body)
    check_value("Cold master without media alternative is delegated to native Video", true, m.requiresDirectMaster)
    ResetWindow()
    m.first = master
    m.second = media
    body = AccumulateAndBuild()
    check_value("Usable alternate media takes priority over handoff", true, Instr(1, body, "live_7.ts") > 0 and not m.requiresDirectMaster)
    ResetWindow()
    m.first = media
    body = AccumulateAndBuild()
    m.first = master
    body = AccumulateAndBuild()
    check_value("Master does not replace an already accepted local window", true, Instr(1, body, "live_7.ts") > 0 and not m.requiresDirectMaster)
    ResetWindow()
    m.first = ""
    m.second = master
    body = AccumulateAndBuild()
    check_value("Backup master alone does not mislabel the direct primary", false, m.requiresDirectMaster)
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
