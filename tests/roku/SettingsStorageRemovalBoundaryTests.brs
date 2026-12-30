function FixtureUnavailableRead(key as String) as Dynamic
    if key = "watchProgress" then return invalid
    return m.keys[key]
end function
sub Main()
    m.failures = 0
    ResetRegistryFixture("", true)
    m.fixture.keys.historyScopedV1 = "[{""_historyScope"":""account-a"",""_homeContinueScope"":""account-b""}]"
    original = m.fixture.keys.historyScopedV1
    ClearLocalHistory()
    check_value("Conflicting history context cannot be deleted by either context", true, m.top.action="" and m.fixture.writes=0 and m.fixture.keys.historyScopedV1=original)

    ResetRegistryFixture("", true)
    oversized = "[]"
    for index = 1 to 8192
        oversized += " "
    end for
    m.fixture.keys.watchProgress = oversized
    ClearLocalHistory()
    check_value("Oversize progress collection blocks partial deletion", true, m.top.action="" and m.fixture.writes=0 and m.fixture.keys.watchProgress=oversized)

    ResetRegistryFixture("", true)
    m.fixture.keys.favoritesScopedV1 = "[{""scope"":""account-a"",""items"":[]},{""scope"":""account-b"",""items"":{} }]"
    original = m.fixture.keys.favoritesScopedV1
    ClearLocalFavorites()
    check_value("Invalid foreign favorites group cannot be rewritten", true, m.top.action="" and m.fixture.writes=0 and m.fixture.keys.favoritesScopedV1=original)

    ResetRegistryFixture("", true)
    m.fixture.keys.favoritesScopedV1 = "[{""scope"":""account-a"",""items"":[]},{""scope"":""account-a"",""items"":[]}]"
    original = m.fixture.keys.favoritesScopedV1
    ClearLocalFavorites()
    check_value("Duplicate scope groups cannot be silently deleted", true, m.top.action="" and m.fixture.writes=0 and m.fixture.keys.favoritesScopedV1=original)

    ResetRegistryFixture("", true)
    m.fixture.Read = FixtureUnavailableRead
    ClearLocalHistory()
    check_value("Read failure prevents any collection mutation", true, m.top.action="" and m.fixture.writes=0)
    print "FAILURES="; m.failures
end sub
