function CurrentWatchScope() as Dynamic
    return m.testScope
end function
sub Main()
    m.failures = 0
    m.top = {SetFocus:FocusStub, recentVodErrors:[]}
    m.vodDetailMode = ""
    m.content = {}
    m.rail = {}
    m.grids = 0
    ShowVodPlaybackError(true, "https://fixture.invalid/?token=fixture-secret")
    for idx = 0 to 5
        ShowVodPlaybackError(false, "vod_timeout_portal")
    end for
    ShowVodPlaybackError(false, "vod_timeout_startup")
    ShowVodPlaybackError(false, "vod_timeout_buffering")
    ShowVodPlaybackError(false, "vod_timeout_portal:https://fixture.invalid/?token=fixture-secret")
    entries = m.top.recentVodErrors
    encoded = FormatJson(entries)
    check_value("Retain no more than eight terminal entries", 8, entries.Count())
    check_value("Oldest format entry is retired, newer source entries remain", true, Instr(1, encoded, "VOD-005") = 0 and Instr(1, encoded, "VOD-002:source_timeout") > 0)
    check_value("Start and buffering are distinguishable", true, Instr(1, encoded, "VOD-002:startup_timeout") > 0 and Instr(1, encoded, "VOD-002:buffering_timeout") > 0)
    lastEntry = ""
    if entries.Count() > 0 then lastEntry = entries.Peek()
    check_value("A freeform error becomes an unspecified stage", "VOD-002:unspecified", lastEntry)
    check_value("Private endpoint and token are never stored", true, Instr(1, encoded, "fixture.invalid") = 0 and Instr(1, encoded, "fixture-secret") = 0)
    check_value("Unscoped observations are not exposed in Settings", invalid, GetRecentVodDiagnostic())
    m.testScope = "scope-a"
    ShowVodPlaybackError(false, "vod_timeout_portal", "scope-a")
    check_value("Owned recent diagnostic exposes only a sanitized stage", "VOD-002:source_timeout",GetRecentVodDiagnostic())
    check_value("Adopting a scope retires unscoped history",1,m.top.recentVodErrors.Count())
    m.testScope = "scope-b"
    check_value("Changed context cannot read or retain old diagnostic", invalid,GetRecentVodDiagnostic())
    check_value("Old diagnostic is retired without exposing its data",0,m.top.recentVodErrors.Count())
    m.testScope = "scope-a"
    check_value("Returning to old scope cannot restore retired observation",invalid,GetRecentVodDiagnostic())
    ShowVodPlaybackError(false, "vod_timeout_startup", "scope-b")
    check_value("Late foreign diagnostic cannot be associated with active scope",invalid,GetRecentVodDiagnostic())
    ShowVodPlaybackError(false, "vod_timeout_buffering", "scope-a")
    check_value("Fresh owned observation remains distinguishable", "VOD-002:buffering_timeout",GetRecentVodDiagnostic())
    ShowVodPlaybackError(false, "vod_timeout_startup", "scope-b")
    check_value("Foreign callback cannot displace current prior observation", "VOD-002:buffering_timeout",GetRecentVodDiagnostic())
    print "FAILURES="; m.failures.ToStr()
end sub
