function SafeStr(value as Dynamic) as String
    if type(value) = "String" then return value
    return ""
end function
function Hardware_CodecFromMetadata(value as Object) as String
    return "H.264/AVC"
end function
function VodDurationOf(movie as Object, episode as Object) as Integer
    return 0
end function
function VodFirstStr(movie as Object, group as Object, episode as Object, keys as Object) as String
    return ""
end function
function VodTrackHeight(movie as Object, group as Object, quality as String) as Integer
    return 0
end function
function VodTrackBitrate(movie as Object) as Integer
    return 0
end function
function VodTrackNumber(movie as Object, keys as Object) as Integer
    return 0
end function
sub Main()
    m.failures = 0
    malformed = ExtractVodLicense({episodeList: "not-an-array"})
    check_value("Invalid episodes collection is terminal", true, malformed = invalid)
    rejected = ExtractVodLicense({episodeList: [invalid, {}]})
    check_value("First episode remains authoritative", true, rejected = invalid)
    movie = {contentId: "synthetic", licenseList: [{license: "synthetic"}]}
    group = {movieList: [false, {contentId: "ignored", licenseList: false}, movie]}
    episode = {totalMovieList: [invalid, group], subtitleList: [{file: "invalid"}, invalid]}
    selected = ExtractVodLicense({episodeList: [episode]})
    check_value("Valid first licence survives malformed sibling entries", "synthetic", selected.variants[0].mediaCode)
    check_value("Malformed optional subtitles are ignored", 0, selected.subs.Count())
    unordered = {contentId: "other", licenseList: [invalid, {license: "synthetic"}]}
    noFirst = ExtractVodLicense({episodeList: [{totalMovieList: [{movieList: [unordered]}]}]})
    check_value("Invalid first licence does not promote a later record", true, noFirst = invalid)
    print "FAILURES="; m.failures
end sub
