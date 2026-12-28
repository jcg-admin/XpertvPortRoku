function NewHttpReq(url as String, headers as Object) as Object
    m.requests = m.requests + 1
    return {owner:m, AddHeader:FixtureHeader, SetMessagePort:FixturePort, AsyncGetToString:FixtureStart, AsyncGetToFile:FixtureStart, AsyncCancel:FixtureCancel}
end function
sub FixtureHeader(name as String, value as String)
    m.owner.rangeHeader = value
end sub
sub FixturePort(port as Object)
end sub
function FixtureStart(destination = "" as String) as Boolean
    return true
end function
sub FixtureCancel()
    m.owner.cancels = m.owner.cancels + 1
end sub
sub FixtureDelete(filename as String)
    m.deletes = m.deletes + 1
end sub
function FixtureWait(milliseconds as Integer) as Dynamic
    m.waited = milliseconds
    return m.reply
end function
function FixtureCode() as Integer
    return m.status
end function
function FixtureHeaderArray() as Object
    return m.headers
end function
function FixtureBytes() as Object
    return {Count:FixtureCount, ReadFile:FixtureRead, length:m.bytes, owner:m}
end function
function FixtureCount() as Integer
    return m.length
end function
function FixtureRead(filename as String) as Boolean
    m.owner.reads = m.owner.reads + 1
    return true
end function
function FixtureFilesystem() as Object
    return {Stat:FixtureStat, owner:m}
end function
function FixtureStat(filename as String) as Object
    return {type:"file", size:m.owner.bytes}
end function
sub ResetRange(rangeValue as Dynamic, bytes as Integer, status = 206 as Integer)
    m.reply = {synthetic:true, status:status, headers:[], GetResponseCode:FixtureCode, GetResponseHeadersArray:FixtureHeaderArray}
    if rangeValue <> invalid then m.reply.headers.Push({"Content-Range":rangeValue})
    m.bytes = bytes
    m.deletes = 0
    m.cancels = 0
    m.requests = 0
    m.reads = 0
end sub
sub CheckRange(label as String, rangeValue as Dynamic, count as Integer, expected as Boolean, status = 206 as Integer)
    ResetRange(rangeValue, count, status)
    result = RackFetch()
    check_value(label, true, (result <> invalid) = expected and m.deletes = 1 and m.requests = 1 and m.waited = 5000)
end sub
function RackFetch() as Dynamic
    return FetchByteRange("fixture", {}, 10, 19)
end function
sub Main()
    m.failures = 0
    CheckRange("Exact requested interval is admitted", "bytes 10-19/40", 10, true)
    CheckRange("EOF proves a legitimate short response", "bytes 10-14/15", 5, true)
    CheckRange("Exact interval may have unknown total", "bytes 10-19/*", 10, true)
    CheckRange("Incorrect interval start is rejected", "bytes 11-20/40", 10, false)
    CheckRange("Short interval without proven EOF is rejected", "bytes 10-14/*", 5, false)
    CheckRange("End at or beyond total is rejected", "bytes 10-19/19", 10, false)
    CheckRange("Combined duplicate range claims are rejected", "bytes 10-19/40, bytes 10-19/40", 10, false)
    CheckRange("Missing range claim is rejected", invalid, 10, false)
    CheckRange("Too few downloaded bytes are rejected", "bytes 10-19/40", 9, false)
    CheckRange("Too many downloaded bytes are rejected", "bytes 10-19/40", 11, false)
    CheckRange("HTTP 200 is not range evidence", "bytes 10-19/40", 10, false, 200)
    ResetRange(invalid, 0)
    m.reply = invalid
    result = RackFetch()
    check_value("Expiration cancels and removes the temporary file", true, result = invalid and m.cancels = 1 and m.deletes = 1)
    ResetRange("bytes 10-19/40", 10)
    m.reply.headers.Push({"Content-Type":"text/html"})
    result = RackFetch()
    check_value("Explicit HTML is not range evidence", true, result = invalid and m.deletes = 1)
    ResetRange("bytes 0-0/40", 0)
    result = ProbeSupportsRange("fixture", {})
    check_value("Range support needs one byte using the same bounded request", true, result = false and m.requests = 1 and m.rangeHeader = "bytes=0-0" and m.waited = 4000)
    ResetRange("bytes 10-19/40", 10)
    m.reply.headers.Push({"cOnTeNt-RaNgE":"bytes 10-19/40"})
    result = RackFetch()
    check_value("Separate duplicate headers are rejected", true, result = invalid and m.deletes = 1)
    ResetRange("bytes 10-19/40", 10)
    m.reply.headers.Push({"Content-Encoding":"gzip"})
    result = RackFetch()
    check_value("Nonidentity encoding cannot prove byte range", true, result = invalid and m.deletes = 1)
    ResetRange("bytes 0-0/40", 1)
    result = ProbeSupportsRange("fixture", {})
    check_value("Exact one byte proves original range support", true, result = true and m.requests = 1 and m.rangeHeader = "bytes=0-0" and m.waited = 4000 and m.deletes = 1)
    if TestFileSize()
        ResetRange("bytes 10-19/40", 1000000)
        result = RackFetch()
        check_value("An oversized temporary response is rejected before reading into memory", true, result = invalid and m.reads = 0 and m.deletes = 1)
    end if
    print "FAILURES="; m.failures
end sub
