sub Main()
    m.failures = 0
    row = XprCauseRow("play_proxy_error_direct", 7, 5)
    check_value("next attempt is bound to generation", 7, row.generation)
    check_value("next attempt is retained", 5, row.attempt)
    check_value("no media fields retained", 3, row.Count())
    check_value("free form reasons are dropped", true, XprCauseRow("https://private.invalid/", 0, 0) = invalid)
    check_value("negative generation ignored", true, XprCauseRow("stop_channel_change", -1, 0) = invalid)
    check_value("watchdog and queue stay distinct", "fire_startup", XprCauseRow("fire_startup", 3, 0).phase)
    print "FAILURES="; m.failures
end sub
