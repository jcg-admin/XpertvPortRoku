sub Ignore(value as Dynamic)
end sub
sub IgnoreHeader(key as String, value as String)
end sub
sub IgnoreInit()
end sub
function StartTransfer() as Boolean
    return m.starts
end function
sub CancelTransfer()
    m.cancels += 1
end sub
function FakeTransfer() as Object
    return m.transfer
end function
function FakeWait() as Dynamic
    return m.event
end function
function CompleteResponse() as Integer
    return m.responseCode
end function
sub Main()
    m.failures = 0
    m.transfer = {SetUrl:Ignore, AddHeader:IgnoreHeader, SetCertificatesFile:Ignore, InitClientCertificates:IgnoreInit, SetMessagePort:Ignore, AsyncGetToString:StartTransfer, AsyncCancel:CancelTransfer, starts:true, cancels:0}
    m.event = "unrelated notification"
    outcome = TryHead("http://fixture.invalid/test", invalid)
    check_value("Unexpected notification cancels its unfinished probe", true, not outcome and m.transfer.cancels = 1)
    m.transfer.cancels = 0
    m.event = invalid
    outcome = TryHead("http://fixture.invalid/test", invalid)
    check_value("Timeout still cancels the unfinished probe", true, not outcome and m.transfer.cancels = 1)
    m.transfer.cancels = 0
    m.event = {responseCode:206, GetResponseCode:CompleteResponse, GetResponseHeaders:FixtureHeaders, GetResponseHeadersArray:FixtureHeadersArray}
    outcome = TryHead("http://fixture.invalid/test", invalid)
    check_value("Completed range probe succeeds without cancellation", true, outcome and m.transfer.cancels = 0)
    m.event.responseCode = 200
    outcome = TryHead("http://fixture.invalid/test", invalid)
    check_value("Completed full probe succeeds without cancellation", true, outcome and m.transfer.cancels = 0)
    m.transfer.starts = false
    outcome = TryHead("http://fixture.invalid/test", invalid)
    check_value("Failed start does not cancel a nonexistent request", true, not outcome and m.transfer.cancels = 0)
    print "FAILURES="; m.failures
end sub


function FixtureElapsed() as Integer
    return 0
end function

function FixtureHeaders() as Object
    return { "Content-Type": "video/mp4" }
end function

function FixtureHeadersArray() as Object
    return [FixtureHeaders()]
end function
