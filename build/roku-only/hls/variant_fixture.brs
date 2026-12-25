function playlist_entry(codec as String, height as Integer, ref as String, suffix = "" as String) as String
    return "#EXT-X-STREAM-INF:BANDWIDTH=2000000,RESOLUTION=1920x" + height.ToStr() + ",CODECS=" + Chr(34) + codec + Chr(34) + suffix + Chr(10) + ref + Chr(10)
end function
sub Main()
    m.failures = 0
    base = "#EXTM3U" + Chr(10)
    origin = "https://origin.invalid/path/master.m3u8?master=test"
    hevc = playlist_entry("hvc1.1.6,mp4a.40.2", 2160, "h/hi.m3u8")
    avc = playlist_entry("avc1.640028,mp4a.40.2", 1080, "a/full.m3u8?child=test")
    low = playlist_entry("avc3.4d401f,mp4a.40.2", 720, "../low.m3u8")
    mixed = base + hevc + avc + low
    media = base + "#EXT-X-TARGETDURATION:2" + Chr(10) + "#EXTINF:2," + Chr(10) + "segment-hev1.ts" + Chr(10)
    express = {avc:true, hevc:false}
    check_value("mixed master retains both codecs", "Variantes mixtas", HlsCatalogLabel(HlsParseVariants(mixed)))
    check_value("master retains three variant URIs", 3, HlsParseVariants(mixed).variants.Count())
    check_value("HEVC first and 4K preference still picks AVC", "https://origin.invalid/path/a/full.m3u8?child=test", HlsSelectVariant(mixed, origin, express, 2160).url)
    check_value("quality preference chooses eligible 720p", "https://origin.invalid/low.m3u8", HlsSelectVariant(mixed, origin, express, 720).url)
    check_value("compatible hardware may choose HEVC", "H.265/HEVC", HlsSelectVariant(mixed, origin, {avc:true,hevc:true}, 2160).codec)
    check_value("declared unsupported AVC container excludes AVC", "incompatible", HlsSelectVariant(mixed, origin, {avc:true,avcHls:false,hevc:false}, 1080).status)
    check_value("only explicit incompatible variants reject", "incompatible", HlsSelectVariant(base + hevc, origin, express, 720).status)
    check_value("unknown codec prevents unsupported conclusion", "unverified", HlsSelectVariant(base + hevc + playlist_entry("private-codec",720,"u.m3u8"), origin, express, 720).status)
    check_value("unknown hardware remains unknown", "unverified", HlsSelectVariant(base + hevc, origin, {}, 720).status)
    check_value("AVC text in URI and comments is not CODECS", "H.265/HEVC", HlsCatalogLabel(HlsParseVariants(base + "# avc1" + Chr(10) + playlist_entry("hev1.1", 720, "avc1.m3u8"))))
    check_value("audio group defers without losing rendition", "deferred", HlsSelectVariant(base + hevc + playlist_entry("avc1.4d",720,"a.m3u8",",AUDIO="+Chr(34)+"stereo"+Chr(34)), origin, express, 720).status)
    check_value("subtitles group retains master", origin, HlsSelectVariant(base + playlist_entry("avc1.4d",720,"a.m3u8",",SUBTITLES="+Chr(34)+"subs"+Chr(34)), origin, express, 720).url)
    check_value("media playlist unchanged", origin, HlsSelectVariant(media, origin, express, 720).url)
    check_value("media segment name cannot label codec", "", HlsCatalogLabel(HlsParseVariants(media)))
    check_value("relative URI does not inherit parent query", "https://origin.invalid/path/v.m3u8", HlsVariantUrl(origin, "v.m3u8"))
    check_value("relative URI keeps child query", "https://origin.invalid/path/v.m3u8?k=v", HlsVariantUrl(origin, "v.m3u8?k=v"))
    check_value("cross-authority URI must not be rewritten", "", HlsVariantUrl(origin, "https://other.invalid/x.m3u8"))
    check_value("network-path reference not accepted", "", HlsVariantUrl(origin, "//other.invalid/x.m3u8"))
    check_value("encoded dot path not accepted", "", HlsVariantUrl(origin, "%2e%2e/x.m3u8"))
    check_value("missing child URI is not a usable master", "invalid", HlsParseVariants(base + "#EXT-X-STREAM-INF:BANDWIDTH=1000000").kind)
    print "FAILURES="; m.failures
end sub
