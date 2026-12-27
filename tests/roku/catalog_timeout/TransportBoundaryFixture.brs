sub Main()
    m.failures = 0
    reset_net(["https://first.invalid/path","https://next.invalid/path"],[-6,-6])
    m.responses = ["",""]
    PortalRequestTask()
    check_value("Transport failure is not an HTTP or DNS verdict", "transport_error", m.top.error)
    check_value("Two authorized origins tried after transport errors", 2, m.sent.Count())
    reset_net(["https://first.invalid/path","https://next.invalid/path"],[-999,200])
    m.responses = ["","{}"]
    PortalRequestTask()
    check_value("Unrelated event is distinct from a timeout", "unexpected_event", m.top.error)
    check_value("Unrelated event does not authorize alternate", 1, m.sent.Count())
    check_value("Transfer is canceled on unrelated event", true, m.sent[0].cancelled)
    targets = []
    statuses = []
    for i = 1 to 9
        targets.Push("https://test" + i.ToStr() + ".invalid/path")
        statuses.Push(503)
    end for
    reset_net(targets,statuses)
    m.responses = ["","","","","","","","",""]
    PortalRequestTask()
    check_value("Unavailable origins have a six attempt cap", 6, m.sent.Count())
    check_value("Exhausted 503 keeps a real HTTP status", "http_503", m.top.error)
    print "FAILURES=";m.failures
end sub
