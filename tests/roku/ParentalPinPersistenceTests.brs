function v4a09() as Object
    return m.registry
end function
function v4a08(message as String) as String
    return "synthetic:" + message
end function
function RandomFixtureId() as String
    return "generated-salt"
end function
function FixtureDevice() as Object
    return {GetRandomUUID:RandomFixtureId}
end function
function RegExists(key as String) as Boolean
    return m.data.DoesExist(key)
end function
function RegRead(key as String) as String
    return m.data[key]
end function
function RegWrite(key as String, value as String) as Boolean
    if key = m.failWriteAlways then return false
    if key = m.failWrite
        m.failWrite = ""
        return false
    end if
    m.data[key] = value
    return true
end function
function RegDelete(key as String) as Boolean
    if key = m.failDelete
        m.failDelete = ""
        return false
    end if
    m.data.Delete(key)
    return true
end function
function RegFlush() as Boolean
    m.flushes++
    if m.failFlush
        m.failFlush = false
        return false
    end if
    return true
end function
sub RegistryFixture(fresh as Boolean)
    m.parentalStorageUnavailable = false
    data = {}
    if not fresh then data = {pin_salt:"previous-salt",pin_hash:"previous-hash",pin_version:"1",adult_pin:"1111"}
    m.registry = {data:data,failWrite:"",failWriteAlways:"",failDelete:"",failFlush:false,flushes:0,
        Read:RegRead,Write:RegWrite,Exists:RegExists,Delete:RegDelete,Flush:RegFlush}
end sub
function PreviousPinIntact() as Boolean
    values = m.registry.data
    return values.pin_salt = "previous-salt" and values.pin_hash = "previous-hash" and values.pin_version = "1" and values.adult_pin = "1111"
end function
sub Main()
    m.failures = 0
    RegistryFixture(false)
    m.registry.failWrite = "pin_hash"
    check_value("Failed hash write cannot report a saved PIN", false, v4a11("2468"))
    check_value("Failed write restores existing PIN fields", true, PreviousPinIntact())
    RegistryFixture(false)
    m.registry.failFlush = true
    check_value("Failed flush cannot report a saved PIN", false, v4a11("2468"))
    check_value("Failed flush restores previous PIN and legacy value", true, PreviousPinIntact())
    RegistryFixture(false)
    m.registry.failDelete = "adult_pin"
    check_value("Failed plaintext retirement cannot report migrated PIN", false, v4a11("2468"))
    check_value("Failed plaintext retirement preserves previous state", true, PreviousPinIntact())
    RegistryFixture(true)
    m.registry.failWrite = "pin_hash"
    check_value("Failed first PIN write cannot report success", false, v4a11("2468"))
    check_value("Failed first PIN write leaves no partial credential", 0, m.registry.data.Count())
    RegistryFixture(false)
    m.registry.failWriteAlways = "pin_hash"
    check_value("Repeated registry rejection stays unsuccessful", false, v4a11("2468"))
    check_value("Partial rollback is never flushed", 0, m.registry.flushes)
    RegistryFixture(false)
    check_value("Successful migration persists the new PIN", true, v4a11("2468"))
    check_value("Successful migration retires the plaintext PIN", false, m.registry.Exists("adult_pin"))
    check_value("Successful migration writes the complete new version", true, m.registry.data.Count() = 3 and m.registry.data.pin_version = "2")
    print "FAILURES="; m.failures
end sub
