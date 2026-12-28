function TryHead(url as String, headers as Object, clock = invalid as Dynamic) as String
    m.tried.Push(headers.fixture)
    if headers.fixture = m.success then return "accepted"
    return "inconclusive"
end function
sub Main()
    m.failures = 0
    m.top = {urls:["fixture-repeat","fixture-repeat"],headers:{fixture:"fallback"},headerList:[{fixture:"one"},{fixture:"two"}]}
    m.tried = []
    m.success = "two"
    Probe()
    check_value("Probe publishes the second matching route and its index", true, m.top.okUrl = "fixture-repeat" and m.top.selectedIndex = 1 and m.tried.Join(",") = "one,two")
    m.success = "none"
    Probe()
    check_value("Unsuccessful probes retain the first route fallback", true, m.top.okUrl = "fixture-repeat" and m.top.selectedIndex = 0)
    m.top.urls = []
    Probe()
    check_value("Empty probe resets the index and address", true, m.top.selectedIndex = -1 and m.top.okUrl = "")
    print "FAILURES="; m.failures.ToStr()
end sub
