function ProbeOp(k as Object, operation as String, args as Object) as Object
    return m.response
end function

function ProbeVariantBytes(k as Object, cdns as Object, mediaCode as String, license as String, videoFmt as String) as String
    m.probes.push(mediaCode + ":" + videoFmt)
    return m.probeResult
end function

sub RunVariantCheck(groupCodec as String, episodeCodec as String, variantCodec as String, sampledCodec as String, expectedCodec as String, expectedProbe as String, scenario as String)
    mv = { contentId: "variant", licenseList: [{license: "fixture"}], videoFormat: "ts" }
    if variantCodec <> "" then mv.encodeFormat = variantCodec
    group = { movieList: [mv] }
    if groupCodec <> "" then group.encodeFormat = groupCodec
    episode = { totalMovieList: [group] }
    if episodeCodec <> "" then episode.encodeFormat = episodeCodec
    m.response = {episodeList: [episode]}
    m.probeResult = sampledCodec
    m.probes = []
    codec = ProbeSingleItem({}, [], {contentId: "item", columnId: 1, seriesContentId: "", isSeries: false})
    check_value(scenario + " codec", expectedCodec, codec)
    seen = ""
    if m.probes.count() > 0 then seen = m.probes[0]
    check_value(scenario + " probe transport hint", expectedProbe, seen)
end sub

sub Main()
    m.failures = 0
    RunVariantCheck("hevc", "", "", "H.264/AVC", "H.264/AVC", "variant:ts", "Group HEVC cannot suppress AVC byte evidence")
    RunVariantCheck("", "h264", "", "H.265/HEVC", "H.265/HEVC", "variant:ts", "Episode AVC cannot suppress HEVC byte evidence")
    RunVariantCheck("hevc", "", "", "", "", "variant:ts", "Unknown remains unknown without variant evidence")
    RunVariantCheck("h264", "", "hevc", "H.264/AVC", "H.265/HEVC", "", "Explicit variant HEVC is preserved")
    RunVariantCheck("hevc", "", "h264", "H.265/HEVC", "H.264/AVC", "", "Explicit variant AVC is preserved")
    print "FAILURES="; m.failures
end sub
