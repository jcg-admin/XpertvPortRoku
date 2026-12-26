function SameTask(other as Object) as Boolean
    return other.id = m.id
end function
function TaskOf() as Object
    return m.task
end function
function ErrorOf() as String
    return "synthetic error"
end function
function FailureFrom(task as Object) as Object
    return {task:task,GetRoSGNode:TaskOf,GetData:ErrorOf}
end function
function Api_LicenseGone(value as Dynamic) as Boolean
    return false
end function
function TryNextStartupCategory() as Boolean
    return false
end function
sub RenderFullLivePanel()
end sub
sub SetGridError(context as String, detail as Dynamic)
    m.errors = m.errors + 1
    m.lastError = context
end sub
sub Main()
    m.failures = 0
    m.errors = 0
    m.NAV = [{id:"vivo"},{id:"vod"}]
    m.navIdx = 0
    m.categories = [{id:10},{id:20}]
    m.catIdx = 1
    m.itemTask = {id:2,IsSameNode:SameTask}
    old = {id:1,IsSameNode:SameTask}
    m.activeItemCacheKey = "vivo:20"
    OnItemsError(FailureFrom(old))
    check_value("Replaced channel task cannot emit error", 0, m.errors)
    m.errors = 0
    m.catIdx = 0
    OnItemsError(FailureFrom(m.itemTask))
    check_value("Category changed before error", 0, m.errors)
    m.errors = 0
    m.catIdx = 1
    OnItemsError(FailureFrom(m.itemTask))
    check_value("Current category error is visible", 1, m.errors)
    m.errors = 0
    m.navIdx = 1
    m.episodeErrorSeriesId = "episode-parent"
    m.seriesContentId = "episode-parent"
    m.seriesMode = false
    OnItemsError(FailureFrom(m.itemTask))
    check_value("Exited series ignores late error", 0, m.errors)
    m.errors = 0
    m.seriesMode = true
    m.seriesContentId = "different-parent"
    OnItemsError(FailureFrom(m.itemTask))
    check_value("Different series ignores late error", 0, m.errors)
    m.errors = 0
    m.seriesContentId = "episode-parent"
    OnItemsError(FailureFrom(m.itemTask))
    check_value("Current episode list error is visible", 1, m.errors)
    print "FAILURES="; m.failures.ToStr()
end sub
