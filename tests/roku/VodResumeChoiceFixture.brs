function SafeStr(value as Dynamic) as String
    if value = invalid then return ""
    return value.ToStr()
end function
function ReadVodWatchPosition(contentId as Dynamic, seriesId as Dynamic) as Dynamic
    if contentId = "episode" and seriesId = "season" then return 81
    return invalid
end function
sub Main()
    m.failures = 0
    request = {mode:"resume",contentId:"episode",seriesId:"season",position:81}
    check_value("Exact explicit request resolves saved seconds", 81, ResolveExplicitVodResume(request,"episode","season"))
    check_value("Different title cannot consume earlier request", 0, ResolveExplicitVodResume(request,"other","season"))
    check_value("Different season cannot consume earlier request", 0, ResolveExplicitVodResume(request,"episode","other"))
    request.position = 82
    check_value("A changed record cannot consume stale choice", 0, ResolveExplicitVodResume(request,"episode","season"))
    request.position = 81
    request.mode = "retry"
    check_value("Retry is not explicit resume", 0, ResolveExplicitVodResume(request,"episode","season"))
    print "FAILURES=";m.failures
end sub
