function FetchManifest(url as String, headers as Object) as String
    m.requests.Push(url)
    if m.responses.Count() = 0 then return ""
    return m.responses.Shift()
end function

sub reset_source()
    m.candIdx = 0
    m.candUrls = ["https://primary.invalid/live.m3u8", "https://alternate.invalid/live.m3u8"]
    m.candHeaders = [{}, {}]
    m.requests = []
    m.segKeys = []
    m.segBlk = {}
    m.idxOf = {}
    m.discBefore = {}
    m.discNext = 0
    m.emitDiscSeq = false
    m.segmentOrigin = ""
    m.lastSourceSeq = -1
    m.lastSourceDisc = -1
    m.hiNum = -1.0
    m.nextIdx = 0
    m.headerTpl = ""
    m.top = { error: "" }
end sub

sub Main()
    m.failures = 0
    lf = Chr(10)
    q = Chr(34)
    media = "#EXTM3U" + lf + "#EXT-X-TARGETDURATION:2" + lf
    media = media + "#EXT-X-MEDIA-SEQUENCE:15" + lf + "#EXTINF:2," + lf + "seg15.ts" + lf
    master = "#EXTM3U" + lf + "#EXT-X-STREAM-INF:BANDWIDTH=2000000,CODECS=" + q + "avc1.640028" + q + lf + "avc.m3u8" + lf
    master = master + "#EXT-X-STREAM-INF:BANDWIDTH=4000000,CODECS=" + q + "hvc1.1.6" + q + lf + "hevc.m3u8" + lf

    reset_source()
    m.responses = [media, "", ""]
    result = AccumulateAndBuild()
    check_value("media response creates a playable window", 1, m.servedN)
    check_value("media first success nevertheless triggers three requests", 3, m.requests.Count())
    check_value("media window survives subsequent empty responses", true, Instr(1, result, "seg15.ts") > 0)

    reset_source()
    m.responses = [master]
    result = AccumulateAndBuild()
    check_value("mixed master delegates native handling", "master_hls_directo", m.top.error)
    check_value("mixed master is not served as a segment window", "", result)
    check_value("mixed master does not probe the alternate", 1, m.requests.Count())

    reset_source()
    m.responses = ["", "", "", media, "", ""]
    result = AccumulateAndBuild()
    check_value("empty primary uses the alternate after three attempts", true, m.requests[3] = m.candUrls[1])
    check_value("alternate media updates active origin", 1, m.candIdx)
    check_value("alternate media yields one segment", 1, m.servedN)

    reset_source()
    m.responses = ["", "", "", master]
    result = AccumulateAndBuild()
    check_value("alternate master is reached after empty primary", true, m.requests[3] = m.candUrls[1])
    check_value("alternate master emits a generic direct fallback", "master_hls_directo", m.top.error)
    check_value("alternate master does not change the active origin", 0, m.candIdx)
    reset_source()
    m.responses = [media, "", ""]
    original = AccumulateAndBuild()
    m.responses = ["", "", "", "", "", ""]
    during_loss = AccumulateAndBuild()
    check_value("complete transport loss preserves the cached playlist", original, during_loss)
    check_value("complete transport loss does not advance local sequence", 0, m.servedSeq)
    check_value("lost refresh requests both known sources", 9, m.requests.Count())
    newer = "#EXTM3U" + lf + "#EXT-X-TARGETDURATION:2" + lf + "#EXT-X-MEDIA-SEQUENCE:15" + lf
    newer = newer + "#EXTINF:2," + lf + "seg15.ts" + lf + "#EXTINF:2," + lf + "seg16.ts" + lf
    m.responses = [newer, newer, ""]
    recovered = AccumulateAndBuild()
    check_value("recovery adds only the new segment despite repeated responses", 2, m.servedN)
    check_value("recovery publishes the newly available segment", true, Instr(1, recovered, "seg16.ts") > 0)
    check_value("recovery retains a contiguous local sequence", 0, m.servedSeq)
    print "FAILURES="; m.failures
end sub
