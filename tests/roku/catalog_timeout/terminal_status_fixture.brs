sub Main()
    m.failures = 0
    endpoints = ["https://first.invalid/path", "https://next.invalid/path"]
    for each code in [401,403]
        reset_net(endpoints,[code,code])
        PortalRequestTask()
        check_value("Terminal rejection preserves HTTP status " + code.ToStr(), "http_" + code.ToStr(), m.top.error)
        check_value("Terminal rejection permits only one operation " + code.ToStr(), 1, m.sent.Count())
        check_value("No successful response or saved origin " + code.ToStr(), ":0", m.top.rawResp + ":" + m.localSelection.ToStr())
    end for
    reset_net(endpoints,[0,200])
    PortalRequestTask()
    check_value("Timeout still cancels the expired transfer", true, m.sent[0].cancelled)
    check_value("Timeout retains bounded alternate budget", "[11000,11000]", FormatJson(m.waits))
    check_value("Timeout fallback still delivers ordinary valid response", "{""returnCode"":0}", m.top.rawResp)
    print "FAILURES="; m.failures.ToStr()
end sub
