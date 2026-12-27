sub Main()
    m.failures = 0
    check_value("Mixed AVC and HEVC list has no single codec", "", Hardware_CodecFromMetadata({videoCodec:"avc1.640028,hvc1.1.6.L93.B0"}))
    check_value("Mixed codec result does not depend on ordering", "", Hardware_CodecFromMetadata({videoCodec:"hvc1.1.6.L93.B0,avc1.640028"}))
    check_value("Audio label does not hide AVC", "H.264/AVC", Hardware_CodecFromMetadata({videoCodec:"mp4a.40.2,avc1.640028"}))
    check_value("Multiple sample entries of the same family retain HEVC", "H.265/HEVC", Hardware_CodecFromMetadata({videoCodec:"hvc1.1.6.L93.B0,hev1.1.6.L93.B0"}))
    check_value("Audio-only metadata provides no video codec", "", Hardware_CodecFromMetadata({videoCodec:"mp4a.40.2,ac-3"}))
    print "FAILURES="; m.failures
end sub
