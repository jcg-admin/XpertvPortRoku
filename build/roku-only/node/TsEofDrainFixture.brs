function Readable() as Boolean
    return true
end function
function NotReady() as Boolean
    return false
end function
function EndOfInput(buffer as Object, offset as Integer, count as Integer) as Integer
    m.calls = m.calls + 1
    return 0
end function
function WriteOutput(buffer as Object, offset as Integer, count as Integer) as Integer
    for i = offset to offset + count - 1
        m.bytes.Push(buffer[i])
    end for
    return count
end function
function ReadClientHeaders(client as Object) as String
    stop
    return ""
end function
sub ProxyWait(ms as Integer)
    stop
end sub
sub ScanAndPatchChunk(buffer as Object, size as Integer)
    m.fullPacketBytes = m.fullPacketBytes + size
end sub
sub Main()
    m.failures = 0
    m.top = {stopReq: false}
    m.stopFlag = false
    m.listener = {IsReadable: NotReady}
    m.fullPacketBytes = 0
    initial = []
    for i = 0 to 190
        initial.Push(i mod 256)
    end for
    upstream = {calls: 0, IsReadable: Readable, Receive: EndOfInput}
    active = {bytes: [], Send: WriteOutput, IsException: NotReady}
    result = StreamAndPatch(active, upstream, initial, initial.Count(), 0)
    check_value("An observed EOF is not read again", 1, upstream.calls)
    check_value("The complete packet goes through the TS patch seam", 188, m.fullPacketBytes)
    check_value("The complete packet and trailing bytes are flushed once", FormatJson(initial), FormatJson(active.bytes))
    print "FAILURES="; m.failures.ToStr()
end sub
