sub Main()
    m.failures = 0
    m.template = "https://source.invalid/fixture_media.ts"
    m.av1 = false
    RouteCase("lone_known_incompatible_av1", false, "", [Variant("AV1")], "", 0, 0)
    RouteCase("mixed_pruned_av1", false, "bridge.invalid", [Variant("AV1"), Variant("H.264/AVC")], "H.264/AVC", 1, 0)
    check_value("fallback inventory contains only compatible AVC", 2, m.vodVariants.Count())
    m.av1 = invalid
    RouteCase("unknown_av1_remains_eligible", true, "", [Variant("AV1")], "AV1", 1, 0)
    m.av1 = false
    m.template = "https://source.invalid/master.m3u8"
    RouteCase("hls_master_not_filtered_by_catalog_av1", false, "", [Variant("AV1")], "AV1", 1, 0)
    print "FAILURES="; m.failures
end sub
