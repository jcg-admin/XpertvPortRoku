function VodAudioPenalty(audio as String) as Integer
    return 0
end function
sub Main()
    m.failures = 0
    check_value("A malformed dimension prefix cannot exclude a rendition", 0, VodTrackHeight({height:"2160pending"}, {}, ""))
    check_value("A malformed movie dimension can fall back to an explicit group value", 1080, VodTrackHeight({height:"2160pending"}, {height:1080}, ""))
    check_value("A fractional declared height cannot be truncated to UHD", 0, VodTrackHeight({height:"2160.5"}, {}, ""))
    check_value("A fractional alias cannot hide a valid sibling dimension", 1080, VodTrackHeight({videoHeight:"2160.5", pixelHeight:1080}, {}, ""))
    check_value("A negated quality label cannot imply UHD", 0, VodTrackHeight({}, {}, "not4k"))
    check_value("A free-text warning is not a quality declaration", 0, VodTrackHeight({}, {}, "UHD unavailable"))
    check_value("Explicit numeric rendition height retains authority", 1080, VodTrackHeight({height:1080}, {height:2160}, "4K"))
    check_value("A standard display dimension declaration remains a hint", 2160, VodTrackHeight({}, {}, "3840x2160"))
    check_value("A standard quality and HDR label remains a hint", 1080, VodTrackHeight({}, {}, "1080p HDR"))
    check_value("A resolution alias remains a hint", 2160, VodTrackHeight({}, {}, "4K"))
    check_value("Malformed frame-rate prefix is not a numeric result", 0, VodTrackNumber({fps:"60pending"}, ["fps"]))
    check_value("Legitimate fractional frame rate remains numeric", true, Abs(VodTrackNumber({fps:"59.94"}, ["fps"]) - 59.94) < 0.001)
    check_value("High-precision numeric frame rate remains usable", true, Abs(VodTrackNumber({fps:29.97002997}, ["fps"]) - 29.97003) < 0.001)
    unknown = {codec:"", rawEncode:"notav1", height:1080}
    reference = {codec:"", rawEncode:"unknown", height:1080}
    check_value("Unknown raw label cannot introduce an AV1 penalty", VodVariantScore(reference, {}, 0), VodVariantScore(unknown, {}, 0))
    check_value("A declared AV1 family preserves its codec penalty", true, VodVariantScore({codec:"AV1",height:1080}, {}, 0) > VodVariantScore(reference, {}, 0))
    print "FAILURES=";m.failures
end sub
