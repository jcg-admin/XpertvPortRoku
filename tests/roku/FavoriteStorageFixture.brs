function FixtureExists(key as String) as Boolean
    return key = "favorites"
end function
function FixtureRead(key as String) as String
    return m.raw
end function
function FixtureRegistry() as Object
    return m.favoriteFixtureRegistry
end function
sub Main()
    m.failures = 0
    m.favoriteFixtureRegistry = {Exists:FixtureExists, Read:FixtureRead}
    m.favoriteFixtureRegistry.raw = FormatJson([{channelCode:"good", name:"Valid"}, {channelCode:"good", name:"Duplicate"}])
    FavLoad()
    check_value("Valid duplicate favorites still restore once", true, m.favList.Count() = 1 and m.favList[0].name = "Valid")
    m.favoriteFixtureRegistry.raw = FormatJson([{channelCode:"channel", name:"First"}, {channelCode:"CHANNEL", name:"Second"}])
    FavLoad()
    check_value("Case-distinct channel identities restore as separate favorites", true, m.favList.Count() = 2 and m.favs["channel"].name = "First" and m.favs["CHANNEL"].name = "Second")
    print "FAILURES="; m.failures
end sub
