sub Main()
    m.failures = 0
    m.template = "https://source.invalid/fixture_media.ts"
    m.av1 = invalid
    RouteCase("unknown_av1_hevc_false", false, "bridge.invalid", [Variant("AV1")], "AV1", 1, 0)
    print "FAILURES="; m.failures
end sub
