sub Main()
    m.failures = 0
    lf = Chr(10)
    tag = "#EXT-X-START:TIME-OFFSET=38.0,PRECISE=YES" + lf
    header = "#EXTM3U" + lf + "#EXT-X-VERSION:3" + lf + "#EXT-X-TARGETDURATION:6" + lf
    ResetWindow()
    m.second = ""
    m.first = header + tag + "#EXT-X-MEDIA-SEQUENCE:40" + lf
    for i = 40 to 51
        m.first = m.first + StartOffsetSegment(i)
    end for
    body = AccumulateAndBuild()
    check_value("A 38-second source start does not escape the 36-second projection", 0, Instr(1, body, tag))
    check_value("Cold projection still starts with the newest six absolute segments", true, m.servedN = 6 and m.servedSeq = 6 and Instr(1, body, StartOffsetSegment(46)) > 0 and not m.requiresDirectMaster)
    m.hasServedMedia = true
    m.first = m.first + StartOffsetSegment(52)
    body = AccumulateAndBuild()
    check_value("A warm refresh cannot reintroduce the source start offset", 0, Instr(1, body, tag))
    check_value("Sequence and media advance without changing the target duration", true, m.servedSeq = 7 and m.servedN = 6 and Instr(1, body, StartOffsetSegment(52)) > 0 and Instr(1, body, "#EXT-X-TARGETDURATION:6" + lf) > 0)
    print "FAILURES="; m.failures
end sub

function StartOffsetSegment(sequence as Integer) as String
    lf = Chr(10)
    return "#EXTINF:6," + lf + "https://start.invalid/video_" + sequence.ToStr() + ".ts" + lf
end function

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
