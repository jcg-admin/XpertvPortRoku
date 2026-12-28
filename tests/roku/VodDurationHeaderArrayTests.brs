function FixtureStart(path as String) as Boolean
    return true
end function
function FixtureCount() as Integer
    return 1000
end function
function FixtureStatus() as Integer
    return 206
end function
function FixtureMap() as Object
    lastValues = {}
    for each row in m.fields
        for each key in row
            lastValues[LCase(key)] = row[key]
        end for
    end for
    return lastValues
end function
function FixtureArray() as Object
    return m.fields
end function
function FixtureWait() as Object
    return m.reply
end function
function SafeStr(value as Dynamic) as String
    if value = invalid then return ""
    return value.ToStr()
end function
sub FixtureCancel()
end sub
sub CompareHeaders(label as String, fields as Object, expected as Boolean)
    m.reply = {fields:fields, GetResponseCode:FixtureStatus, GetResponseHeaders:FixtureMap, GetResponseHeadersArray:FixtureArray}
    result = ReadVodRange({AsyncGetToFile:FixtureStart, AsyncCancel:FixtureCancel}, {}, "fixture", 0&, 999&)
    check_value(label, expected, result <> invalid)
end sub
sub Main()
    m.failures = 0
    m.top = {cancelled:false}
    valid = {"content-range":"bytes 0-999/1000"}
    CompareHeaders("Collapsed contradictory Content-Range cannot provide duration", [{"Content-Range":"bytes 0-999/1001"}, valid], false)
    CompareHeaders("Collapsed contradictory entity tags cannot provide duration", [valid, {"ETag":"phase-a"}, {"etag":"phase-b"}], false)
    CompareHeaders("Equivalent duplicate ranges remain usable", [valid, {"Content-Range":"BYTES 0-999/1000 " }], true)
    CompareHeaders("Equivalent entity tags remain usable", [valid, {"ETag":"phase-a"}, {"etag":"phase-a"}], true)
    CompareHeaders("A normal single range remains usable", [valid], true)
    print "FAILURES="; m.failures
end sub
