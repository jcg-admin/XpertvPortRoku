function EventNode() as Object
    return m.node
end function
function EventValue() as Dynamic
    return m.value
end function
function SameProbe(other as Object) as Boolean
    return m.tag = other.tag
end function
function Notice(node as Object, value as Dynamic) as Object
    return {node:node,value:value,GetRoSGNode:EventNode,GetData:EventValue}
end function
function SafeStr(value as Dynamic) as String
    if value = invalid then return ""
    return value.ToStr()
end function
function ItemCode(item as Object) as String
    return item.code
end function
sub SaveVodCodec(key as String, itemId as String, codec as String)
    m.writes = m.writes + 1
end sub
sub ApplyTileCodecBadge(bg as Object, lbl as Object, codec as String)
end sub
sub RenderVodDetail()
end sub
function IsVodFilterContext() as Boolean
    return false
end function
function VodCodecForItem(item as Object) as String
    return ""
end function
sub ApplyVodFilter(keepSelection as Boolean)
end sub
sub RenderHeader()
end sub
sub RenderGrid()
end sub
sub ScheduleGridCodecProbe()
end sub
sub Main()
    m.failures = 0
    m.vodDetailMode = ""
    m.codecProbeGen = 11
    m.writes = 0
    oldNode = {tag:"retired",generation:11,IsSameNode:SameProbe}
    activeNode = {tag:"current",generation:11,IsSameNode:SameProbe}
    result = {generation:11,key:"fixture-key",id:"fixture-id",codec:"H.264/AVC"}
    OnCodecProbeResult(Notice(oldNode,result))
    check_value("Result without an active batch owner cannot reach cache", 0, m.writes)
    m.writes = 0
    m.codecProbeTask = activeNode
    m.codecResultOwner = activeNode
    OnCodecProbeResult(Notice(oldNode,result))
    check_value("Retired node with same generation cannot reach cache", 0, m.writes)
    m.writes = 0
    OnCodecProbeResult(Notice(activeNode,result))
    check_value("Current node result reaches cache before completion", 1, m.writes)
    OnGridCodecProbeDone(Notice(activeNode,true))
    OnCodecProbeResult(Notice(activeNode,result))
    check_value("Queued result for the completed batch is still delivered", 2, m.writes)
    print "FAILURES="; m.failures.ToStr()
end sub
