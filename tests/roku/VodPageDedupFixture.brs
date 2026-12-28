function Owner() as Object
    return m.task
end function
function GetData() as Object
    return m.payload
end function
function SameNode(other as Object) as Boolean
    return m.id = other.id
end function
function Api_ParseOp(raw as Dynamic) as Dynamic
    return raw
end function
function IsVodSection(id as String) as Boolean
    return id = "movies"
end function
function SafeStr(value as Dynamic) as String
    if value = invalid then return ""
    return value
end function
sub ApplyVodFilter(preserveFocus as Boolean)
    m.items = m.rawItems
end sub
sub RenderHeader()
end sub
sub RenderGrid()
end sub
sub MaybeEnterPending()
end sub
sub MaybeLoadMoreVod()
    if m.autoCalls = invalid then m.autoCalls = 0
    m.autoCalls = m.autoCalls + 1
end sub
function GRID_COLS() as Integer
    return 5
end function
sub SetGridError(scope as String, reason as String)
    m.error = reason
end sub
sub Main()
    m.failures = 0
    m.navIdx = 0
    m.NAV = [{id:"movies"}]
    m.vodFilter = "all"
    m.vodLoadingMore = true
    m.vodPage = 1
    m.pendingVodPage = 2
    m.rawItems = [{contentId:"A", name:"first"}]
    m.gridIdx = 7
    m.itemTask = {id:2, IsSameNode:SameNode}
    payload = {assetList:[{contentId:"A",name:"duplicate"}, {contentId:"a",name:"case"},
                {contentId:"B",name:"new"}, {contentId:"B",name:"repeat"}, {name:"anonymous"}], totalSize:12}
    OnVodPageResp({task:m.itemTask, payload:payload, GetRoSGNode:Owner, GetData:GetData})
    check_value("Keep only distinct identifiable rows and preserve anonymous rows", 4, m.rawItems.Count())
    check_value("Preserve first occurrence and keep case-distinct ID", "first,case,new,anonymous", m.rawItems[0].name + "," + m.rawItems[1].name + "," + m.rawItems[2].name + "," + m.rawItems[3].name)
    check_value("Valid page advances and leaves loading state", true, m.vodPage = 2 and not m.vodLoadingMore)
    check_value("Current grid selection survives append", 7, m.gridIdx)
    m.vodFilter = "avc"
    m.autoCalls = 0
    m.vodAutoFetchCount = 0
    m.vodLoadingMore = true
    m.pendingVodPage = 3
    m.itemTask = {id:3, IsSameNode:SameNode}
    duplicate = {assetList:[{contentId:"A"}, {contentId:"B"}], totalSize:100}
    OnVodPageResp({task:m.itemTask, payload:duplicate, GetRoSGNode:Owner, GetData:GetData})
    check_value("Duplicate-only page does not auto-request again", 0, m.autoCalls)
    check_value("Duplicate-only page preserves previous rows and settles", true, m.rawItems.Count() = 4 and not m.vodLoadingMore)
    check_value("Duplicate-only page keeps cursor advancement for later navigation", 3, m.vodPage)
    print "FAILURES="; m.failures.ToStr()
end sub
