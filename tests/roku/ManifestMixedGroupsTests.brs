sub Main()
    m.failures = 0
    lf = Chr(10)
    q = Chr(34)
    master = "#EXTM3U" + lf
    master = master + "#EXT-X-MEDIA:TYPE=AUDIO,GROUP-ID=" + q + "audio" + q + ",URI=" + q + "audio.m3u8" + q + lf
    master = master + "#EXT-X-MEDIA:TYPE=SUBTITLES,GROUP-ID=" + q + "subs" + q + ",URI=" + q + "subs.m3u8" + q + lf
    master = master + "#EXT-X-STREAM-INF:BANDWIDTH=1000000,CODECS=" + q + "avc1.640028,mp4a.40.2" + q + ",AUDIO=" + q + "audio" + q + ",SUBTITLES=" + q + "subs" + q + lf + "avc.m3u8" + lf
    master = master + "#EXT-X-STREAM-INF:BANDWIDTH=2000000,CODECS=" + q + "hvc1.1.6.L93.B0,mp4a.40.2" + q + lf + "hevc.m3u8" + lf
    ResetWindow()
    m.first = master
    body = AccumulateAndBuild()
    check_value("Mixed master delegates instead of rewriting rendition groups", true, body = "" and m.requiresDirectMaster)
    check_value("Variant and rendition relative references are never fetched by local projection", 0, m.segKeys.Count())
    check_value("Master URL is not replaced by a relative child", m.primary, m.candUrls[m.candIdx])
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
