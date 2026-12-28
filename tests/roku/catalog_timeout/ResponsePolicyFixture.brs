sub Main()
    m.failures = 0
    endpoints = ["https://first.invalid/path", "https://next.invalid/path"]
    good = "{""returnCode"":""0""}"
    refused = "{""returnCode"":""not_available""}"
    for each code in [404,429]
        reset_net(endpoints,[code,code])
        m.responses = ["",""]
        PortalRequestTask()
        check_value("One request on HTTP " + code.ToStr(), 1, m.sent.Count())
        check_value("Status honored on HTTP " + code.ToStr(), "http_" + code.ToStr(), m.top.error)
    end for
    reset_net(endpoints,[200,503])
    m.responses = ["{not-json", ""]
    PortalRequestTask()
    check_value("Malformed JSON is not emitted", "", m.top.rawResp)
    check_value("Malformed JSON has terminal parse error", "non_json_response", m.top.error)
    reset_net(endpoints,[200,503])
    m.responses = [refused, ""]
    PortalRequestTask()
    check_value("Parseable provider refusal is propagated unchanged", refused, m.top.rawResp)
    check_value("First provider envelope does not trigger alternate", 1, m.sent.Count())
    reset_net(endpoints,[503,200])
    m.responses = ["",good]
    PortalRequestTask()
    check_value("Transient 503 can reach alternate", good, m.top.rawResp)
    check_value("Successful alternate can be preferred", 1, m.localSelection)
    reset_net(endpoints,[0,200])
    m.responses = ["",refused]
    PortalRequestTask()
    check_value("Timeout still cancels before alternate", true, m.sent[0].cancelled)
    check_value("A refusing alternate cannot be preferred", 0, m.localSelection)
    for each code in [408,502,504,-1]
        reset_net(endpoints,[code,200])
        m.responses = ["",good]
        PortalRequestTask()
        check_value("Retry permits transport status " + code.ToStr(), good, m.top.rawResp)
    end for
    reset_net(endpoints,[500,500])
    m.responses = ["",""]
    PortalRequestTask()
    check_value("Unlisted HTTP 500 emits only one request", 1, m.sent.Count())
    check_value("Unlisted HTTP 500 preserves its status", "http_500", m.top.error)
    if m.checkAccessRejections then CheckAccessRejections()
    print "FAILURES="; m.failures.ToStr()
end sub

sub CheckAccessRejections()
    targets = ["https://first.invalid/path", "https://next.invalid/path", "https://unused.invalid/path"]
    good = "{""returnCode"":0}"
    for each rejected in [401, 403]
        reset_net(targets, [rejected, 200, 200])
        m.responses = ["", good, good]
        PortalRequestTask()
        check_value("HTTP " + rejected.ToStr() + " rejection prevents the alternate", true, m.waits.Count() = 1 and m.sent.Count() = 1 and not m.sent[0].cancelled)
        check_value("HTTP " + rejected.ToStr() + " preserves error without payload or preference", true, m.top.error = "http_" + rejected.ToStr() and m.top.rawResp = "" and m.localSelection = 0)

        reset_net(targets, [503, rejected, 200])
        m.responses = ["", "", good]
        PortalRequestTask()
        check_value("HTTP 503 allows only the next alternate before HTTP " + rejected.ToStr(), true, m.waits.Count() = 2 and m.sent.Count() = 2 and m.sent[1].target = targets[1] and not m.sent[0].cancelled and not m.sent[1].cancelled)
        check_value("Terminal rejection after HTTP 503 preserves HTTP " + rejected.ToStr(), true, m.top.error = "http_" + rejected.ToStr() and m.top.rawResp = "" and m.localSelection = 0)
    end for
end sub
