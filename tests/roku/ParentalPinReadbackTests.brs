function RegDiscardHash(key as String, value as String) as Boolean
    if key = "pin_hash" then return true
    m.data[key] = value
    return true
end function
function RegDiscardDelete(key as String) as Boolean
    return true
end function
function RegCorruptFirstFlush() as Boolean
    m.flushes++
    if m.flushes = 1 then m.data.pin_hash = "unexpected"
    return true
end function
sub Main()
    m.failures = 0
    RegistryFixture(false)
    check_value("Nondecimal PIN rejected without changes", false, v4a11("AB12"))
    check_value("Invalid PIN retains original fields", true, PreviousPinIntact())

    RegistryFixture(false)
    m.registry.Write = RegDiscardHash
    check_value("Write acknowledgement without hash readback rejected", false, v4a11("2468"))
    check_value("Unconfirmed replacement leaves original PIN", true, PreviousPinIntact())

    RegistryFixture(false)
    m.registry.Delete = RegDiscardDelete
    check_value("Plaintext still present prevents migration confirmation", false, v4a11("2468"))
    check_value("Unconfirmed plaintext retirement restores previous fields", true, PreviousPinIntact())

    RegistryFixture(false)
    m.registry.Flush = RegCorruptFirstFlush
    check_value("Readback after successful flush remains mandatory", false, v4a11("2468"))
    check_value("Postflush discrepancy restores previous fields", true, PreviousPinIntact())

    RegistryFixture(false)
    m.registry.failWriteAlways = "pin_hash"
    outcome = v4a11("2468")
    check_value("Uncertain rollback marks parental storage unavailable", true, outcome = false and m.parentalStorageUnavailable = true)
    m.registry.failWriteAlways = ""
    check_value("Uncertain storage denies another PIN write", false, v4a11("2468"))
    print "FAILURES="; m.failures
end sub
