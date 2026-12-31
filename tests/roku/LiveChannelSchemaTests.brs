function EventNode() as Object
    return m.source
end function
function EventData() as Dynamic
    return m.data
end function
function SameNode(other as Object) as Boolean
    return m.id = other.id
end function
function Api_ParseOp(value as Dynamic) as Dynamic
    m.parses += 1
    return value
end function
function Tern(value as Boolean, yes as String, no as String) as String
    if value then return yes
    return no
end function
sub SetGridError(scope as String, reason as String)
    m.error = scope + ":" + reason
end sub
sub RenderHeader()
end sub
sub RenderGrid()
end sub
sub MaybeEnterPending()
    m.focus += 1
end sub
sub FullCategoryLoaded()
end sub
sub ContinueLiveStartup()
end sub
sub ContinueLiveResume()
end sub
sub ArmCategory(preserveCache = false as Boolean)
    m.parses = 0
    m.error = ""
    m.focus = 0
    if not preserveCache
        m.itemCache = {}
        m.itemCacheOrder = []
        m.liveCatalogCacheStamps = invalid
    end if
    m.activeItemCacheKey = "test:1"
    m.itemTask = {id:"owned", IsSameNode:SameNode}
    m.activeItemCatalogContext = "fixture"
    m.items = [{id:"previous"}]
end sub
sub Deliver(data as Object, id = "owned" as String)
    OnItemsResp({source:{id:id, IsSameNode:SameNode}, data:data, GetRoSGNode:EventNode, GetData:EventData})
end sub
function CacheIsEmptyList() as Boolean
    rows = m.itemCache["test:1"]
    if rows = invalid then return false
    return Type(rows) = "roArray" and rows.Count() = 0
end function
function CurrentRow() as String
    if Type(m.items) <> "roArray" then return ""
    if m.items.Count() = 0 or Type(m.items[0]) <> "roAssociativeArray" then return ""
    return m.items[0].id
end function
sub Main()
    m.failures = 0
    ArmCategory()
    Deliver({channelList:{bad:1}, liveList:[{id:"good"}]})
    check_value("Invalid primary can fall back to a valid alias", "good", CurrentRow())
    check_value("Only valid alias rows enter cache", "roArray", Type(m.itemCache["test:1"]))
    ArmCategory()
    Deliver({channelList:[17], liveList:{bad:1}, list:[true]})
    check_value("Present unusable aliases report invalid list", "channelList:invalid_list", m.error)
    check_value("Invalid list does not pollute cache", true, m.itemCache["test:1"] = invalid)
    check_value("Invalid list preserves previous rows and focus", true, CurrentRow() = "previous" and m.focus = 0)
    ArmCategory()
    Deliver({channelList:[], liveList:{bad:1}})
    check_value("Valid empty alias remains cacheable despite malformed secondary", true, CacheIsEmptyList())
    ArmCategory()
    Deliver({channelList:[], liveList:[], list:[]})
    check_value("Explicitly empty result remains cacheable", true, CacheIsEmptyList())
    check_value("Explicitly empty result is not an error", "", m.error)
    ArmCategory()
    Deliver({channelList:[{id:"cached"}]})
    retained = FormatJson(m.itemCache["test:1"])
    ArmCategory(true)
    Deliver({})
    check_value("Absent aliases report invalid list", "channelList:invalid_list", m.error)
    check_value("Absent aliases preserve valid cached rows", true, not CacheIsEmptyList() and retained = FormatJson(m.itemCache["test:1"]))
    check_value("Absent aliases preserve visible rows and focus", true, CurrentRow() = "previous" and m.focus = 0)
    ArmCategory(true)
    Deliver({list:[]})
    check_value("Explicit empty list replaces retained cache", true, CacheIsEmptyList())
    check_value("Explicit empty list clears visible rows without error", true, m.items.Count() = 0 and m.error = "")
    ArmCategory()
    Deliver({channelList:[{id:"first"}], list:[{id:"second"}]})
    check_value("First valid nonempty alias still wins", "first", CurrentRow())
    ArmCategory()
    Deliver({channelList:[{id:"stale"}]}, "retired")
    check_value("Retired response remains unparsed and preserves cache", true, m.parses = 0 and m.itemCache["test:1"] = invalid)
    check_value("Retired response preserves visible rows and focus", true, CurrentRow() = "previous" and m.focus = 0)
    print "FAILURES="; m.failures
end sub
