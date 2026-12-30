sub Main()
    m.failures = 0
    m.NAV = [{id:"history"}] : m.navIdx = 0 : m.catIdx = 0
    m.gridIdx = 2 : m.gridState = "ready" : m.vodFilter = "hide_hevc"
    live = {channelCode:"shared",_historyKind:"live"}
    movie = {contentId:"shared",_historyKind:"vod"}
    filteredOut = {contentId:"filtered", codec:"H.265/HEVC", _historyKind:"vod"}
    m.rawItems = [filteredOut, live, movie]
    m.items = [filteredOut, live, movie]
    m.vodDetailMode = "movie"
    m.vodDetailItem = movie
    m.content = {visible:false} : m.rail = {visible:false}
    m.top = {SetFocus:SetFocusStub}
    m.vodDetailOverlay = {visible:true,GetChildren:ChildrenStub,RemoveChildren:RemoveChildrenStub}
    m.codecProbeGen = 2
    SyncGridCodecProbeScope()
    m.codecProbeTaskScope = m.codecGridScope
    owner = {generation:2,items:[],IsSameNode:SameTask}
    m.codecProbeTask = owner
    OnGridCodecProbeDone({owner:owner,GetRoSGNode:ProbeNode,GetData:ProbeDone})
    check_value("Owned completion refreshes the filtered history behind detail", true, m.codecProbeTask = invalid and m.items.Count() = 2 and m.vodDetailOverlay.visible)
    CloseVodDetail()
    check_value("Closing detail restores the catalog focus surface", true, m.top.focused and m.content.visible and not m.vodDetailOverlay.visible)
    check_value("Returning focus selects the same VOD row instead of the live row with its code", "vod", m.items[m.gridIdx]._historyKind)
    print "FAILURES="; m.failures
end sub

function SameTask(other as Object) as Boolean
    return other.generation = m.generation
end function
function ProbeNode() as Object
    return m.owner
end function
function ProbeDone() as Boolean
    return true
end function
function IsVodSection(navId as String) as Boolean
    return false
end function
function VodCodecForItem(item as Object) as String
    return SafeStr(item.codec)
end function
function SafeStr(value as Dynamic) as String
    if value = invalid then return ""
    return value.ToStr()
end function
function GridCodecProbeEligible(item as Object) as Boolean
    return false
end function
sub ScheduleGridCodecProbe()
end sub
sub EnsureRowVisible()
end sub
sub RenderHeader()
end sub
sub RenderGrid()
end sub
sub RetireVodDetailWarning()
end sub
sub RetireVodDetailTask()
end sub
sub RetireVodDetailProbe()
end sub
sub SetFocusStub(focused as Boolean)
    m.focused = focused
end sub
function ChildrenStub(count as Integer, start as Integer) as Object
    return []
end function
sub RemoveChildrenStub(children as Object)
end sub

sub RetireVodDetailPoster()
end sub
