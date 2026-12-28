function v4a21() as Object
    return {}
end function
function v4a32(operation as String, args as Object) as String
    m.operation = operation
    return "synthetic"
end function
function Api_BuildPortalUrls(operation as String, config as Object) as Object
    return ["https://portal.invalid/example"]
end function
function Api_PortalHeaders(config as Object) as Object
    m.headerCalls = m.headerCalls + 1
    return {fixture: true}
end function
function FixtureCreateObject(kind as String, name as String) as Dynamic
    m.requested = kind + ":" + name
    return m.task
end function
sub Main()
    m.failures = 0
    m.headerCalls = 0
    m.task = invalid
    noTask = Api_OpTask("playVod", {contentId: "fixture"})
    check_value("Missing Portal node returns invalid", true, noTask = invalid)
    check_value("Missing Portal node does not build headers", 0, m.headerCalls)
    m.task = {}
    task = Api_OpTask("playVodEp", {contentId: "fixture", seriesContentId: "series"})
    check_value("Episode still requests its existing operation and Portal task", "playVodEp|roSGNode:PortalRequestTask", m.operation + "|" + m.requested)
    check_value("Valid task receives unmodified inputs", true, task.body = "synthetic" and task.urls.Count() = 1 and task.url = task.urls[0] and task.headers.fixture)
    print "FAILURES="; m.failures
end sub
