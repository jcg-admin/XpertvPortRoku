sub Main()
    m.failures = 0
    known = {avc:true, hevc:false}
    item = Hardware_DescribeDeclaredMedia({videoFormat:"mpeg2-ts"}, known)
    check_value("TS container does not establish protocol or codec", true, item.container = "mpeg-ts" and item.protocol = "" and item.codec = "" and item.codecCapability = invalid)
    item = Hardware_DescribeDeclaredMedia({videoFormat:"hls",encodeFormat:"avc1"}, known)
    check_value("HLS protocol does not establish its underlying container", true, item.container = "" and item.protocol = "hls" and item.codec = "H.264/AVC" and item.codecCapability = true)
    item = Hardware_DescribeDeclaredMedia({videoFormat:"mp4",encodeFormat:"hev1"}, known)
    check_value("A declared MP4 does not override negative codec capability", true, item.container = "mp4" and item.protocol = "" and item.codecCapability = false)
    item = Hardware_DescribeDeclaredMedia({videoFormat:"fmp4",encodeFormat:"avc1"}, invalid)
    check_value("No hardware evidence keeps declared codec capability unknown", true, item.container = "fmp4" and item.protocol = "" and item.codecCapability = invalid)
    item = Hardware_DescribeDeclaredMedia({videoFormat:"unrecognized",encodeFormat:"vp9"}, known)
    check_value("Unknown container and unknown codec capability are independent", true, item.container = "" and item.protocol = "" and item.codec = "VP9" and item.codecCapability = invalid)
    item = Hardware_DescribeDeclaredMedia(invalid, known)
    check_value("Missing declaration leaves all fields unknown", true, item.container = "" and item.protocol = "" and item.codec = "" and item.codecCapability = invalid)
    print "FAILURES=";m.failures
end sub
