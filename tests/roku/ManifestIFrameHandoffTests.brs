sub Main()
    m.failures = 0
    lf = Chr(10)
    master = "#EXTM3U" + lf + "#EXT-X-I-FRAME-STREAM-INF:BANDWIDTH=125000,URI=" + Chr(34) + "iframes.m3u8" + Chr(34) + lf
    media = "#EXTM3U" + lf + "#EXT-X-I-FRAMES-ONLY" + lf + "#EXT-X-MEDIA-SEQUENCE:7" + lf + "#EXTINF:6," + lf + "live_7.ts" + lf
    ResetWindow()
    m.first = master
    body = AccumulateAndBuild()
    check_value("I-frame variant master is delegated without being rendered as media", true, body = "" and m.requiresDirectMaster)
    ResetWindow()
    m.first = media
    body = AccumulateAndBuild()
    check_value("I-frame-only media tag does not imply a master", true, Instr(1, body, "live_7.ts") > 0 and not m.requiresDirectMaster)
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
