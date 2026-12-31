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
    ResetRegistryFixture("", true)
    m.fixture.keys.watchProgress = "[{""scope"":""account-b""}]"
    m.fixture.Write = FixtureConcurrentProgressWrite
    originalHistory = m.fixture.keys.historyScopedV1
    ClearLocalHistory()
    check_value("Unchanged progress collection updated during removal rejects success", "", m.top.action)
    check_value("Concurrent progress is never overwritten", "[{""scope"":""account-b""},{""scope"":""account-a""}]", m.fixture.keys.watchProgress)
    check_value("Concurrent progress update restores only owned history", originalHistory, m.fixture.keys.historyScopedV1)

    ResetRegistryFixture("", true)
    m.fixture.keys.Delete("watchProgress")
    m.fixture.Write = FixtureConcurrentProgressWrite
    originalHistory = m.fixture.keys.historyScopedV1
    ClearLocalHistory()
    check_value("New progress key during deletion rejects success", "", m.top.action)
    check_value("New progress key is preserved", "[{""scope"":""account-b""},{""scope"":""account-a""}]", m.fixture.keys.watchProgress)
    check_value("Unexpected progress key restores owned history", originalHistory, m.fixture.keys.historyScopedV1)
    ResetRegistryFixture("", false)
    m.fixture.keys.historyScopedV1 = "[{""_historyScope"":""account-b""}]"
    m.fixture.keys.watchProgress = "[{""scope"":""account-b""}]"
    m.fixture.Flush = FixtureCountingFlush
    m.fixture.flushCalls = 0
    ClearLocalHistory()
    check_value("Already empty current history needs no durable mutation",true,m.top.action="historyCleared" and m.fixture.writes=0 and m.fixture.flushCalls=0)
    check_value("Already empty history must not leave phantom recovery",invalid,m.settingsStorageRecovery)
    m.scope="account-b"
    m.fixture.flushSucceeds=true
    m.top.action=""
    ClearLocalHistory()
    check_value("A new scope may clear its actual records after a no-op",true,m.top.action="historyCleared" and m.fixture.keys.historyScopedV1="[]" and m.fixture.keys.watchProgress="[]")
    ResetRegistryFixture("", false)
    m.fixture.keys.favoritesScopedV1 = "[{""scope"":""account-b"",""items"":[]}]"
    m.fixture.Flush=FixtureCountingFlush : m.fixture.flushCalls=0
    ClearLocalFavorites()
    check_value("Already empty favorites do not write or flush",true,m.top.action="favoritesCleared" and m.fixture.writes=0 and m.fixture.flushCalls=0 and m.settingsStorageRecovery=invalid)
    ResetRegistryFixture("", true)
    m.fixture.keys.historyScopedV1 = "[]"
    m.fixture.keys.watchProgress = "[]"
    m.fixture.Flush=FixtureCountingFlush : m.fixture.flushCalls=0
    m.fixture.Exists=FixtureConcurrentNoopExists : m.fixture.historyChecks=0
    ClearLocalHistory()
    check_value("New record during no-op check is preserved and not reported cleared",true,m.top.action="" and m.fixture.writes=0 and m.fixture.flushCalls=0 and m.settingsStorageRecovery=invalid and m.fixture.keys.historyScopedV1="[{""_historyScope"":""account-a""}]")
    print "FAILURES="; m.failures
end sub

function FixtureDiscardWrite(key as String, value as String) as Boolean
    m.writes++
    return true
end function

function FixtureConcurrentProgressWrite(key as String, value as String) as Boolean
    m.writes++
    m.keys[key] = value
    if m.writes = 1 then m.keys.watchProgress = "[{""scope"":""account-b""},{""scope"":""account-a""}]"
    return true
end function

function FixtureCountingFlush() as Boolean
    m.flushCalls++
    return m.flushSucceeds
end function
function FixtureConcurrentNoopExists(key as String) as Boolean
    if key="historyScopedV1"
        m.historyChecks++
        if m.historyChecks=2 then m.keys[key]="[{""_historyScope"":""account-a""}]"
    end if
    return m.keys.DoesExist(key)
end function
