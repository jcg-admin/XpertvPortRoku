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
    m.opened = {url:url,fmt:fmt,live:isLive}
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
    m.top.vodUrl = "https://synthetic.invalid/movie.MP4?media=.ts"
    OnVodUrlSet({GetData:DirectUrl,url:m.top.vodUrl})
    check_value("Explicit progressive MP4 is not routed as HLS", "mp4", m.opened.fmt)
    m.top.vodUrl = "https://synthetic.invalid/movie.ts#part"
    OnVodUrlSet({GetData:DirectUrl,url:m.top.vodUrl})
    check_value("Progressive TS fragment does not hide the format", "ts", m.opened.fmt)
    master = "https://synthetic.invalid/fmp4/index.m3u8?segment=.mp4#part"
    m.top.vodUrl = master
    OnVodUrlSet({GetData:DirectUrl,url:m.top.vodUrl})
    check_value("HLS remains HLS irrespective of fMP4 query", "hls", m.opened.fmt)
    check_value("Actual request URI and non-live flag are unchanged", true, m.opened.url = master and not m.opened.live)
    print "FAILURES="; m.failures.ToStr()
end sub
