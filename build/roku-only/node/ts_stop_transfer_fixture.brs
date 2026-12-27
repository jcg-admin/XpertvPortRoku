function IsReadable() as Boolean
    return true
end function
function NotAnException() as Boolean
    return false
end function
function AcceptClient() as Dynamic
    return m.client
end function
sub SetPort(port as Dynamic)
end sub
sub SetNotification(enabled as Boolean)
end sub
sub CloseClient()
    m.closed = m.closed + 1
end sub
function ReadClientHeaders(client as Object) as String
    ' Representa la salida de ProxyWait al recibir stopReq durante la lectura.
    m.stopFlag = true
    return ""
end function
function CountRead(buffer as Object, offset as Integer, length as Integer) as Integer
    m.calls = m.calls + 1
    return 0
end function
function CountWrite(buffer as Object, offset as Integer, length as Integer) as Integer
    m.calls = m.calls + 1
    return length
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
    m.requestPath = "/fixture.ts"
    m.mp = invalid
    active = {calls: 0, Send: CountWrite, IsException: NotAnException}
    upstream = {calls: 0, IsReadable: IsReadable, Receive: CountRead}
    candidate = {closed: 0, SetMessagePort: SetPort, NotifyReadable: SetNotification, NotifyException: SetNotification, Close: CloseClient}
    m.listener = {client: candidate, IsReadable: IsReadable, Accept: AcceptClient}
    m.stopFlag = false
    outcome = StreamAndPatch(active, upstream, [], 0, 0)
    check_value("Stop while checking pending client prevents upstream read", 0, upstream.calls)
    check_value("Stop while reading closes the pending client", true, outcome = invalid and candidate.closed = 1)

    candidate.closed = 0
    m.stopFlag = false
    outcome = SendBytesNonBlocking(active, [71], 0, 1)
    check_value("Stop while checking pending client prevents active send", 0, active.calls)
    check_value("Stop while writing closes the pending client", true, outcome = invalid and candidate.closed = 1)

    m.stopFlag = false
    active.calls = 0
    m.listener.client = invalid
    outcome = SendBytesNonBlocking(active, [71], 0, 1)
    check_value("Without stop or pending client the send completes", true, active.calls = 1 and not m.sendFailed)
    print "FAILURES="; m.failures.ToStr()
end sub
