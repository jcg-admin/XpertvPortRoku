function SafeStr(value as Dynamic) as String
    if value = invalid then return ""
    return value.ToStr()
end function
function Hardware_CodecSupported(hw as Object, codec as String) as Dynamic
    if codec = "H.264/AVC" then return true
    if codec = "H.265/HEVC" then return hw.hevc
    return invalid
end function
function PcBridge_LoadHost() as String
    return m.host
end function
function VodAudioPenalty(info as String) as Integer
    return 0
end function
function v4a21() as Object
    return {vodUrl: "http://source.invalid/video_media.ts"}
end function
function VodCollectCdns(data as Object) as Object
    return [{host:"source.invalid", auth:""}]
end function
function v4a28(template as String, values as Object) as String
    return template
end function
function StreamFormatForUrl(url as String) as String
    if Right(url,4) = ".mp4" then return "mp4"
    return "ts"
end function
function StreamHeaders(k as Object, auth as String, license as String) as Object
    return {}
end function
sub SetVodPlaybackState(state as String)
    m.playbackState = state
end sub
sub PlayVodUrl()
    m.directCalls = m.directCalls + 1
end sub
sub TryStartVodViaBridge(variant as Object)
    m.bridgeCalls = m.bridgeCalls + 1
end sub
function Variant(codec as String) as Object
    return {videoFormat:"mp4", mediaCode:codec, codec:codec, rawEncode:"", height:1080, frameRate:30, bitrateKbps:5000, audioInfo:"spa", license:"", duration:90, quality:"1080"}
end function
sub RouteCase(id as String, hevc as Dynamic, host as String, variants as Object, wanted as String, direct as Integer, bridge as Integer)
    m.vodLicense = {}
    m.slbDataVod = {}
    m.vodVariants = variants
    m.hardwareInfo = {hevc:hevc}
    m.host = host
    m.top = {}
    m.playbackState = ""
    m.directCalls = 0
    m.bridgeCalls = 0
    TryStartVod()
    selected = ""
    if m.vodVariants.Count() > 0 then selected = m.vodVariants[0].codec
    check_value(id + " selected", wanted, selected)
    if wanted = ""
        check_value(id + " terminal", "PLAYBACK_FAILED", m.playbackState)
        check_value(id + " class", "nocodec", m.top.state)
    end if
    check_value(id + " direct", direct, m.directCalls)
    check_value(id + " bridge", bridge, m.bridgeCalls)
end sub
sub Main()
    m.failures = 0
    RouteCase("mixed", false, "bridge.invalid", [Variant("H.265/HEVC"), Variant("H.264/AVC")], "H.264/AVC", 1, 0)
    RouteCase("unsupported_bridge", false, "bridge.invalid", [Variant("H.265/HEVC")], "H.265/HEVC", 0, 1)
    RouteCase("native_hevc", true, "bridge.invalid", [Variant("H.265/HEVC")], "H.265/HEVC", 1, 0)
    RouteCase("unsupported_no_bridge", false, "", [Variant("H.265/HEVC")], "", 0, 0)
    RouteCase("mixed_no_bridge", false, "", [Variant("H.265/HEVC"), Variant("H.264/AVC")], "H.264/AVC", 1, 0)
    check_value("incompatible variants absent from subsequent fallback", 2, m.vodVariants.Count())
    RouteCase("unknown_hevc_no_bridge", invalid, "", [Variant("H.265/HEVC")], "H.265/HEVC", 1, 0)
    print "FAILURES="; m.failures
end sub
