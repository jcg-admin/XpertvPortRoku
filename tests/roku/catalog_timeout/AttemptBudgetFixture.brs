sub Main()
    m.failures = 0
    reset_net([],[])
    PortalRequestTask()
    check_value("Missing candidate creates no transfer", "missing_url:0", m.top.error+":"+m.sent.Count().ToStr())
    reset_net(["https://fixture-1.invalid/path"],[0])
    m.responses = [""]
    PortalRequestTask()
    check_value("Single attempt has a twenty-second wait", "[20000]", FormatJson(m.waits))
    check_value("Single expired transfer is cancelled with its own label", true, m.sent[0].cancelled and m.top.error = "timeout_20s")
    reset_net(["https://fixture-1.invalid/path","https://fixture-2.invalid/path"],[0,0])
    m.responses = ["",""]
    PortalRequestTask()
    check_value("Two alternatives each have an eleven-second wait", "[11000,11000]", FormatJson(m.waits))
    check_value("Expired alternatives are cancelled before completion", true, m.sent[0].cancelled and m.sent[1].cancelled and m.top.error = "timeout_11s")
    routes = []
    for i = 1 to 7
        routes.Push("https://fixture-" + i.ToStr() + ".invalid/path")
    end for
    reset_net(routes,[0,0,0,0,0,0,0])
    m.responses = ["","","","","","",""]
    PortalRequestTask()
    check_value("Seven candidates are capped at six ordered attempts", "6:"+routes[5], m.sent.Count().ToStr()+":"+m.sent[5].target)
    check_value("Attempt cap does not extend per-attempt deadline", "[11000,11000,11000,11000,11000,11000]", FormatJson(m.waits))
    allCancelled = true
    for each req in m.sent
        if not req.cancelled then allCancelled = false
    end for
    check_value("All expired attempts are cancelled without selecting a host", true, allCancelled and m.localSelection = 0)
    emptyList = "{""returnCode"":0,""data"":[]}"
    reset_net(routes,[0,0,0,0,0,200,200])
    m.responses = ["","","","","",emptyList,"{""returnCode"":0,""data"":[1]}"]
    PortalRequestTask()
    check_value("Sixth attempt completes within the existing wait budget", true, m.sent.Count() = 6 and m.sent[5].target = routes[5] and m.waits[5] = 11000 and not m.sent[5].cancelled)
    check_value("Successful empty list is passed unchanged", true, m.top.rawResp = emptyList and m.top.error = "")
    print "FAILURES=";m.failures
end sub
