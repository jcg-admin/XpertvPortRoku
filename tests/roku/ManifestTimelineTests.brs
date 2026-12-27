sub Main()
    m.failures = 0
    ResetWindow()
    lf = Chr(10)
    discontinuity = "#EXT-X-DISCONTINUITY" + lf
    m.second = ""
    m.first = TimelineHeader(100, 20)
    for i = 100 to 105
        if i = 101 then m.first = m.first + discontinuity
        m.first = m.first + TimelineSegment(i)
    end for
    body = AccumulateAndBuild()
    check_value("Initial projected numbering and discontinuity baseline", true, Instr(1, body, TimelineHeader(0, 20)) = 1)
    check_value("Discontinuity belongs to segment 101", true, Instr(1, body, discontinuity + TimelineSegment(101)) > 0)
    m.first = m.first + TimelineSegment(106)
    body = AccumulateAndBuild()
    check_value("One new segment drops only segment 100", true, Instr(1, body, TimelineHeader(1, 20) + discontinuity + TimelineSegment(101)) = 1 and m.servedN = 6)
    check_value("Segment 106 enters the projected tail", true, Right(body, Len(TimelineSegment(106))) = TimelineSegment(106))
    m.first = TimelineHeader(102, 21)
    for i = 102 to 107
        m.first = m.first + TimelineSegment(i)
    end for
    body = AccumulateAndBuild()
    check_value("Trimming transition increments projected discontinuity baseline", true, Instr(1, body, TimelineHeader(2, 21) + TimelineSegment(102)) = 1)
    check_value("An already counted transition is not re-emitted", 0, Instr(1, body, discontinuity))
    check_value("Exactly one new segment accepted after overlap", true, m.nextIdx = 8 and m.servedN = 6 and Right(body, Len(TimelineSegment(107))) = TimelineSegment(107))
    print "FAILURES="; m.failures
end sub

function TimelineHeader(sequence as Integer, discontinuitySequence as Integer) as String
    lf = Chr(10)
    return "#EXTM3U" + lf + "#EXT-X-TARGETDURATION:6" + lf + "#EXT-X-MEDIA-SEQUENCE:" + sequence.ToStr() + lf + "#EXT-X-DISCONTINUITY-SEQUENCE:" + discontinuitySequence.ToStr() + lf
end function

function TimelineSegment(sequence as Integer) as String
    lf = Chr(10)
    return "#EXTINF:6," + lf + "video_" + sequence.ToStr() + ".ts" + lf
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
