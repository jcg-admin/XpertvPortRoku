function SafeStr(value as Dynamic) as String
    if value = invalid then return ""
    return value.ToStr()
end function
function v4a28(template as String, values as Object) as String
    return template
end function
function ProbeStreamHeaders(k as Object, auth as String, license as String) as Object
    return {fixtureAuthorization:auth}
end function
function ProbeHlsManifest(url as String, headers as Object) as String
    m.calls.Push({kind:"hls", url:url, context:headers.fixtureAuthorization})
    return ""
end function
function ProbeSupportsRange(url as String, headers as Object) as Boolean
    m.calls.Push({kind:"range", url:url, context:headers.fixtureAuthorization})
    return false
end function
function FetchByteRange(url as String, headers as Object, startByte as Integer, endByte as Integer) as Dynamic
    return invalid
end function
function BmffRangeEvidence(bytes as Object) as Object
    return {codec:""}
end function
sub Main()
    m.failures = 0
    m.calls = []
    cdns = [{host:"fixture", auth:"one"}]
    suffix = "?fixture=http://fixture.invalid/segment_media.ts#local"
    ProbeVariantBytes({vodUrl:"https://fixture.invalid/video_media.ts" + suffix}, cdns, "test", "", "mp4")
    check_value("Progressive alternative leaves authorization suffix unchanged", true, m.calls.Count() = 2 and m.calls[0].url = "https://fixture.invalid/video_media.mp4" + suffix and m.calls[1].url = "https://fixture.invalid/video_media.ts" + suffix)
    m.calls = []
    manifest = "https://fixture.invalid/master.m3u8#fixture_media.ts"
    ProbeVariantBytes({vodUrl:manifest}, cdns, "test", "", "mp4")
    check_value("HLS with fragment uses one HLS probe without rewriting its suffix", true, m.calls.Count() = 1 and m.calls[0].url = manifest and m.calls[0].kind = "hls")
    m.calls = []
    cdns.Push({host:"fixture", auth:"two"})
    ProbeVariantBytes({vodUrl:"https://fixture.invalid/same.ts"}, cdns, "test", "", "ts")
    check_value("Equal URLs preserve separately authorized probe entries", true, m.calls.Count() = 2 and m.calls[0].context = "one" and m.calls[1].context = "two")
    print "FAILURES="; m.failures
end sub
