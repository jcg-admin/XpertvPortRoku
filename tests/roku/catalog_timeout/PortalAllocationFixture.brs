function SyntheticPort() as Dynamic
    if m.unavailable = "port" then return invalid
    return {}
end function

sub Main()
    m.failures = 0
    for each unavailable in ["transfer", "port"]
        reset_net(["https://first.invalid/path", "https://second.invalid/path"], [503, 200])
        m.allocations = 0
        m.rejectCount = 0
        m.responses = ["", "{""returnCode"":0}"]
        m.unavailable = unavailable
        PortalRequestTask()
        check_value("Missing local " + unavailable + " is terminal without trying an alternate", true, m.top.error = "transport_error" and m.allocations = 1 and m.waits.Count() = 0)
        started = false
        for each request in m.sent
            if request.started then started = true
        end for
        check_value("Missing local " + unavailable + " does not send or publish", true, not started and m.top.rawResp = "" and m.localSelection = 0)
    end for
    print "FAILURES="; m.failures
end sub
