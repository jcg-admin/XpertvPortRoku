function LiveProviderId() as String
    return "current"
end function
function GetCatId(item as Object) as Integer
    return item.id
end function
function LiveStableId(item as Object) as String
    return item.id
end function
function IsLocked(item as Object) as Boolean
    return item.locked = true
end function
sub Fixture(label as String, provider as String, locked as Boolean, expected as Integer)
    m.categories = [{id:1, name:"News"}]
    m.catIdx = 0
    m.items = [{id:"first", channelCode:"first-code", locked:false}, {id:"persisted", channelCode:"persisted-code", locked:locked}]
    m.startupRecord = {provider:provider,categoryId:"1",channelId:"persisted"}
    check_value(label, expected, FindStartupChannel())
end sub
sub Main()
    m.failures = 0
    Fixture("foreign provider with same category", "other", false, 0)
    Fixture("current provider recovery", "current", false, 1)
    Fixture("legacy record without provider marker", "", false, 1)
    Fixture("locked recovered channel", "current", true, 0)
    print "FAILURES=";m.failures
end sub
