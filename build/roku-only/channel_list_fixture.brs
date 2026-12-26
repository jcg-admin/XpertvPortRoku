function SameTask(other as Object) as Boolean
    return other.id = m.id
end function
function TaskOf() as Object
    return m.task
end function
function BodyOf() as String
    return m.body
end function
function Api_ParseOp(value as String) as Dynamic
    return ParseJson(value)
end function
function Tern(condition as Boolean, yes as String, no as String) as String
    if condition then return yes
    return no
end function
sub SetGridError(context as String, value as Dynamic)
end sub
sub RenderHeader()
end sub
sub RenderGrid()
end sub
sub MaybeEnterPending()
end sub
sub FullCategoryLoaded()
end sub
sub ContinueLiveStartup()
end sub
sub ContinueLiveResume()
end sub
function ChannelEvent(task as Object, tag as String) as Object
    return {task:task, body:FormatJson({channelList:[tag]}), GetRoSGNode:TaskOf, GetData:BodyOf}
end function
sub Main()
    m.failures = 0
    m.NAV = [{id:"vivo"}]
    m.navIdx = 0
    m.categories = [{id:10},{id:20}]
    m.catIdx = 1
    m.itemCache = {}
    m.itemTask = {id:2,IsSameNode:SameTask}
    retired = {id:1,IsSameNode:SameTask}
    m.activeItemCacheKey = "vivo:20"
    m.items = ["cached"]
    OnItemsResp(ChannelEvent(retired,"retired"))
    check_value("Replaced response cannot poison active cache", invalid, m.itemCache["vivo:20"])
    m.catIdx = 0
    OnItemsResp(ChannelEvent(m.itemTask,"out-of-context"))
    check_value("Cached route cannot be replaced by pending response", "cached", m.items[0])
    m.catIdx = 1
    OnItemsResp(ChannelEvent(m.itemTask,"current"))
    check_value("Owned response fills current cache", "current", m.itemCache["vivo:20"][0])
    OnItemsResp(ChannelEvent(m.itemTask,"duplicate"))
    check_value("Already consumed owner cannot redraw", "current", m.items[0])
    print "FAILURES="; m.failures.ToStr()
end sub
