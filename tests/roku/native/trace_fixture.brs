sub Main()
    m.failures = 0
    q = Chr(34)
    lf = Chr(10)
    origin = "https://fixture.invalid/master.m3u8?private=synthetic"
    uri_avc = "https://fixture.invalid/alt.m3u8?protected=synthetic"
    video = "#EXTM3U" + lf + "#EXT-X-STREAM-INF:BANDWIDTH=9,CODECS=" + q + "hvc1.1" + q + lf + "high.m3u8" + lf
    mixed = video + "#EXT-X-STREAM-INF:BANDWIDTH=4,CODECS=" + q + "avc1.4" + q + lf + uri_avc + lf
    hardware = {avc:true, hevc:false}
    selected = HlsSelectVariant(mixed, origin, hardware, 0)
    rows = FixtureHlsDecisionRows(mixed, origin, selected, hardware, 8, 1)
    check_value("decision records cover both alternatives", 4, rows.Count())
    check_value("HEVC rejected because of hardware", "hardware", rows[1].cause)
    check_value("AVC selection emitted", "selected", rows[3].phase)
    check_value("safe codec label maps AVC", "avc", rows[3].codec)
    check_value("attempt retained", 8, rows[3].attempt)
    check_value("source ordinal retained", 1, rows[3].source_index)
    check_value("serialized telemetry omits URL and auth data", 0, Instr(1, FormatJson(rows), "https://"))
    rejected = HlsSelectVariant(video, origin, hardware, 0)
    terminal = FixtureHlsDecisionRows(video, origin, rejected, hardware, 9, 0)
    check_value("unsupported options emit terminal reason", "no_compatible", terminal[2].cause)
    print "FAILURES="; m.failures
end sub
