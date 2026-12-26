function RegistryExists(key as String) as Boolean
    return key = "map"
end function
function RegistryRead(key as String) as String
    return m.raw
end function
sub RegistryWrite(key as String, value as String)
    m.writes = m.writes + 1
    m.raw = value
end sub
sub RegistryFlush()
    m.flushes = m.flushes + 1
end sub
function FixtureRegistry() as Object
    return m.registry
end function
sub Main()
    m.failures = 0
    m.registry = {raw: "{""order"":""broken"",""items"":{""first"":""4"",""second"":""6""}}", writes:0, flushes:0, Exists:RegistryExists, Read:RegistryRead, Write:RegistryWrite, Flush:RegistryFlush}
    CodecCache_Save("first", "H.264/AVC")
    persisted = ParseJSON(m.registry.raw)
    check_value("Same codec observation persists an order repair", true, m.registry.writes = 1 and m.registry.flushes = 1)
    check_value("Repair retains all mappings and rebuilds a valid order", true, Type(persisted.order) = "roArray" and persisted.items.first = "4" and persisted.items.second = "6")
    m.registry.raw = "{""order"":[""first"",""second""],""items"":{""first"":""4"",""second"":""6""}}"
    m.registry.writes = 0
    m.registry.flushes = 0
    CodecCache_Save("first", "H.264/AVC")
    check_value("Same observation with a valid order remains a no-op", true, m.registry.writes = 0 and m.registry.flushes = 0)
    print "FAILURES=";m.failures
end sub
