' Estas fronteras son dobles; ProbeOp se extrae del Task productivo.
function v4a32(operation as String, arguments as Object) as String
    return "synthetic"
end function
function Api_BuildPortalUrls(op as String, config as Object) as Object
    return ["https://first.invalid/path", "https://next.invalid/path"]
end function
function Api_PortalHeaders(config as Object) as Object
    return {}
end function
function NewHttpReq(target as String, headers as Object) as Object
    req = SyntheticTransfer()
    req.SetUrl(target)
    return req
end function
function Api_HostFromUrl(value as String) as String
    return value
end function
sub Api_SavePreferredPortalHost(value as String)
    m.localSelection = m.localSelection + 1
end sub
function SafeStr(value as Dynamic) as String
    if value = invalid then return ""
    return value.ToStr()
end function
function v4a05(payload as String, key as Dynamic) as String
    return ""
end function
function WaitProbe(milliseconds as Integer, port as Object) as Dynamic
    ix = m.waits.Count()
    m.waits.Push(milliseconds)
    item = m.schedule[ix]
    if item.code = 0 then return invalid
    if item.foreign = true then return {syntheticUrlEvent:false}
    return {syntheticUrlEvent:true, statusCode:item.code, response:item.body,
            GetResponseCode:status_of, GetString:string_of}
end function
sub Main()
    m.failures = 0
    good = {code:200, body:"{""returnCode"":""0"",""data"":{""sample"":1}}"}
    for each code in [401,403,404,429]
        reset_net([], [{code:code, body:""},good])
        response = ProbeOp({},"columns",{})
        check_value("No alternate for " + code.ToStr(), 1, m.sent.Count())
        check_value("No synthetic result after " + code.ToStr(), invalid, response)
    end for
    reset_net([], [{code:503, body:""},good])
    response = ProbeOp({},"columns",{})
    check_value("503 can deliver the authorized alternate", 1, response.sample)
    check_value("Authorized successful fallback can be saved", 1, m.localSelection)
    reset_net([], [{code:0, body:""},good])
    response = ProbeOp({},"columns",{})
    check_value("Expired codec discovery request is canceled", true, m.sent[0].cancelled)
    check_value("Timeout can deliver the authorized alternate", 1, response.sample)
    reset_net([], [{code:200, body:"not JSON"},good])
    response = ProbeOp({},"columns",{})
    check_value("Malformed body does not switch hosts", 1, m.sent.Count())
    check_value("Malformed body is not usable content", invalid, response)
    reset_net([], [{code:503, body:""}, {code:200, body:"{""returnCode"":""denied""}"}])
    response = ProbeOp({},"columns",{})
    check_value("Valid provider rejection is not persisted as a success", 0, m.localSelection)
    if m.checkPayloadPreference = true
        labels = ["missing data", "null data", "empty data"]
        payloadIndex = 0
        for each payload in ["", ",""data"":null", ",""data"":"""""]
            body = "{""returnCode"":""0""" + payload + "}"
            reset_net([], [{code:503, body:""}, {code:200, body:body}])
            response = ProbeOp({},"columns",{})
            check_value("An alternate with no payload is not remembered: " + labels[payloadIndex], true, m.sent.Count() = 2 and m.localSelection = 0)
            payloadIndex++
        end for
    end if
    if m.checkForeignEvent = true
        reset_net([], [{foreign:true},good])
        response = ProbeOp({},"columns",{})
        check_value("Unexpected event cancels the already-started request", true, m.sent[0].started and m.sent[0].cancelled)
        check_value("Unexpected event remains terminal without alternate", 1, m.sent.Count())
        check_value("Foreign event does not produce a result or preference", true, response = invalid and m.localSelection = 0)
        reset_net([], [{code:403, body:""},good])
        response = ProbeOp({},"columns",{})
        check_value("Completed HTTP refusal does not cancel a finished request", false, m.sent[0].cancelled)
    end if
    print "FAILURES=";m.failures
end sub
