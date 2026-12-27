function Owner() as Object
    return m.node
end function
function Completed() as Boolean
    return m.ready
end function
function SameProbe(other as Object) as Boolean
    return m.tag = other.tag
end function
function DoneNotice(node as Object, ready as Boolean) as Object
    return {node:node,ready:ready,GetRoSGNode:Owner,GetData:Completed}
end function
function IsVodFilterContext() as Boolean
    return true
end function
function VodCodecForItem(item as Object) as String
    return ""
end function
function SafeStr(value as Dynamic) as String
    if value = invalid then return ""
    return value.ToStr()
end function
sub ApplyVodFilter(keepSelection as Boolean)
end sub
sub RenderHeader()
end sub
sub RenderGrid()
end sub
sub ScheduleGridCodecProbe()
    m.scheduled = m.scheduled + 1
end sub
sub Main()
    m.failures = 0
    m.items = [{contentId:"next-synthetic-title"}]
    m.vodFilter = "all"
    m.codecProbeGen = 11
    m.scheduled = 0
    retired = {tag:"retired",generation:11,IsSameNode:SameProbe}
    current = {tag:"current",generation:11,IsSameNode:SameProbe}
    m.codecProbeTask = current
    OnGridCodecProbeDone(DoneNotice(retired,true))
    check_value("Retired same-generation completion cannot schedule a probe", 0, m.scheduled)
    m.scheduled = 0
    OnGridCodecProbeDone(DoneNotice(current,false))
    check_value("A false completion is ignored without retiring the owner", 0, m.scheduled)
    OnGridCodecProbeDone(DoneNotice(current,true))
    check_value("The current completion schedules pending work once", 1, m.scheduled)
    OnGridCodecProbeDone(DoneNotice(current,true))
    check_value("Duplicate completion cannot reschedule the same work", 1, m.scheduled)
    print "FAILURES="; m.failures.ToStr()
end sub
