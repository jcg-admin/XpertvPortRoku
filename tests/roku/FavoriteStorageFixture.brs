function CurrentWatchScope() as Dynamic
    return "v1:aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa"
end function
function FixtureExists(key as String) as Boolean
    return key = "favoritesScopedV1"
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
    m.favoriteFixtureRegistry.raw = FormatJson([{scope:CurrentWatchScope(),items:[{channelCode:"good", name:"Valid"}, {channelCode:"good", name:"Duplicate"}]}])
    FavLoad()
    check_value("Valid duplicate favorites still restore once", true, m.favList.Count() = 1 and m.favList[0].name = "Valid")
    m.favoriteFixtureRegistry.raw = FormatJson([{scope:CurrentWatchScope(),items:[{channelCode:"channel", name:"First"}, {channelCode:"CHANNEL", name:"Second"}]}])
    FavLoad()
    check_value("Case-distinct channel identities restore as separate favorites", true, m.favList.Count() = 2 and m.favs["channel"].name = "First" and m.favs["CHANNEL"].name = "Second")
    m.favoriteFixtureRegistry.raw = FormatJson([{scope:CurrentWatchScope(),items:[{channelCode:"one"},{channelCode:{broken:"ID"}},{channelCode:["bad"]},{channelCode:"two"}]}])
    FavLoad()
    check_value("Nested identifiers cannot prevent valid favorites from restoring", true, m.favList.Count() = 2 and m.favList[0].channelCode = "one" and m.favList[1].channelCode = "two")
    print "FAILURES="; m.failures
end sub
