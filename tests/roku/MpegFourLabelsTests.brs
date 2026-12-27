sub Main()
    m.failures = 0
    check_value("MPEG-4 Part 10 is AVC", "H.264/AVC", Hardware_CodecFromMetadata({videoCodec:"MPEG-4 Part 10"}))
    check_value("MPEG4 Part 10 alias without separator", "H.264/AVC", Hardware_CodecFromMetadata({videoCodec:"MPEG4 Part 10"}))
    check_value("MPEG-4 Part 2 remains distinct", "MPEG-4 Part 2", Hardware_CodecFromMetadata({videoCodec:"MPEG-4 Part 2"}))
    check_value("Unrecognized part remains unknown", "", Hardware_CodecFromMetadata({videoCodec:"MPEG-4 Part 100"}))
    check_value("HEVC sample entry remains HEVC", "H.265/HEVC", Hardware_CodecFromMetadata({videoCodec:"hvc1.1.6.L93.B0"}))
    print "FAILURES="; m.failures
end sub
