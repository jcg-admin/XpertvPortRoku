function NoSocketEvent() as Boolean
    return false
end function

function WouldBlock() as Boolean
    return true
end function

function WriteThroughFixture(buffer as Object, offset as Integer, amount as Integer) as Integer
    m.offsets.Push(offset)
    m.sizes.Push(amount)
    response = m.responses.Shift()
    if response > 0
        for index = offset to offset + response - 1
            m.received.Push(buffer[index])
        end for
    end if
    return response
end function

sub TrackWrites(enabled as Boolean)
    m.notifications.Push(enabled)
end sub

sub ProxyWait(timeout as Integer)
    if m.stopOnWait then m.top.stopReq = true
end sub

function ClientWithResponses(responses as Object) as Object
    return {responses: responses, received: [], offsets: [], sizes: [], notifications: [], Send: WriteThroughFixture, IsException: NoSocketEvent, eWouldBlock: WouldBlock, NotifyWritable: TrackWrites}
end function

sub Main()
    m.failures = 0
    m.top = {stopReq: false}
    m.stopFlag = false
    m.stopOnWait = false
    m.listener = {IsReadable: NoSocketEvent}
    bytes = [99, 1, 2, 3, 4, 5, 6, 100]
    active = ClientWithResponses([2, -1, 1, 3])
    SendBytesNonBlocking(active, bytes, 1, 6)
    check_value("Short sends forward only the requested span", "[1,2,3,4,5,6]", FormatJson(active.received))
    check_value("Would-block retry preserves the write cursor", "[1,3,3,4]", FormatJson(active.offsets))
    check_value("Each write is bounded by remaining bytes", "[6,4,4,3]", FormatJson(active.sizes))
    check_value("Writable notification is removed after wait", "[true,false]", FormatJson(active.notifications))
    check_value("Completing all bytes clears the failure flag", false, m.sendFailed)

    cancelled = ClientWithResponses([2, 0, 4])
    m.stopOnWait = true
    SendBytesNonBlocking(cancelled, bytes, 1, 6)
    check_value("Stop preserves only the already written prefix", "[1,2]", FormatJson(cancelled.received))
    check_value("Stop after would-block does not send another suffix", "[1,3]", FormatJson(cancelled.offsets))
    check_value("Stop during wait also removes notification", "[true,false]", FormatJson(cancelled.notifications))
    check_value("Cancelled partial transfer remains incomplete", true, m.sendFailed)
    print "FAILURES="; m.failures.ToStr()
end sub
