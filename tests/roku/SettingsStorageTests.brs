sub Main()
    m.failures = 0

    ResetRegistryFixture("history", true)
    ClearLocalHistory()
    reg = m.fixture
    check_value("partial history deletion is not reported as complete", "", m.top.action)
    check_value("failed history key remains", true, reg.keys.DoesExist("history"))
    check_value("other history keys still attempted", false, reg.keys.DoesExist("lastSearch"))
    check_value("history clear preserves favorites", true, reg.keys.DoesExist("favorites"))

    ResetRegistryFixture("favorites", true)
    ClearLocalFavorites()
    check_value("failed favorites deletion is not reported as complete", "", m.top.action)

    ResetRegistryFixture("", true)
    ClearLocalFavorites()
    check_value("successful favorites deletion emits result", "favoritesCleared", m.top.action)
    check_value("favorites clear does not remove history", true, m.fixture.keys.DoesExist("history"))
    check_value("explicit favorites clear removes scoped favorites", false, m.fixture.keys.DoesExist("favoritesScopedV1"))

    ResetRegistryFixture("", false)
    ClearLocalHistory()
    check_value("failed flush is not reported as complete", "", m.top.action)
    print "FAILURES="; m.failures
end sub

sub ResetRegistryFixture(failedKey as String, flushSucceeds as Boolean)
    m.top = {action: ""}
    m.status = {}
    m.fixture = {
        keys: {history: true, lastSearch: true, favorites: true, favoritesScopedV1: true}
        failedKey: failedKey
        flushSucceeds: flushSucceeds
        Exists: FixtureExists
        Delete: FixtureDelete
        Flush: FixtureFlush
    }
end sub

function FixtureRegistry() as Object
    return m.fixture
end function

function FixtureExists(key as String) as Boolean
    return m.keys.DoesExist(key)
end function

function FixtureDelete(key as String) as Boolean
    if key = m.failedKey then return false
    return m.keys.Delete(key)
end function

function FixtureFlush() as Boolean
    return m.flushSucceeds
end function
