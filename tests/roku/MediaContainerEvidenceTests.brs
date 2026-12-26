sub Main()
    m.failures = 0
    check_value("MPEG-2 transport stream is not evidence of the MPEG-2 video codec", "", Hardware_CodecFromMetadata({videoFormat:"MPEG-2 TS"}))
    check_value("Compact transport container cannot become codec", "", Hardware_CodecFromMetadata({videoFormat:"mpeg2ts"}))
    check_value("Segmented HLS is not codec evidence", "", Hardware_CodecFromMetadata({videoFormat:"m3u8"}))
    check_value("Progressive MP4 is not codec evidence", "", Hardware_CodecFromMetadata({videoFormat:"mp4"}))
    check_value("Fragmented MP4 is not codec evidence", "", Hardware_CodecFromMetadata({videoFormat:"fmp4"}))
    check_value("Explicit VP9 remains distinct from MP4 container", "VP9", Hardware_CodecFromMetadata({videoFormat:"mp4",encodeFormat:"vp9"}))
    check_value("Explicit MPEG-2 codec remains distinct from TS container", "MPEG-2", Hardware_CodecFromMetadata({videoFormat:"mpeg2-ts",encodeFormat:"mpeg2"}))
    check_value("Explicit AVC remains authoritative for HLS", "H.264/AVC", Hardware_CodecFromMetadata({videoFormat:"hls",encodeFormat:"avc1"}))
    print "FAILURES=";m.failures
end sub
