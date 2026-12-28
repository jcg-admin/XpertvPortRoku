sub Main()
    m.failures = 0
    ResetWindow()
    m.second = ""
    m.first = SequenceHeader("2147483647") + MediaItem("opaque-a")
    first = AccumulateAndBuild()
    check_value("The final signed-32-bit sequence starts the local window", true, m.nextIdx = 1 and Instr(1, first, "opaque-a") > 0)
    m.first = SequenceHeader("2147483648") + MediaItem("opaque-b")
    updated = AccumulateAndBuild()
    check_value("A new opaque URI is accepted beyond signed-32-bit range", true, m.nextIdx = 2 and m.lastSourceSeq.ToStr() = "2147483648" and Instr(1, updated, "opaque-b") > 0)
    ResetWindow()
    m.first = SequenceHeader("9007199254740992") + MediaItem("wide-a") + MediaItem("wide-b")
    AccumulateAndBuild()
    m.first = SequenceHeader("9007199254740993") + MediaItem("wide-b") + MediaItem("wide-c")
    current = AccumulateAndBuild()
    check_value("Large overlapping sequences retain unit precision", "9007199254740994", m.lastSourceSeq.ToStr())
    check_value("Only the new segment is appended from a large overlapping refresh", true, m.nextIdx = 3 and Instr(1, current, "wide-c") > 0)
    print "FAILURES="; m.failures
end sub

function SequenceHeader(sequence as String) as String
    lf = Chr(10)
    return "#EXTM3U" + lf + "#EXT-X-TARGETDURATION:6" + lf + "#EXT-X-MEDIA-SEQUENCE:" + sequence + lf
end function
function MediaItem(name as String) as String
    lf = Chr(10)
    return "#EXTINF:6," + lf + "https://main.invalid/chunk/" + name + lf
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
