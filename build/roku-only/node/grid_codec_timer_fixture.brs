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
    if item.code <> invalid then return item.code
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
    m.lastQueue = queue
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
    if CheckHistory() then CheckHistoryProbe()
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


sub CheckHistoryProbe()
    ' Los canales del historial nunca son títulos VOD, aun con contentId.
    m.catIdx = 3
    m.starts = 0
    live = { contentId:"shared-id", code:"channel-code", _historyKind:"live" }
    rawLive = { contentId:"background-channel", _historyKind:"live" }
    vod = { contentId:"shared-id", code:"title-code", _historyKind:"movie" }
    regular = { contentId:"regular-title" }
    m.items = [live, vod]
    m.rawItems = [live, vod, rawLive, regular]
    timer = {tag:"mixed-history", control:"start", IsSameNode:SameTimer}
    m.codecProbeTimer = timer
    OnGridCodecProbeTimer({node:timer, GetRoSGNode:Owner})
    check_value("Visible Live row cannot take a VOD identity", true, m.lastQueueSize = 2 and m.startedTitle = "shared-id" and m.lastQueue[0].id = "title-code" and m.lastQueue[0].key = VodCodecKey(vod) and m.lastQueue[0].columnId = 87026 and m.lastQueue[0].contentId = vod.contentId and not GridCodecProbeEligible(live))
    check_value("Background Live row is not queued and normal VOD remains eligible", true, m.lastQueueSize = 2 and m.lastQueue[1].contentId = "regular-title")
    m.starts = 0
    m.items = [live]
    m.rawItems = [live, rawLive]
    m.codecProbeTimer = timer
    OnGridCodecProbeTimer({node:timer, GetRoSGNode:Owner})
    check_value("Live-only History does not initiate a VOD probe", 0, m.starts)
    m.codecGridScope = "2|3|"
    m.codecProbeTaskScope = m.codecGridScope
    m.scheduled = 0
    completed = {tag:"history-completed", generation:2, items:[{key:VodCodecKey(vod)}], IsSameNode:SameTimer}
    m.codecProbeTask = completed
    OnGridCodecProbeDone({node:completed, GetRoSGNode:Owner, GetData:DoneValue})
    check_value("Completion cannot re-arm a VOD probe for Live-only History", 0, m.scheduled)
end sub
