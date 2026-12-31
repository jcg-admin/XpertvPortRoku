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
function SaveVodCodec(key as String, itemId as String, codec as String) as Boolean
    if m.codecContextRejected = true then return false
    m.writes = m.writes + 1
    return true
end function
sub ApplyTileCodecBadge(bg as Object, lbl as Object, codec as String)
    lbl.applied = codec
end sub
sub RenderVodDetail()
end sub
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
    m.NAV = [{id:"vod"}] : m.navIdx = 0 : m.catIdx = 0
    m.items = [] : m.vodFilter = "all" : m.gridState = "ready"
    SyncGridCodecProbeScope()
    m.codecProbeTaskScope = m.codecGridScope
    m.codecProbeGen = 11
    m.writes = 0
    oldNode = {tag:"retired",generation:11,IsSameNode:SameProbe}
    activeNode = {tag:"current",generation:11,items:[],IsSameNode:SameProbe}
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
    CheckEditionBadge(activeNode)
    if IncludeResultScopeCase() then CheckResultScope(activeNode)
    if IncludeResultScopeCase() then CheckRejectedCachePublication(activeNode)
    print "FAILURES="; m.failures.ToStr()
end sub

sub CheckEditionBadge(owner as Object)
    m.codecResultOwner = owner
    m.writes = 0
    label = {applied:""}
    m.renderedTiles = [{code:"title",key:"title|edition-new",codecBg:{},codecLbl:label}]
    OnCodecProbeResult(Notice(owner,{generation:11,key:"title|edition-old",id:"title",codec:"H.265/HEVC"}))
    check_value("A result for another edition cannot paint the visible badge", "", label.applied)
    label.applied = ""
    OnCodecProbeResult(Notice(owner,{generation:11,key:"",id:"title",codec:"H.265/HEVC"}))
    check_value("An unkeyed result cannot paint a versioned badge", "", label.applied)
    OnCodecProbeResult(Notice(owner,{generation:11,key:"title|edition-new",id:"title",codec:"H.264/AVC"}))
    check_value("Exact version paints while all owned observations reach the existing cache", true, label.applied = "H.264/AVC" and m.writes = 3)
    m.detailProbeTask = owner
    m.detailProbeGen = 22
    label.applied = ""
    OnDetailCodecProbeResult(Notice(owner,{generation:22,key:"title|edition-old",id:"title",codec:"H.265/HEVC"}))
    check_value("A detail probe cannot paint a grid tile from another edition", "", label.applied)
    OnDetailCodecProbeResult(Notice(owner,{generation:22,key:"title|edition-new",id:"title",codec:"H.264/AVC"}))
    check_value("A matching detail probe still paints the grid badge", "H.264/AVC", label.applied)
end sub

sub CheckResultScope(owner as Object)
    result = {generation:11,key:"shared-key",id:"shared-code",codec:"H.264/AVC"}
    label = {applied:""}
    m.renderedTiles = [{key:"shared-key",codecBg:{},codecLbl:label}]
    m.writes = 0
    m.catIdx = 1
    OnCodecProbeResult(Notice(owner,result))
    check_value("Previous category cannot write or repaint before a new probe starts", true, m.writes = 0 and label.applied = "")
    m.writes = 0 : label.applied = ""
    m.NAV = [{id:"search"}] : m.catIdx = 0 : m.searchQuery = "first"
    SyncGridCodecProbeScope()
    m.codecProbeTaskScope = m.codecGridScope
    m.searchQuery = "second"
    OnCodecProbeResult(Notice(owner,result))
    check_value("Previous Search query cannot publish to the current query", true, m.writes = 0 and label.applied = "")
    m.writes = 0 : label.applied = ""
    SyncGridCodecProbeScope()
    m.codecProbeTaskScope = m.codecGridScope
    OnCodecProbeResult(Notice(owner,result))
    check_value("The matching current query still persists and paints", true, m.writes = 1 and label.applied = "H.264/AVC")
end sub

sub CheckRejectedCachePublication(owner as Object)
    m.NAV = [{id:"vod"}] : m.navIdx = 0 : m.catIdx = 0
    SyncGridCodecProbeScope()
    m.codecProbeTaskScope = m.codecGridScope
    m.codecResultOwner = owner
    m.codecContextRejected = true
    label = {applied:""}
    m.renderedTiles = [{key:"title|edition-new",codecBg:{},codecLbl:label}]
    OnCodecProbeResult(Notice(owner,{generation:11,key:"title|edition-new",id:"title",codec:"H.265/HEVC"}))
    check_value("Cache rejection also prevents stale grid badge", "", label.applied)
    m.detailProbeTask = owner
    m.detailProbeGen = 22
    label.applied = ""
    OnDetailCodecProbeResult(Notice(owner,{generation:22,key:"title|edition-new",id:"title",codec:"H.265/HEVC"}))
    check_value("Cache rejection also prevents stale detail badge", "", label.applied)
end sub
