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
    print "FAILURES="; m.failures.ToStr()
end sub
