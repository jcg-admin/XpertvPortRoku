function EventNode() as Object
    return m.node
end function
function EventResult() as Object
    return m.result
end function
function SameProbe(other as Object) as Boolean
    return m.tag = other.tag
end function
function ProbeNotice(node as Object, generation as Integer) as Object
    return {node:node,result:{generation:generation,key:"synthetic",id:"fixture",codec:"H.264/AVC"},GetRoSGNode:EventNode,GetData:EventResult}
end function
function SafeStr(value as Dynamic) as String
    if value = invalid then return ""
    return value.ToStr()
end function
sub SaveVodCodec(key as String, itemId as String, codec as String)
    m.projections = m.projections + 1
end sub
sub RenderVodDetail()
end sub
sub ApplyTileCodecBadge(bg as Object, lbl as Object, codec as String)
end sub
sub Main()
    m.failures = 0
    m.detailProbeGen = 11
    m.projections = 0
    m.vodDetailMode = ""
    retired = {tag:"retired",generation:11,IsSameNode:SameProbe}
    current = {tag:"current",generation:11,IsSameNode:SameProbe}
    OnDetailCodecProbeResult(ProbeNotice(retired,11))
    check_value("Closed detail cannot cache a result from its retired probe", 0, m.projections)
    m.projections = 0
    m.detailProbeTask = current
    m.vodDetailMode = "movies"
    OnDetailCodecProbeResult(ProbeNotice(retired,11))
    check_value("Wrong probe cannot cache a same-generation codec", 0, m.projections)
    m.projections = 0
    OnDetailCodecProbeResult(ProbeNotice(current,10))
    check_value("Current owner still rejects an obsolete result generation", 0, m.projections)
    OnDetailCodecProbeResult(ProbeNotice(current,11))
    check_value("Current probe and generation still persist codec evidence", 1, m.projections)
    print "FAILURES="; m.failures.ToStr()
end sub
