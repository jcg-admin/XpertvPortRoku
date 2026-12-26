function SafeStr(value as Dynamic) as String
    if value = invalid then return ""
    return value.ToStr()
end function
sub XuperSaveHost(url as String)
end sub
sub Main()
    m.failures = 0
    m.top = {generation:19,action:"ping",bridgeHost:""}
    RunBridgeTask()
    check_value("Missing Bridge host has internal English code", "missing_host", m.top.result.error)
    check_value("Bridge result retains caller generation", 19, m.top.result.generation)
    m.top = {urls:[]}
    XuperTask()
    check_value("Missing Portal URL has internal English code", "missing_url", m.top.error)
    m.top = {srcUrl:""}
    RunProxy()
    check_value("Missing manifest URL has internal English code", "missing_url", m.top.error)
    print "FAILURES="; m.failures.ToStr()
end sub
