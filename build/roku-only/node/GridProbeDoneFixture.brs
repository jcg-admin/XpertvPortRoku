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
function VodCodecForItem(item as Object) as String
    return ""
end function
function SafeStr(value as Dynamic) as String
    if value = invalid then return ""
    return value.ToStr()
end function
sub RenderHeader()
end sub
sub RenderGrid()
end sub
sub ScheduleGridCodecProbe()
    m.scheduled = m.scheduled + 1
end sub
sub Main()
    m.failures = 0
    m.NAV = [{id:"vod"}]
    m.navIdx = 0
    m.catIdx = 0
    m.codecProbeTaskScope = "0|0|"
    m.items = [{contentId:"next-synthetic-title"}]
    m.vodFilter = "all"
    m.codecProbeGen = 11
    m.scheduled = 0
    retired = {tag:"retired",generation:11,IsSameNode:SameProbe}
    current = {tag:"current",generation:11,items:[],IsSameNode:SameProbe}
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
    CheckCatalogStateAfterCodecDone(current)
    print "FAILURES="; m.failures.ToStr()
end sub

function ItemCode(item as Object) as String
    return item.contentId
end function
function GRID_COLS() as Integer
    return 4
end function
function VisRows() as Integer
    return 2
end function
function CatalogViewportOffset(row as Integer, offset as Integer, visible as Integer) as Integer
    return offset
end function
sub CheckCatalogStateAfterCodecDone(owner as Object)
    m.NAV = [{id:"vod"}]
    m.navIdx = 0
    m.vodFilter = "hide_hevc"
    m.rawItems = []
    m.items = []
    m.gridIdx = 0
    m.rowOffset = 0
    m.vodPage = 0
    m.vodTotal = 0
    m.vodLoadingMore = true
    m.gridState = "loading"
    m.codecProbeTask = owner
    OnGridCodecProbeDone(DoneNotice(owner,true))
    check_value("Codec completion cannot mark a pending catalog empty", "loading", m.gridState)
    check_value("Codec completion retires its own owner not the pending page", true, m.codecProbeTask = invalid and m.vodLoadingMore)
    m.vodLoadingMore = false
    SetGridError("filter", "timeout_20s")
    m.codecProbeTask = owner
    OnGridCodecProbeDone(DoneNotice(owner,true))
    check_value("Codec completion preserves a real retryable catalog error", true, m.gridState = "error" and Instr(1,m.errorDetail,"no respondió") > 0)
    m.rawItems = [{contentId:"A"},{contentId:"B"}]
    m.items = m.rawItems
    m.gridIdx = 1
    m.gridState = "ready"
    m.codecProbeTask = owner
    OnGridCodecProbeDone(DoneNotice(owner,true))
    check_value("Ready catalog refresh keeps its focused title", true, m.gridState = "ready" and m.items[m.gridIdx].contentId = "B")
end sub
