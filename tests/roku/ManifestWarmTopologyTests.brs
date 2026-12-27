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
    for each topology in [{body:master, reason:"master_playlist_requires_native"}, {body:"#EXTM3U" + lf + "#EXT-X-MAP:URI=" + Chr(34) + "init.mp4" + Chr(34) + lf, reason:"init_map_requires_native"}]
        ResetWindow()
        m.first = media
        m.candHeaders = [{fixture:"primary"}, {fixture:"alternate"}]
        initial = AccumulateAndBuild()
        check_value("Primary supplies a real TS window", true, m.candIdx = 0 and Instr(1, initial, "live_7.ts") > 0)
        m.first = ""
        m.second = "#EXTM3U" + lf + "#EXT-X-MEDIA-SEQUENCE:8" + lf + "#EXTINF:6," + lf + "live_8.ts" + lf
        promoted = AccumulateAndBuild()
        check_value("New TS segment promotes the alternate and its map", true, m.candIdx = 1 and m.srcUrl = m.secondary and m.headers.fixture = "alternate" and Instr(1, promoted, "live_8.ts") > 0)
        m.second = topology.body
        for request = 1 to 2
            m.requests = []
            m.contexts = []
            retained = AccumulateAndBuild()
            check_value("Topology " + topology.reason + " retains warm TS on request " + request.ToStr(), true, retained = promoted and m.servedN > 0 and not m.requiresDirectMaster and m.directHandoffReason = topology.reason)
            check_value("Selected origin and headers stay paired", true, m.srcUrl = m.secondary and m.headers.fixture = "alternate" and m.requests[0] = m.secondary and m.contexts[0] = "alternate")
        end for
    end for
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
    m.contexts = []
    m.first = ""
    m.second = ""
    m.windowEnded = false
    m.requiresDirectMaster = false
end sub

function FetchManifest(url as String, headers as Object) as String
    m.requests.Push(url)
    m.contexts.Push(headers.fixture)
    if url = m.primary then return m.first
    return m.second
end function
