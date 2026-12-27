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
    CheckCompletedHttpBoundaries()
    print "FAILURES=";m.failures
end sub

sub CheckCompletedHttpBoundaries()
    candidates = ["https://first.invalid/path", "https://next.invalid/path"]
    reset_net(candidates,[204,200])
    m.responses = ["",""]
    PortalRequestTask()
    check_value("Completed HTTP 204 waits once without a cancel or alternate", true, m.waits.Count() = 1 and m.sent.Count() = 1 and not m.sent[0].cancelled)
    check_value("HTTP 204 preserves status without payload or origin", true, m.top.error = "http_204" and m.top.rawResp = "" and m.localSelection = 0)

    reset_net(candidates,[503,200])
    m.responses = ["",""]
    PortalRequestTask()
    check_value("Completed transient status and alternate each wait once", true, m.waits.Count() = 2 and m.sent.Count() = 2 and not m.sent[0].cancelled and not m.sent[1].cancelled)
    check_value("Missing alternate payload is terminal without saving origin", true, m.top.error = "non_json_response" and m.top.rawResp = "" and m.localSelection = 0)

    reset_net(candidates,[503,0])
    m.responses = ["",""]
    PortalRequestTask()
    check_value("After HTTP 503 only the expiring transfer is cancelled", true, m.waits.Count() = 2 and m.sent.Count() = 2 and not m.sent[0].cancelled and m.sent[1].cancelled)
    check_value("Alternate expiry remains a timeout, not an HTTP verdict", true, m.top.error = "timeout_11s" and m.top.rawResp = "" and m.localSelection = 0)
end sub
