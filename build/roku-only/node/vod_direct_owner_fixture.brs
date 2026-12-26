function DirectUrl() as String
    return m.url
end function
sub ClosePlayerMenu()
end sub
sub RetireVodSelection()
end sub
sub RetireProxyForVod()
end sub
sub SetVodPlaybackState(state as String)
end sub
sub ClearPlaybackError()
end sub
function SafeStr(value as Dynamic) as String
    if value = invalid then return ""
    return value.ToStr()
end function
sub PlayUrl(url as String, headers = invalid as Dynamic, isLive = true as Boolean, fmt = "hls" as String)
    m.opened = {url:url,fmt:fmt,live:isLive,duration:m.vodDuration}
end sub
sub Main()
    m.failures = 0
    m.vodGen = 0
    m.liveOsd = {}
    m.osdTitle = {}
    m.osdCategory = {}
    m.osdProgram = {}
    m.osdChNumber = {}
    m.liveBadge = {}
    m.liveBadgeLbl = {}
    m.top = {vodTitle:"synthetic"}
    m.vodDuration = 120
    m.pendingVodSeek = 36
    m.preserveSubsOnPlay = true
    m.vodUrls = ["retired-first", "retired-alternate"]
    m.playingVod = true
    m.vodIgnoreTerminal = true
    current = "https://synthetic.invalid/current.mp4"
    OnVodUrlSet({GetData:DirectUrl,url:current})
    check_value("New explicit VOD cannot inherit a deferred seek or subtitles", true, m.pendingVodSeek = 0 and m.preserveSubsOnPlay = false)
    check_value("New explicit VOD cannot recover with retired alternates", true, m.vodUrls = invalid and m.playingVod = false and m.vodIgnoreTerminal = false)
    check_value("New explicit VOD starts the intended native source", true, m.opened.url = current and m.opened.fmt = "mp4" and not m.opened.live)
    check_value("New explicit VOD increments its owner generation", 1, m.vodGen)
    check_value("Explicit VOD cannot carry retired duration into ContentNode", 0, m.opened.duration)
    print "FAILURES="; m.failures.ToStr()
end sub
