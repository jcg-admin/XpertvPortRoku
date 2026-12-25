sub StopVodDurTask()
end sub
sub StopTsProxy()
end sub
sub PlayUrl(url as String, headers as Dynamic, seek as Boolean, fmt as String)
    m.direct.Push(url)
end sub
sub TryStartVodViaBridge(variant as Object)
    m.bridge.Push(variant)
    m.bridgeUsed = true
end sub
function PcBridge_LoadHost() as String
    return m.host
end function
function NodeMatch(node as Object) as Boolean
    return m.id = node.id
end function
sub IgnoreUnobserve(field as String)
end sub
function EventNode() as Object
    return m.node
end function
function EventData() as Object
    return m.cues
end function
function NewEvent(id as String, cues as Object) as Object
    node = {id: id, url: id + ".srt", isSameNode: NodeMatch, UnobserveField: IgnoreUnobserve}
    return {node: node, cues: cues, GetRoSGNode: EventNode, GetData: EventData}
end function
sub RenderSubAt(position as Integer)
    m.renders = m.renders + 1
end sub
sub FlashAV(text as String)
end sub
sub Main()
    m.failures = 0
    m.host = ""
    m.direct = []
    m.bridge = []
    m.bridgeUsed = false
    m.renders = 0
    m.vodVariantIdx = 0
    m.bestBridgeVariant = {codec: "HEVC"}
    m.vodVariants = [m.bestBridgeVariant]
    m.video = {position: 0}
    m.subGroup = {visible: false}
    m.subLabel = {text: ""}
    m.subShadow = {text: ""}
    m.subCache = {}
    LaunchVodStream("http://source.invalid/direct.m3u8", {}, "hls")
    check_value("Compatible HLS routes direct with no Bridge host", 1, m.direct.Count())
    stale = NewEvent("stale", [{text:"old"}])
    current = NewEvent("current", [{text:"new"}])
    m.srtTask = current.node
    OnSrtParsed(stale)
    check_value("Retired SRT node cannot publish", 0, m.renders)
    OnSrtParsed(current)
    check_value("Current SRT node publishes", 1, m.renders)
    check_value("Only current SRT text is selected", "new", m.subCues[0].text)
    check_value("Stale URL not cached", true, m.subCache["stale.srt"] = invalid)
    SubOff()
    check_value("Off only hides subtitles", false, m.subGroup.visible)
    check_value("SRT handling does not restart media", 1, m.direct.Count())
    check_value("C04 never requested Bridge", 0, m.bridge.Count())
    check_value("No Bridge fallback without configured host", false, TryNextVodVariant("no direct alternatives"))
    m.host = "bridge.invalid"
    check_value("Configured Bridge receives fallback after direct exhaustion", true, TryNextVodVariant("no direct alternatives"))
    check_value("Bridge fallback invoked only once", 1, m.bridge.Count())
    check_value("No repeated fallback after Bridge use", false, TryNextVodVariant("no direct alternatives"))
    print "FAILURES="; m.failures
end sub
