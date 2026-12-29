sub Main()
    m.failures = 0
    check_value("Conflicting explicit codec aliases remain unknown", "", Hardware_CodecFromMetadata({encodeFormat:"hevc", video_codec:"h264"}))
    check_value("Conflicting nested rendition evidence remains unknown", "", Hardware_CodecFromMetadata({videoCodec:"h264", videoInfo:{codec:"hevc"}}))
    check_value("Conflicting siblings within one rendition remain unknown", "", Hardware_CodecFromMetadata({videoInfo:{codec:"hevc"}, selectedTrack:{vCodec:"avc"}}))
    check_value("Later codec identity cannot erase a mixed-family declaration", "", Hardware_CodecFromMetadata({encodeFormat:"avc1.640028,hvc1.1.6.L93.B0",videoCodec:"h264"}))
    check_value("Conflicting family in a nested mixed list cannot certify the parent", "", Hardware_CodecFromMetadata({videoCodec:"hevc",technicalInfo:{codec:"mp4a.40.2,avc1.640028,hev1.1.6.L93.B0"}}))
    check_value("Container plus consistent nested AVC remains AVC", "H.264/AVC", Hardware_CodecFromMetadata({videoFormat:"mpeg2-ts",videoInfo:{videoCodec:"avc1"},selectedTrack:{encodeFormat:"h264"}}))
    check_value("Audio and a consistent video sample entry retain AVC", "H.264/AVC", Hardware_CodecFromMetadata({encodeFormat:"avc1.640028,mp4a.40.2",vCodec:"h264"}))
    check_value("A malformed alias does not erase a supported declaration", "H.265/HEVC", Hardware_CodecFromMetadata({videoCodec:{unknown:"h264"},videoInfo:{codec:"hevc"}}))
    media = Hardware_DescribeDeclaredMedia({videoFormat:"mp4", codec:"hevc", videoTrack:{videoCodec:"h264"}},{hevc:false,avc:true})
    check_value("Ambiguous rendition retains container without inheriting decoder denial", true, media.container = "mp4" and media.codec = "" and media.codecCapability = invalid)
    nested = {codec:"h264"}
    for index = 1 to 34
        nested = {videoInfo:nested}
    end for
    check_value("Oversized nested evidence cannot certify from partial data", "", Hardware_CodecFromMetadata({codec:"avc", videoInfo:nested}))
    check_value("A bounded nested declaration remains eligible", "H.264/AVC", Hardware_CodecFromMetadata({videoInfo:{technicalInfo:{codec:"h264"}}}))
    print "FAILURES=";m.failures
end sub
