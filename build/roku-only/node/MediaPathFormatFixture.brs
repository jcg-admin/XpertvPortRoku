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
    root = "https://synthetic.ts?token=.mp4"
    m.top.vodUrl = root
    OnVodUrlSet({GetData:DirectUrl,url:m.top.vodUrl})
    check_value("Authority suffix cannot turn an opaque root stream into TS", "hls", m.opened.fmt)
    m.top.vodUrl = "https://synthetic.mp4#part"
    OnVodUrlSet({GetData:DirectUrl,url:m.top.vodUrl})
    check_value("Authority suffix cannot classify an opaque root as MP4", "hls", m.opened.fmt)
    m.top.vodUrl = "https://synthetic.ts/live.MP4?query=.ts"
    OnVodUrlSet({GetData:DirectUrl,url:m.top.vodUrl})
    check_value("Recognized absolute media path still determines container", "mp4", m.opened.fmt)
    master = "https://synthetic.mp4:8443/live/index.m3u8?part=.ts#clip"
    m.top.vodUrl = master
    OnVodUrlSet({GetData:DirectUrl,url:m.top.vodUrl})
    check_value("Master playlist remains HLS and its URI is unchanged", true, m.opened.fmt = "hls" and m.opened.url = master and not m.opened.live)
    check_value("Relative TS media path still determines container", "ts", StreamFormatForUrl("nested/media.ts"))
    mov = "https://synthetic.example/catalog/clip.MOV?marker=.m3u8#part"
    m.top.vodUrl = mov
    OnVodUrlSet({GetData:DirectUrl,url:m.top.vodUrl})
    check_value("Direct MOV uses the Roku MP4 format", "mp4", m.opened.fmt)
    check_value("Direct MOV preserves its exact URI and VOD mode", true, m.opened.url = mov and not m.opened.live)
    check_value("Relative MOV uses the same container format", "mp4", StreamFormatForUrl("nested/clip.mov"))
    check_value("Opaque authority ending in MOV is not a media path", "hls", StreamFormatForUrl("https://synthetic.mov"))
    print "FAILURES="; m.failures.ToStr()
end sub
