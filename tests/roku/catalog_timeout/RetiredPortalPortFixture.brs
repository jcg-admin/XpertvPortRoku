function SyntheticPort() as Object
    port = {id: m.ports.Count(), pending: []}
    m.ports.Push(port)
    return port
end function

sub AttachPort(port as Object)
    m.port = port
end sub

function TrackRead() as String
    m.reads.Push(m.tag)
    return m.response
end function

function PortalEvent(code as Integer, tag as String, reads as Object, identity as Integer) as Object
    return {GetSourceIdentity:IdentityOf, GetInt:KindOf, identity:identity, eventKind:1, syntheticUrlEvent: true, statusCode: code, tag: tag, reads: reads, response: "{""returnCode"":0,""data"":""" + tag + """}", GetResponseCode: status_of, GetString: TrackRead}
end function

function WaitControlled(milliseconds as Integer, port as Object) as Dynamic
    m.waits.Push(milliseconds)
    if port.id = 0 and m.waits.Count() = 1 then return invalid
    if port.pending.Count() > 0 then return port.pending.Shift()
    return PortalEvent(m.schedule[port.id], "current", m.reads, m.sent.Peek().identity)
end function

sub Main()
    m.failures = 0
    candidates = ["https://first.invalid/path", "https://second.invalid/path", "https://unused.invalid/path"]
    for each completion in [200, 403]
        reset_net(candidates, [0, completion, 200])
        m.reads = []
        m.ports = []
        m.rejectCount = 0
        PortalRequestTask()
        check_value("Expired request is cancelled and late completion stays on its private port", true, m.sent[0].cancelled and m.ports[0].pending.Count() = 1)
        check_value("Next request is distinct and only follows one expired attempt", true, m.sent.Count() = 2 and m.ports.Count() = 2 and m.sent[1].target = candidates[1] and not m.sent[1].cancelled and FormatJson(m.waits) = "[11000,11000]")
        if completion = 200
            check_value("Only current payload is read and only current origin may be saved", true, FormatJson(m.reads) = "[""current""]" and m.top.rawResp = "{""returnCode"":0,""data"":""current""}" and m.localSelection = 1)
        else
            check_value("Current rejection remains terminal without reading any payload", true, m.reads.Count() = 0 and m.top.error = "http_403" and m.top.rawResp = "" and m.localSelection = 0)
        end if
    end for
    print "FAILURES="; m.failures
end sub
