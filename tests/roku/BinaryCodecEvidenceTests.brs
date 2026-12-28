function FixtureAscii(bytes as Object) as String
    text = ""
    for each byteValue in bytes
        text = text + Chr(byteValue)
    end for
    return text
end function
sub Main()
    m.failures = 0
    inputs = BinaryFixtures()
    check_value("AVC sample description in the ISO-BMFF track", "H.264/AVC", DetectCodecFromBytes(inputs[0]))
    check_value("HEVC sample description in the ISO-BMFF track", "H.265/HEVC", DetectCodecFromBytes(inputs[1]))
    check_value("HTML and JSON tokens do not prove AVC", "", DetectCodecFromBytes(inputs[2]))
    check_value("A brand and unstructured FourCC are not a track", "", DetectCodecFromBytes(inputs[3]))
    check_value("A short sample entry does not prove HEVC", "", DetectCodecFromBytes(inputs[4]))
    check_value("A truncated movie box does not prove AVC", "", DetectCodecFromBytes(inputs[5]))
    p = program_table()
    p.Append(video_map())
    p.Push(71)
    p[205] = 27
    check_value("Aligned TS with AVC PMT stays recognized", "H.264/AVC", DetectCodecFromBytes(p))
    p[205] = 36
    check_value("Aligned TS with HEVC PMT stays recognized", "H.265/HEVC", DetectCodecFromBytes(p))
    p[205] = 15
    check_value("Aligned TS audio-only PMT stays unknown", "", DetectCodecFromBytes(p))
    if inputs.Count() > 6
        check_value("FFmpeg fast-start MP4 declares AVC structurally", "H.264/AVC", DetectCodecFromBytes(inputs[6]))
    end if
    print "FAILURES="; m.failures
end sub
