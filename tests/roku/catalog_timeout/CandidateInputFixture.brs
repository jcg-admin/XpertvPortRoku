sub Main()
    m.failures = 0
    first = "https://fixture-first.invalid/path"
    second = "https://fixture-next.invalid/path"
    fallback = "https://fixture-fallback.invalid/path"
    reset_net([invalid,7,"",first,second],[0,0])
    m.top.url = fallback
    m.responses = ["",""]
    PortalRequestTask()
    check_value("Only nonempty string entries become attempts", 2, m.sent.Count())
    check_value("Usable values keep supplied order and win over singular input", first+"|"+second, m.sent[0].target+"|"+m.sent[1].target)
    reset_net([first,first,second],[0,0])
    m.top.url = fallback
    m.responses = ["",""]
    PortalRequestTask()
    targets = []
    for each transfer in m.sent
        targets.Push(transfer.target)
    end for
    check_value("Repeated candidates retain first-seen order without another attempt", FormatJson([first,second]), FormatJson(targets))
    reset_net([invalid,7,""],[0])
    m.top.url = fallback
    m.responses = [""]
    PortalRequestTask()
    check_value("Singular input is retained when list has no usable entries", "1:"+fallback, m.sent.Count().ToStr()+":"+m.sent[0].target)
    check_value("Singular fallback retains single attempt timeout", "[20000]", FormatJson(m.waits))
    reset_net([invalid,7,""],[])
    PortalRequestTask()
    check_value("No usable input keeps missing URL distinct from timeout", "missing_url:0", m.top.error+":"+m.sent.Count().ToStr())
    reset_net(["   "],[0])
    m.top.url = fallback
    m.responses = [""]
    PortalRequestTask()
    check_value("Blank candidate cannot hide the singular route", "1:"+fallback, m.sent.Count().ToStr()+":"+m.sent[0].target)
    reset_net([], [0])
    m.top.url = "   "
    m.responses = [""]
    PortalRequestTask()
    check_value("Blank singular input does not open a transfer", "missing_url:0", m.top.error+":"+m.sent.Count().ToStr())
    print "FAILURES=";m.failures
end sub
