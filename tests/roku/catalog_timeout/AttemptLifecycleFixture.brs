sub Main()
    m.failures = 0
    candidates = ["https://first.invalid/path", "https://next.invalid/path"]
    accepted = "{""returnCode"":0}"
    reset_net(candidates,[200])
    m.rejectCount = 1
    m.responses = [accepted]
    PortalRequestTask()
    check_value("Rejected start never waits", "[11000]", FormatJson(m.waits))
    check_value("Rejected start never cancels a transfer that did not start", false, m.sent[0].cancelled)
    check_value("Alternate waits on its own started transfer", true, not m.sent[0].started and m.sent[1].started)
    check_value("Completed alternate is delivered and preferred once", true, m.top.rawResp = accepted and m.localSelection = 1 and not m.sent[1].cancelled)
    reset_net(candidates,[])
    m.rejectCount = 2
    m.responses = []
    PortalRequestTask()
    check_value("Every rejected start avoids waits and cancellation", true, m.waits.Count() = 0 and not m.sent[0].cancelled and not m.sent[1].cancelled)
    check_value("Exhausted start failures preserve exact terminal error", "async_request_failed", m.top.error)
    reset_net(candidates,[-999])
    m.rejectCount = 0
    m.responses = []
    PortalRequestTask()
    check_value("Unexpected event cancels the pending transfer", true, m.sent[0].started and m.sent[0].cancelled)
    check_value("Unexpected event never starts the alternate", 1, m.sent.Count())
    check_value("Unexpected event neither publishes data nor saves origin", true, m.top.error = "unexpected_event" and m.top.rawResp = "" and m.localSelection = 0)
    for each kind in [1, 2]
        reset_net(candidates,[200])
        m.rejectCount = 0
        m.responses = [accepted]
        m.foreignEvent = kind = 1
        m.eventKind = kind
        PortalRequestTask()
        check_value("Foreign or incomplete event cancels once and never retries or publishes", true, m.sent.Count() = 1 and m.sent[0].cancelCount = 1 and m.waits.Count() = 1 and m.top.error = "unexpected_event" and m.top.rawResp = "" and m.localSelection = 0)
    end for
    print "FAILURES=";m.failures
end sub
