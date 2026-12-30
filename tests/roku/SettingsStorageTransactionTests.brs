sub Main()
    m.failures = 0
    ResetRegistryFixture("watchProgress", true)
    originalHistory = m.fixture.keys.historyScopedV1
    originalProgress = m.fixture.keys.watchProgress
    ClearLocalHistory()
    check_value("second write failure restores both original collections", true, m.fixture.keys.historyScopedV1 = originalHistory and m.fixture.keys.watchProgress = originalProgress and m.top.action = "")

    ResetRegistryFixture("", false)
    originalHistory = m.fixture.keys.historyScopedV1
    originalProgress = m.fixture.keys.watchProgress
    ClearLocalHistory()
    check_value("flush failure restores original visible collections", true, m.fixture.keys.historyScopedV1 = originalHistory and m.fixture.keys.watchProgress = originalProgress and m.top.action = "")

    ResetRegistryFixture("", true)
    m.fixture.Write = FixtureDiscardWrite
    original = m.fixture.keys.favoritesScopedV1
    ClearLocalFavorites()
    check_value("successful write without readback is not confirmation", true, m.fixture.keys.favoritesScopedV1 = original and m.top.action = "")

    ResetRegistryFixture("", true)
    m.fixture.flushSucceeds = false
    original = m.fixture.keys.favoritesScopedV1
    ClearLocalFavorites()
    check_value("single collection flush failure restores original", true, m.fixture.keys.favoritesScopedV1 = original and m.top.action = "")
    ResetRegistryFixture("", false)
    originalHistory = m.fixture.keys.historyScopedV1
    originalProgress = m.fixture.keys.watchProgress
    ClearLocalHistory()
    m.scope = "account-b"
    m.fixture.flushSucceeds = true
    writes = m.fixture.writes
    ClearLocalFavorites()
    check_value("replacement scope cannot consume unconfirmed recovery", true, m.top.action = "" and m.fixture.writes = writes)
    m.scope = "account-a"
    ClearLocalHistory()
    check_value("same context retries after durable rollback", true, m.top.action = "historyCleared" and m.fixture.keys.historyScopedV1 <> originalHistory and m.fixture.keys.watchProgress <> originalProgress)
    print "FAILURES="; m.failures
end sub

function FixtureDiscardWrite(key as String, value as String) as Boolean
    m.writes++
    return true
end function
