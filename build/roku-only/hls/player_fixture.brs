function SafeStr(value as Dynamic) as String
    if value = invalid then return ""
    return value.ToStr()
end function
function VodVariantScore(v as Object, hw as Object, penalty as Integer) as Integer
    return 20000
end function
function PcBridge_LoadHost() as String
    return ""
end function
function Hardware_CodecSupported(hw as Object, codec as String) as Boolean
    return codec = "H.264/AVC"
end function
function v4a21() as Object
    return {vodUrl:"https://stream.invalid/movie/master.m3u8?master=test"}
end function
function VodCollectCdns(data as Object) as Object
    return [{host:"stream.invalid",auth:"fixture"}]
end function
function v4a28(template as String, values as Object) as String
    return template
end function
function StreamHeaders(kit as Object, auth as String, license as Dynamic) as Object
    return {token: auth}
end function
sub TryStartVodViaBridge(variant as Object)
    m.bridgeCalls = m.bridgeCalls + 1
end sub
sub SetVodPlaybackState(state as String)
    m.playbackState = state
end sub
sub PlayVodUrl()
    m.probed = m.probed + 1
end sub
sub LaunchVodStream(url as String, headers as Dynamic, kind as String)
    m.launched = m.launched + 1
    m.url = url
    m.headers = headers
end sub
function TryNextVodVariant(reason as String) as Boolean
    m.nextRequests = m.nextRequests + 1
    return m.nextRequests = 1
end function
function same_task(other as Object) as Boolean
    return m.testId = other.testId
end function
function event_node() as Object
    return m.src
end function
function event_value() as String
    return m.value
end function
function evt(src as Object, value as String) as Object
    return {src:src,value:value,GetRoSGNode:event_node,GetData:event_value}
end function
function tn(id as Integer, status as String, generation as Integer, attempt as Integer) as Object
    return {testId:id,isSameNode:same_task,generation:generation,attempt:attempt,hlsSelection:true,selectionStatus:status,pickedIndex:1,pickedCodec:"H.264/AVC"}
end function
sub Main()
    m.failures = 0
    m.top = {}
    m.slbDataVod = {}
    m.vodLicense = {}
    m.hardwareInfo = {hevc:false, avc:true}
    m.vodVariants = [{videoFormat:"hls",mediaCode:"synthetic",codec:"H.265/HEVC",height:2160}]
    m.probed = 0
    m.bridgeCalls = 0
    TryStartVod()
    check_value("catalog HEVC cannot discard HLS before manifest", 1, m.probed)
    check_value("HLS candidate remains eligible for probing", "hls", m.vodVariants[0].format)
    check_value("no desktop fallback", 0, m.bridgeCalls)
    m.launched = 0
    m.vodGen = 3
    m.vodProbeAttempt = 4
    m.vodProbeOffset = 0
    m.vodVariantIdx = 0
    m.spinner = {}
    m.vodUrls = ["https://stream.invalid/first.m3u8", "https://stream.invalid/second.m3u8"]
    m.vodHeaders = {}
    m.vodUrlHeaders = [{test:"first"}, {test:"second"}]
    late = tn(1, "selected", 2, 4)
    current = tn(2, "selected", 3, 4)
    m.probeTask = current
    OnVodHostPicked(evt(late, "https://stream.invalid/stale.m3u8"))
    check_value("late result cannot launch player", 0, m.launched)
    child = "https://stream.invalid/selected-avc.m3u8"
    OnVodHostPicked(evt(current, child))
    check_value("playback consumes selected child URI", child, m.url)
    check_value("playback uses selected original host header set", "second", m.headers.test)
    check_value("manifest codec overrides catalog label", "H.264/AVC", m.top.detectedVideoCodec)
    OnVodHostPicked(evt(current, child))
    check_value("host result consumed exactly once", 1, m.launched)
    incompatible = tn(3, "incompatible", 3, 4)
    m.nextRequests = 0
    m.probeTask = incompatible
    OnVodHostPicked(evt(incompatible, ""))
    check_value("incompatible first source tries next alternative", 1, m.nextRequests)
    m.probeTask = incompatible
    OnVodHostPicked(evt(incompatible, ""))
    check_value("incompatible with no remaining variants surfaces nocodec", "nocodec", m.top.state)
    m.probeTask = tn(4, "transport_unverified", 3, 4)
    OnVodHostPicked(evt(m.probeTask, ""))
    check_value("network uncertainty does not claim incompatibility", "error", m.top.state)
    print "FAILURES="; m.failures
end sub
