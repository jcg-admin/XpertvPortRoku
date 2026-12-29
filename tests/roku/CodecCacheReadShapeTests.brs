function SafeStr(value as Dynamic) as String
    if value = invalid then return ""
    return value.ToStr()
end function
function FixtureSeed(uri as String) as String
    m.seedUri = uri
    return "{""4"":[""alpha""],""6"":[""beta""]}"
end function
function FixtureRegistry() as Object
    return m.registry
end function
function MapExists(key as String) as Boolean
    return key = "map"
end function
function ReadMap(key as String) as String
    return m.raw
end function
function FixtureScopeHasField(key as String) as Boolean
    return key = "xprEmbeddedLibrary"
end function
sub Main()
    m.failures = 0
    m.registry = {raw:"{""items"":{""alpha"":""6"",""gamma"":""A""}}", Exists:MapExists, Read:ReadMap}
    cache = CodecCache_Load()
    check_value("Valid registry keeps established precedence over bundled seed", "H.265/HEVC", cache.alpha)
    check_value("Valid registry can add a known codec", "AV1", cache.gamma)
    m.registry.raw = "{""items"":[{""key"":""value""}]}"
    cache = CodecCache_Load()
    check_value("Invalid array-shaped map does not discard bundled AVC", "H.264/AVC", cache.alpha)
    check_value("Malformed map leaves exactly the bundled entries", 2, cache.Count())
    m.global = {xprEmbeddedLibrary:true, HasField:FixtureScopeHasField}
    cache = CodecCache_Load()
    check_value("Library codec seed is loaded from its own namespace", "libpkg:/rsc/vod_codecs.json", m.seedUri)
    print "FAILURES=";m.failures
end sub
