sub Main()
    m.failures = 0
    check_value("Missing frame rate remains unknown", 0, VodTrackNumber({},["fps"]))
    check_value("A valid integer dimension returns a numeric result", 1080, VodTrackNumber({height:1080},["height"]))
    check_value("A fractional frame rate remains numeric", true, Abs(VodTrackNumber({fps:"59.94"},["fps"]) - 59.94) < 0.001)
    print "FAILURES=";m.failures
end sub
