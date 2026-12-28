sub Main()
    m.failures = 0
    lf = Chr(10)
    partInfo = "#EXT-X-PART-INF:PART-TARGET=1.0" + lf
    part = "#EXT-X-PART:DURATION=1.0,URI=" + Chr(34) + "parts/fragment.ts" + Chr(34) + lf
    header = "#EXTM3U" + lf + "#EXT-X-VERSION:3" + lf + "#EXT-X-TARGETDURATION:6" + lf
    ResetWindow()
    m.second = ""
    m.first = header + partInfo + part + "#EXT-X-MEDIA-SEQUENCE:40" + lf
    for i = 40 to 51
        m.first = m.first + CompleteSegment(i)
    end for
    body = AccumulateAndBuild()
    check_value("Cold loopback does not advertise origin-only partial media", true, Instr(1, body, partInfo) = 0 and Instr(1, body, part) = 0)
    check_value("Cold projection still starts with the newest six absolute segments", true, m.servedN = 6 and m.servedSeq = 6 and Instr(1, body, CompleteSegment(46)) > 0 and not m.requiresDirectMaster)
    m.hasServedMedia = true
    m.first = m.first + CompleteSegment(52)
    body = AccumulateAndBuild()
    check_value("Warm loopback does not reintroduce partial media from the clipped origin", true, Instr(1, body, partInfo) = 0 and Instr(1, body, part) = 0)
    check_value("Sequence and media advance without changing the target duration", true, m.servedSeq = 7 and m.servedN = 6 and Instr(1, body, CompleteSegment(52)) > 0 and Instr(1, body, "#EXT-X-TARGETDURATION:6" + lf) > 0)
    print "FAILURES="; m.failures
end sub

function CompleteSegment(sequence as Integer) as String
    lf = Chr(10)
    return "#EXTINF:6," + lf + "https://partial.invalid/video_" + sequence.ToStr() + ".ts" + lf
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
