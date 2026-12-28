function Owner() as Object
    return m.node
end function
function SameTimer(other as Object) as Boolean
    return m.tag = other.tag
end function
function IsVodFilterContext() as Boolean
    return true
end function
function GRID_COLS() as Integer
    return 3
end function
function VisRows() as Integer
    return 1
end function
function VodCodecForItem(item as Object) as String
    return ""
end function
function VodCodecKey(item as Object) as String
    return item.contentId + "|" + SafeStr(item.version)
end function
function ItemCode(item as Object) as String
    return item.contentId
end function
function SafeStr(value as Dynamic) as String
    if value = invalid then return ""
    return value.ToStr()
end function
function Tern(value as Boolean, yes as Dynamic, no as Dynamic) as Dynamic
    if value then return yes
    return no
end function
function IsSeries(item as Object) as Boolean
    return false
end function
sub StartGridCodecProbe(queue as Object)
    m.starts = m.starts + 1
    m.startedTitle = queue[0].contentId
    m.lastQueueSize = queue.Count()
end sub
sub Main()
    m.failures = 0
    m.items = [{contentId:"current-title"}]
    m.rowOffset = 0
    m.seriesMode = false
    m.seriesContentId = ""
    m.starts = 0
    current = {tag:"current",control:"start",IsSameNode:SameTimer}
    retired = {tag:"retired",control:"stop",IsSameNode:SameTimer}
    m.codecProbeTimer = current
    OnGridCodecProbeTimer({node:retired,GetRoSGNode:Owner})
    check_value("Retired timer cannot start a probe for the newly visible title", 0, m.starts)
    check_value("Retired timer does not stop the current debounce", "start", current.control)
    m.starts = 0
    m.codecProbeTimer = current
    event = {node:current,GetRoSGNode:Owner}
    OnGridCodecProbeTimer(event)
    check_value("Current timer starts the visible title exactly once", "1:current-title", m.starts.ToStr() + ":" + m.startedTitle)
    OnGridCodecProbeTimer(event)
    check_value("A duplicate timer notice cannot start a second probe", 1, m.starts)
    if CheckCompletion() then CheckCompletedBatch()
    print "FAILURES="; m.failures.ToStr()
end sub

function DoneValue() as Boolean
    return true
end function
sub ApplyVodFilter(keep as Boolean)
end sub
sub RenderHeader()
end sub
sub RenderGrid()
end sub
sub ScheduleGridCodecProbe()
    m.scheduled = m.scheduled + 1
end sub
sub CheckCompletedBatch()
    m.codecProbeGen = 2
    m.catIdx = 1
    m.navIdx = 2
    m.vodFilter = "all"
    m.gridState = "ready"
    m.scheduled = 0
    m.codecGridScope = "2|1|"
    m.codecProbeTaskScope = m.codecGridScope
    first = {contentId:"inconclusive"}
    m.items = [first]
    m.rawItems = m.items
    completed = {tag:"completed", generation:2, items:[{key:VodCodecKey(first)}], IsSameNode:SameTimer}
    m.codecProbeTask = completed
    OnGridCodecProbeDone({node:completed, GetRoSGNode:Owner, GetData:DoneValue})
    check_value("Owned unknown completion does not schedule itself again", 0, m.scheduled)
    m.items = [first, {contentId:"new-title"}]
    m.rawItems = m.items
    timer = {tag:"new-step", control:"start", IsSameNode:SameTimer}
    m.codecProbeTimer = timer
    OnGridCodecProbeTimer({node:timer, GetRoSGNode:Owner})
    check_value("New titles remain eligible without replaying the unknown title", true, m.lastQueueSize = 1 and m.startedTitle = "new-title")
    m.items = [{contentId:"inconclusive", version:"revised"}]
    m.rawItems = m.items
    m.codecProbeTimer = timer
    OnGridCodecProbeTimer({node:timer, GetRoSGNode:Owner})
    check_value("A changed source version remains eligible", true, m.lastQueueSize = 1 and m.startedTitle = "inconclusive")
    m.catIdx = 2
    m.items = [first]
    m.rawItems = m.items
    m.starts = 0
    m.codecProbeTimer = timer
    OnGridCodecProbeTimer({node:timer, GetRoSGNode:Owner})
    check_value("An explicit category change allows a fresh attempt", true, m.starts = 1 and m.startedTitle = "inconclusive")
end sub
