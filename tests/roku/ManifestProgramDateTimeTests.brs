sub Main()
    m.failures = 0
    ResetWindow()
    lf = Chr(10)
    header = "#EXTM3U" + lf + "#EXT-X-TARGETDURATION:6" + lf
    m.first = header + "#EXT-X-MEDIA-SEQUENCE:7" + lf
    m.second = ""
    for i = 1 to 7
        m.first = m.first + ProgramDateTimeSegment(i)
    end for
    body = AccumulateAndBuild()
    prefix = header + "#EXT-X-MEDIA-SEQUENCE:1" + lf + ProgramDateTimeSegment(2)
    check_value("The cropped window begins with its own time anchor", prefix, Left(body, Len(prefix)))
    check_value("The final segment retains its own time anchor", true, Instr(1, body, ProgramDateTimeSegment(7)) > 0)
    check_value("The six-segment local window remains usable", true, m.servedN = 6 and not m.requiresDirectMaster)
    print "FAILURES="; m.failures
end sub

function ProgramDateTimeSegment(index as Integer) as String
    lf = Chr(10)
    seconds = ["00", "06", "12", "18", "24", "30", "36"]
    secondText = seconds[index - 1]
    return "#EXT-X-PROGRAM-DATE-TIME:2026-01-01T00:00:" + secondText + "Z" + lf + "#EXTINF:6," + lf + "video_" + index.ToStr() + ".ts" + lf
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
