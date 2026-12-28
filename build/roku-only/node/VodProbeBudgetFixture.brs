function FixtureTimeSpan() as Object
    return {TotalMilliseconds:FixtureElapsed, scene:m}
end function
function FixtureElapsed() as Integer
    return m.scene.elapsed
end function
function TryHead(url as String, headers as Object, clock = invalid as Dynamic) as String
    remaining = m.probeBudgetMs
    if remaining = invalid then remaining = 6000
    if clock <> invalid then remaining = remaining - clock.TotalMilliseconds()
    m.tried.Push(headers.fixture)
    m.elapsed = m.elapsed + remaining
    if m.quick then m.elapsed = m.elapsed - remaining + 100
    if m.quick and headers.fixture = "second" then return "accepted"
    return "inconclusive"
end function
sub Main()
    m.failures = 0
    m.top = {urls:["https://one.invalid/video", "https://two.invalid/video", "https://three.invalid/video"], headerList:[{fixture:"first"},{fixture:"second"},{fixture:"third"}], headers:{}}
    m.tried = []
    m.elapsed = 0
    m.quick = false
    Probe()
    check_value("Slow VOD probes share one wait budget instead of spending it per route", true, m.elapsed = 6000 and m.tried.Join(",") = "first")
    check_value("After the budget the first URL and original index remain the fallback", true, m.top.selectedIndex = 0 and m.top.okUrl = "https://one.invalid/video")
    m.tried = []
    m.elapsed = 0
    m.quick = true
    Probe()
    check_value("A quick rejection can still reach the second route with its own headers", true, m.top.selectedIndex = 1 and m.top.okUrl = "https://two.invalid/video" and m.tried.Join(",") = "first,second")
    if CheckReducedProbeBudget()
        m.top.budgetMs = 1500
        m.tried = []
        m.elapsed = 0
        m.quick = false
        Probe()
        check_value("A Task obeys the remaining 1500 ms instead of resetting to six seconds", true, m.elapsed = 1500 and m.tried.Join(",") = "first")
        m.top.budgetMs = 0
        m.tried = []
        m.elapsed = 0
        Probe()
        check_value("No transport starts with an exhausted inherited budget", 0, m.tried.Count())
    end if
    print "FAILURES="; m.failures
end sub
