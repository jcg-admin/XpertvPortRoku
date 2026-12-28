function FixtureReadable() as Boolean
    return true
end function
function FixtureReceive(bytes as Dynamic, offset as Integer, amount as Integer) as Integer
    return 1
end function
function FixtureSend(bytes as Object, offset as Integer, amount as Integer) as Integer
    m.total = bytes.Count()
    if offset <> m.sent then m.badOffset = true
    if offset = 0
        m.sent = 9
        return 9
    end if
    if m.breakAfterFirst then return 0
    m.sent = m.sent + amount
    return amount
end function
sub FixtureClose()
    m.closed = true
end sub
function FixtureClient(interrupt as Boolean) as Object
    return {IsReadable:FixtureReadable, Receive:FixtureReceive, Send:FixtureSend, Close:FixtureClose,
        breakAfterFirst:interrupt, closed:false, sent:0, total:0, badOffset:false}
end function
function AccumulateAndBuild() as String
    return "#EXTM3U" + Chr(10) + "#EXTINF:6," + Chr(10) + "https://fixture.invalid/segment.ts" + Chr(10)
end function
sub Main()
    m.failures = 0
    m.top = {error:""}
    m.hits = 0
    m.hasServedMedia = false
    shortWrite = FixtureClient(true)
    ServeOne(shortWrite)
    check_value("Interrupted first write does not publish warm media", false, m.hasServedMedia)
    check_value("Interrupted first write closes without posting another error", true, shortWrite.closed and m.top.error = "" and shortWrite.sent < shortWrite.total)
    complete = FixtureClient(false)
    ServeOne(complete)
    check_value("Complete multi-write response publishes warm media once", true, m.hasServedMedia and complete.closed and complete.sent = complete.total and not complete.badOffset)
    failedRefresh = FixtureClient(true)
    ServeOne(failedRefresh)
    check_value("A later failed write does not erase prior complete delivery", true, failedRefresh.closed and m.hasServedMedia)
    print "FAILURES=";m.failures
end sub
function FixtureByteBuffer() as Object
    return {FromAsciiString:FixtureEncode, Count:FixtureSize}
end function
sub FixtureEncode(value as String)
    m.size = Len(value)
end sub
function FixtureSize() as Integer
    return m.size
end function
