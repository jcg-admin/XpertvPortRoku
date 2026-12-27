function HasPreference(key as String) as Boolean
    m.preferenceLookups += 1
    return m.preferences.DoesExist(key)
end function
function ReadPreference(key as String) as String
    m.preferenceLookups += 1
    return m.preferences[key]
end function
sub DeletePreference(key as String)
    m.preferenceWrites += 1
    m.preferences.Delete(key)
end sub
sub WritePreference(key as String, value as String)
    m.preferenceWrites += 1
    m.preferences[key] = value
end sub
sub FlushPreferences()
    m.preferenceWrites += 1
end sub
function FixtureRegistry() as Object
    return m.registry
end function
function FixtureRead(path as String) as String
    m.fileReads.Push(path)
    if path = "pkg:/fixture.dat" then return m.bundled
    if path = "tmp:/fixture.dat" then return "legacy"
    return ""
end function
function v4a19() as String
    return "pkg:/fixture.dat"
end function
function v4a21_parseHex(raw as String) as Dynamic
    if raw = "bundled" then return {kitVersion:1, tag:"current"}
    if raw = "legacy" then return {kitVersion:9, tag:"old"}
    return invalid
end function
function SafeStr(value as Dynamic) as String
    if value = invalid then return ""
    return value
end function
function CoerceInteger(value as Dynamic) as Integer
    return value
end function
sub SetupResource(manualUpdate as Boolean)
    m.preferences = {unrelated:"session-preserved"}
    if manualUpdate
        m.preferences.ota_path = "tmp:/fixture.dat"
        m.preferences.ota_gen = "fixture-generation"
    end if
    m.fileReads = []
    m.registry = {preferences:m.preferences, preferenceLookups:0, preferenceWrites:0,
                  Exists:HasPreference, Read:ReadPreference, Delete:DeletePreference,
                  Write:WritePreference, Flush:FlushPreferences}
    m.kitCache = invalid
    m.kitCacheGen = ""
    m.bundled = "bundled"
end sub
sub Main()
    m.failures = 0
    SetupResource(false)
    resource = v4a21()
    check_value("Clean load uses installed package", "pkg:current", resource._source + ":" + resource.tag)
    check_value("Clean load never consults legacy preferences", 0, m.registry.preferenceLookups)
    SetupResource(true)
    resource = v4a21()
    check_value("Manual update ignores higher-version legacy resource", "pkg:current", resource._source + ":" + resource.tag)
    check_value("Manual update reads only bundled bytes", "pkg:/fixture.dat", m.fileReads.Join(","))
    check_value("Manual update leaves unrelated and legacy preferences untouched", true, m.registry.preferenceWrites = 0 and m.preferences.unrelated = "session-preserved" and m.preferences.ota_path = "tmp:/fixture.dat")
    m.preferences.ota_gen = "changed-generation"
    resource = v4a21()
    check_value("Legacy generation cannot invalidate installed resource cache", "pkg:/fixture.dat", m.fileReads.Join(","))
    SetupResource(true)
    m.bundled = ""
    check_value("Missing bundled resource never falls back to legacy", true, v4a21() = invalid)
    check_value("Missing bundled resource touches no legacy path", "pkg:/fixture.dat", m.fileReads.Join(","))
    check_value("Missing bundled resource leaves registry untouched", 0, m.registry.preferenceWrites)
    print "FAILURES="; m.failures.ToStr()
end sub
