sub Main()
    m.failures = 0
    endpoints = ["https://first.invalid/path", "https://next.invalid/path"]
    samples = [{ label: "Missing code", body: "{}" },
        { label: "Object code", body: "{""returnCode"":{}}" },
        { label: "Array code", body: "{""returnCode"":[]}" }]
    if m.checkScalarTypes = true
        samples.Push({ label: "Boolean code", body: "{""returnCode"":true}" })
        samples.Push({ label: "Fractional code", body: "{""returnCode"":1.5}" })
    end if
    for each sample in samples
        reset_net(endpoints,[200,503])
        m.responses = [sample.body,""]
        PortalRequestTask()
        check_value(sample.label + " is terminal without publishing", true, m.sent.Count() = 1 and m.top.error = "invalid_response" and m.top.rawResp = "")
    end for
    refused = "{""returnCode"":""fixture_refusal""}"
    reset_net(endpoints,[200,503])
    m.responses = [refused,""]
    PortalRequestTask()
    check_value("Scalar application refusal is unchanged", true, refused = m.top.rawResp)
    check_value("Application refusal remains terminal", 1, m.sent.Count())
    if m.checkScalarTypes = true
        refused = "{""returnCode"":17}"
        reset_net(endpoints,[200,503])
        m.responses = [refused,""]
        PortalRequestTask()
        check_value("Integer application refusal remains a terminal result", true, m.sent.Count() = 1 and refused = m.top.rawResp and m.localSelection = 0)
    end if
    accepted = "{""returnCode"":0}"
    reset_net(endpoints,[503,200])
    m.responses = ["",accepted]
    PortalRequestTask()
    check_value("Valid envelope after transient transport still delivers", true, accepted = m.top.rawResp)
    check_value("Existing preference change remains bounded", 1, m.localSelection)
    if m.checkBlankCodes = true
        for each text in ["", "   "]
            reset_net(endpoints,[200,503])
            m.responses = ["{""returnCode"":""" + text + """}",""]
            PortalRequestTask()
            check_value("Blank application code is not a provider rejection", true, m.sent.Count() = 1 and m.top.error = "invalid_response" and m.top.rawResp = "" and m.localSelection = 0)
        end for
    end if
    print "FAILURES=";m.failures
end sub
