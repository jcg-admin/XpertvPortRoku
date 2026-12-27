function TrueEvent() as Boolean
    return true
end function
function FalseEvent() as Boolean
    return false
end function
function ReadUpstream(buffer as Object, offset as Integer, amount as Integer) as Integer
    m.calls = m.calls + 1
    return 0
end function
function ReadClientHeaders(client as Object) as String
    stop
    return ""
end function
sub ProxyWait(ms as Integer)
    stop
end sub
sub ScanAndPatchChunk(buffer as Object, size as Integer)
    stop
end sub
sub Main()
    m.failures = 0
    m.top = {stopReq: false}
    m.stopFlag = false
    m.listener = {IsReadable: FalseEvent}
    upstream = {calls: 0, IsReadable: TrueEvent, Receive: ReadUpstream}
    disconnected = {IsException: TrueEvent}
    result = StreamAndPatch(disconnected, upstream, [], 0, 0)
    check_value("A disconnected client does not read from upstream", 0, upstream.calls)
    check_value("A disconnected client returns control to socket cleanup", true, result = invalid)

    upstream.calls = 0
    connected = {IsException: FalseEvent}
    result = StreamAndPatch(connected, upstream, [], 0, 0)
    check_value("An active client still observes upstream EOF", 1, upstream.calls)
    print "FAILURES="; m.failures.ToStr()
end sub
