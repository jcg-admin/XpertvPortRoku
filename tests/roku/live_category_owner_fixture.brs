function EventNode() as Object
    return m.owner
end function

function EventData() as Dynamic
    return m.value
end function

function SameNode(other as Dynamic) as Boolean
    return other <> invalid and m.id = other.id
end function

function Api_ParseOp(value as Dynamic) as Dynamic
    m.parseCount = m.parseCount + 1
    return value
end function

function Tern(value as Boolean, yes as String, no as String) as String
    if value then return yes
    return no
end function

sub SetGridError(scope as String, reason as String)
    m.errorCount = m.errorCount + 1
end sub

sub RenderHeader()
end sub
sub RenderGrid()
end sub
sub MaybeEnterPending()
    m.focusEffects = m.focusEffects + 1
end sub
sub FullCategoryLoaded()
end sub
sub ContinueLiveStartup()
end sub
sub ContinueLiveResume()
end sub

sub Main()
    m.failures = 0
    m.parseCount = 0
    m.errorCount = 0
    m.focusEffects = 0
    m.gridIdx = 3
    m.rowOffset = 2
    m.gridState = "ready"
    m.items = ["existing"]
    m.activeItemCacheKey = "new_category"
    m.itemCache = {}
    retired = {id:"old", IsSameNode:SameNode}
    active = {id:"new", IsSameNode:SameNode}
    m.itemTask = active
    OnItemsResp({owner:retired, value:{channelList:["old_category"]}, GetRoSGNode:EventNode, GetData:EventData})
    check_value("Retired payload is not parsed", 0, m.parseCount)
    check_value("Visible rows remain in current category", "existing", m.items[0])
    check_value("Current category cache is not poisoned", true, m.itemCache.new_category = invalid)
    check_value("Current selection is not reset", 3, m.gridIdx)
    check_value("Retired response does not enter pending focus", 0, m.focusEffects)

    m.parseCount = 0
    m.focusEffects = 0
    OnItemsResp({owner:active, value:{channelList:["new_item"]}, GetRoSGNode:EventNode, GetData:EventData})
    check_value("Active category is rendered and cached", "new_item", m.itemCache.new_category[0])
    check_value("Active response drives pending focus once", 1, m.focusEffects)
    print "FAILURES="; m.failures.ToStr()
end sub
