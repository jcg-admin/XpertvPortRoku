sub Main()
    m.failures = 0
    check_value("A transport container in the encoding field is not a codec", "", Hardware_CodecFromMetadata({encodeFormat:"mpeg2-ts"}))
    check_value("A container in the encoding field cannot obscure explicit AVC", "H.264/AVC", Hardware_CodecFromMetadata({encodeFormat:"MPEG-2 Transport Stream",videoCodec:"avc1"}))
    check_value("Explicit MPEG-2 encoding remains valid evidence", "MPEG-2", Hardware_CodecFromMetadata({encodeFormat:"mpeg2"}))
    check_value("Unknown encoding does not infer a codec from fragmented MP4", "", Hardware_CodecFromMetadata({encodeFormat:"unknown",videoFormat:"fmp4"}))
    print "FAILURES=";m.failures
end sub
