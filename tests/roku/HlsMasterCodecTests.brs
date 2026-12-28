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
    if TestManifestAttributes()
        q = Chr(34)
        tag = master + "#EXT-X-STREAM-INF:BANDWIDTH=1200000,"
        tail = lf + "variant.m3u8" + lf
        CheckCodec("Conflicting duplicate CODECS is not evidence", tag + "CODECS=" + q + "avc1.64001f" + q + ",CODECS=" + q + "hvc1.1.6.L93.B0" + q + tail, "")
        CheckCodec("An unquoted duplicate CODECS invalidates the declaration", tag + "CODECS=" + q + "avc1.64001f" + q + ",CODECS=hev1" + tail, "")
        CheckCodec("A comma in a quoted rendition group is not an attribute", tag + "AUDIO=" + q + "main,CODECS=preview" + q + ",CODECS=" + q + "avc1.64001f,mp4a.40.2" + q + tail, "H.264/AVC")
    end if
    if TestAvcIdentifiers()
        CheckCodec("An AVC profile with a missing level is not evidence", master + StreamInfo("avc1.6400,mp4a.40.2", "short.m3u8"), "")
        CheckCodec("A nonhex AVC profile does not establish compatible evidence", master + avc + StreamInfo("avc3.64001Z", "invalid.m3u8"), "")
        CheckCodec("Extra components invalidate the AVC profile", master + StreamInfo("avc1.64001f.extra", "extra.m3u8"), "")
        CheckCodec("Uppercase AVC profile hex remains evidence", master + StreamInfo("avc3.64001F", "uppercase.m3u8"), "H.264/AVC")
        CheckCodec("A bare AVC sample entry still identifies the family", master + StreamInfo("avc1", "family.m3u8"), "H.264/AVC")
    end if
    if TestMixedPlaylists()
        CheckCodec("Media payload after a variant invalidates master evidence", master + avc + "#EXTINF:4," + lf + "actual.ts" + lf, "")
        CheckCodec("Media target duration before a variant invalidates master evidence", master + "#EXT-X-TARGETDURATION:4" + lf + hevc, "")
        CheckCodec("Media init map cannot coexist with master codec evidence", master + avc + "#EXT-X-MAP:URI=" + Chr(34) + "init.mp4" + Chr(34) + lf, "")
        CheckCodec("Shared independent segments tag does not invalidate master", master + "#EXT-X-INDEPENDENT-SEGMENTS" + lf + avc + avc3, "H.264/AVC")
    end if
    if TestDeclaredResolution()
        q = Chr(34)
        prefix = "#EXT-X-STREAM-INF:BANDWIDTH=1000000,CODECS=" + q + "avc1.64001f" + q
        suffix = lf + "res.m3u8" + lf
        CheckCodec("Zero height is not usable variant evidence", master + prefix + ",RESOLUTION=1920x0" + suffix, "")
        CheckCodec("Malformed dimensions cannot establish uniform AVC", master + avc + prefix + ",RESOLUTION=1920x1080p" + suffix, "")
        CheckCodec("Conflicting resolution attributes cannot establish AVC", master + prefix + ",RESOLUTION=1920x1080,RESOLUTION=3840x2160" + suffix, "")
        CheckCodec("Declared resolution remains a valid optional attribute", master + prefix + ",RESOLUTION=1920x1080" + suffix + avc, "H.264/AVC")
        CheckCodec("Resolution-like text inside a group is not an attribute", master + prefix + ",AUDIO=" + q + "main,RESOLUTION=bad" + q + suffix, "H.264/AVC")
    end if
    if TestManifestTrace()
        initTag = "#EXT-X-MAP:URI=" + Chr(34) + "fixture-private-init.mp4" + Chr(34) + lf
        m.top = {traceEvidence:true}
        CheckCodec("An init tag does not declare a video codec", master + initTag, "")
        CheckCodec("TS segment names do not classify the manifest codec", master + "#EXTINF:1.0," + lf + "segment.ts" + lf, "")
        CheckCodec("An HTML lookalike does not emit manifest evidence", "<html>" + lf + initTag, "")
        m.top.traceEvidence = false
        CheckCodec("Disabled evidence does not change classification", master + avc, "H.264/AVC")
    end if
end sub
