sub Main()
    m.failures = 0
    reset_window()
    nl = Chr(10)
    duration = "#EXTINF:2," + nl
    primary = "https://first.invalid/feeds/hd/index.m3u8?manifest=only"
    alternate = "https://second.invalid/alt/window.m3u8"
    body = "#EXTM3U" + nl + "#EXT-X-MEDIA-SEQUENCE:12" + nl
    body = body + duration + "../parts/a.ts?segment=one" + nl
    body = body + duration + "/global/b.ts" + nl
    body = body + duration + "https://media.invalid/static/c.ts" + nl
    IngestManifest(body, primary)
    IngestManifest(body, primary)
    nextBody = "#EXTM3U" + nl + "#EXT-X-MEDIA-SEQUENCE:8" + nl
    nextBody = nextBody + duration + "d.ts" + nl
    IngestManifest(nextBody, alternate)
    local = AccumulateAndBuild()
    check_value("Relative segment resolves against upstream path", true, Instr(1, local, "https://first.invalid/feeds/parts/a.ts?segment=one" + nl) > 0)
    check_value("Root path resolves against upstream authority", true, Instr(1, local, "https://first.invalid/global/b.ts" + nl) > 0)
    check_value("Absolute CDN segment remains absolute", true, Instr(1, local, "https://media.invalid/static/c.ts" + nl) > 0)
    check_value("Alternate segment keeps its own base", true, Instr(1, local, "https://second.invalid/alt/d.ts" + nl) > 0)
    check_value("Manifest query is not inherited", 0, Instr(1, local, "manifest=only"))
    check_value("Replay and origin switch preserve sequence count", 4, m.servedN)
    check_value("One discontinuity separates origins", 1, m.discNext)
    unsafe = "#EXTM3U" + nl + "#EXT-X-MEDIA-SEQUENCE:20" + nl
    unsafe = unsafe + duration + "//ambiguous.invalid/rejected.ts" + nl
    IngestManifest(unsafe, primary)
    check_value("Ambiguous reference cannot change the emitted window", local, AccumulateAndBuild())
    check_value("Ambiguous reference cannot promote a different origin", alternate, m.segmentOrigin)
    reset_window()
    opaque = "#EXTM3U" + nl + "#EXT-X-MEDIA-SEQUENCE:32" + nl
    opaque = opaque + duration + "OpaqueResource?segment=a" + nl
    opaque = opaque + duration + "#EXT-X-GAP" + nl + "opaqueResource?segment=b" + nl
    IngestManifest(opaque, primary)
    resolved = AccumulateAndBuild()
    check_value("Explicit segment URI can be an opaque name", true, Instr(1, resolved, "https://first.invalid/feeds/hd/OpaqueResource?segment=a" + nl) > 0)
    check_value("Opaque paths keep the original case", true, Instr(1, resolved, "https://first.invalid/feeds/hd/opaqueResource?segment=b" + nl) > 0)
    check_value("Opaque names count as distinct sequence entries", 2, m.servedN)
    print "FAILURES="; m.failures.ToStr()
end sub
