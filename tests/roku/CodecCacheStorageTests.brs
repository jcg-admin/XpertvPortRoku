function RegistryExists(key as String) as Boolean
    return key = "map"
end function
function RegistryRead(key as String) as String
    return m.raw
end function
sub RegistryWrite(key as String, value as String)
    m.written = value
    m.writtenKey = key
end sub
sub RegistryFlush()
end sub
function FixtureRegistry() as Object
    return m.registry
end function
sub Main()
    m.failures = 0
    m.registry = {raw: "{""order"":[""first""],""items"":{""first"":""4""}}", Exists:RegistryExists, Read:RegistryRead, Write:RegistryWrite, Flush:RegistryFlush}
    CodecCache_Save("second", "H.265/HEVC")
    result = ParseJSON(m.registry.written)
    check_value("Valid existing codec remains", "4", result.items.first)
    check_value("Valid new codec retains established map and order", "6:second", result.items.second+":"+result.order[1])
    m.registry.raw = "{""order"":""broken"",""items"":{""first"":""4""}}"
    CodecCache_Save("third", "H.264/AVC")
    result = ParseJSON(m.registry.written)
    check_value("Malformed order cannot poison a later observation", "4:4:third", result.items.first+":"+result.items.third+":"+result.order[1])
    m.registry.raw = "{""order"":[],""items"":[]}"
    CodecCache_Save("fourth", "H.265/HEVC")
    result = ParseJSON(m.registry.written)
    check_value("Malformed items shape is rebuilt", "6:fourth", result.items.fourth+":"+result.order[0])
    if CheckScopedStorage()
        previous = m.registry.raw
        CodecCache_Save("scope-a|title", "H.265/HEVC", true)
        result = ParseJSON(m.registry.written)
        check_value("Scoped save writes separate namespace without adopting old records", true,m.registry.writtenKey = "scoped_map" and result.items["scope-a|title"] = "6" and result.items.Count() = 1)
        check_value("Scoped save preserves legacy map", previous, m.registry.raw)
    end if
    print "FAILURES=";m.failures
end sub
