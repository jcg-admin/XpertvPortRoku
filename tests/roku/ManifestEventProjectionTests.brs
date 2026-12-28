sub Main()
    m.failures = 0
    lf = Chr(10)
    eventTag = "#EXT-X-PLAYLIST-TYPE:EVENT" + lf
    head = "#EXTM3U" + lf + "#EXT-X-TARGETDURATION:6" + lf + eventTag + "#EXT-X-MEDIA-SEQUENCE:40" + lf
    ResetWindow()
    m.second = ""
    m.first = head
    for i = 40 to 45
        m.first = m.first + EventSegment(i)
    end for
    first = AccumulateAndBuild()
    check_value("The bounded proxy playlist does not advertise an append-only event", 0, Instr(1, first, eventTag))
    m.hasServedMedia = true
    m.first = m.first + EventSegment(46)
    second = AccumulateAndBuild()
    check_value("Sliding refresh does not restore the upstream EVENT declaration", 0, Instr(1, second, eventTag))
    check_value("The seventh segment advances the window and removes only the oldest", true, m.servedN = 6 and m.servedSeq = 1 and Instr(1, second, EventSegment(40)) = 0 and Instr(1, second, EventSegment(41)) > 0 and Instr(1, second, EventSegment(46)) > 0)
    check_value("A valid absolute source retains normal proxy playback", true, not m.requiresDirectMaster and m.candIdx = 0 and Instr(1, second, "#EXT-X-TARGETDURATION:6" + lf) > 0)
    print "FAILURES="; m.failures
end sub

function EventSegment(index as Integer) as String
    lf = Chr(10)
    return "#EXTINF:6," + lf + "https://event.invalid/live_" + index.ToStr() + ".ts" + lf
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
