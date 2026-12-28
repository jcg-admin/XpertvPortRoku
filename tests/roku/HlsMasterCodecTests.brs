function FixtureBody() as String
    return m.body
end function

function SafeStr(value as Dynamic) as String
    if value = invalid then return ""
    return value.ToStr()
end function

function StreamInfo(codecs as String, uri as String) as String
    return "#EXT-X-STREAM-INF:BANDWIDTH=1200000,CODECS=" + Chr(34) + codecs + Chr(34) + Chr(10) + uri + Chr(10)
end function

sub CheckCodec(name as String, body as String, expected as String)
    m.body = body
    actual = ProbeHlsManifest("https://fixture.invalid/master", {})
    if actual = expected
        print "PASS " + name
    else
        print "FAIL " + name + ": " + actual
    end if
end sub

sub Main()
    lf = Chr(10)
    master = "#EXTM3U" + lf
    avc = StreamInfo("avc1.64001f,mp4a.40.2", "avc.m3u8")
    avc3 = StreamInfo("avc3.64001f", "other.m3u8")
    hevc = StreamInfo("hvc1.1.6.L93.B0,mp4a.40.2", "hevc.m3u8")
    hev1 = StreamInfo("hev1.1.6.L93.B0", "/next.m3u8")
    CheckCodec("Uniform AVC", master + avc + avc3, "H.264/AVC")
    CheckCodec("Uniform HEVC", master + hevc + hev1, "H.265/HEVC")
    CheckCodec("Mixed AVC and HEVC", master + avc + hevc, "")
    CheckCodec("Unknown alternate does not establish uniformity", master + avc + StreamInfo("vp09.00.51", "alt.m3u8"), "")
    CheckCodec("URI token is not a codec", master + "#EXT-X-STREAM-INF:BANDWIDTH=1" + lf + "avc1.m3u8" + lf, "")
    CheckCodec("HTML text is not a master", "<html>avc1</html>", "")
    CheckCodec("I-frame codec is not a normal variant", master + "#EXT-X-I-FRAME-STREAM-INF:CODECS=" + Chr(34) + "avc1" + Chr(34) + lf, "")
    CheckCodec("Descriptor without a URI is not evidence", master + StreamInfo("avc1", ""), "")
    CheckCodec("Other attributes are not CODECS", master + "#EXT-X-STREAM-INF:BANDWIDTH=1,NAME=" + Chr(34) + "avc1" + Chr(34) + lf + "variant.m3u8" + lf, "")
end sub
