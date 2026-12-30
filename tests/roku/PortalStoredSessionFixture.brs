function q9(values as Object, offset as Integer) as String
    return "session"
end function

function FixtureExists(key as String) as Boolean
    return m.hasRecord
end function

function FixtureRead(key as String) as String
    return m.raw
end function

function FixtureRegistry() as Dynamic
    if m.missingRegistry = true then return invalid
    return {hasRecord:true,raw:m.raw,Exists:FixtureExists,Read:FixtureRead}
end function

function v4a21_activeKv() as String
    return "fixture-version"
end function

sub Main()
    m.failures = 0
    if AllocationFailure()
        m.missingRegistry = true
        saved = v4a25()
        check_value("Unavailable registry cannot supply context", true, Type(saved) = "roAssociativeArray" and saved.Count() = 0 and not v4a26())
        print "FAILURES=";m.failures
        return
    end if
    m.raw = "{""userId"":""technical-id"",""kv"":""fixture-version""}"
    check_value("Existing matching technical context is reusable", true, v4a26())
    m.raw = "{""userId"":""technical-id"",""kv"":""other-version""}"
    check_value("Configuration mismatch is not reusable", false, v4a26())
    m.raw = "{""userId"":""   "",""kv"":""fixture-version""}"
    check_value("Blank technical identifier is not reusable", false, v4a26())
    m.raw = "{""userId"":17,""kv"":""fixture-version""}"
    check_value("A numeric identifier cannot stand in for technical activation", false, v4a26())
    m.raw = "[]"
    saved = v4a25()
    check_value("Non-object registry data has no usable stored context", true, Type(saved) = "roAssociativeArray" and saved.Count() = 0)
    m.raw = "{}"
    saved = v4a25()
    check_value("Empty registry object has no usable stored context", true, Type(saved) = "roAssociativeArray" and saved.Count() = 0)
    print "FAILURES=";m.failures
end sub
