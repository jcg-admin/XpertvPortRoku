sub Main()
    m.failures = 0
    alpha = "http://127.0.0.1/Alpha"
    beta = "http://127.0.0.1/alpha"
    fallback = "http://127.0.0.1/fallback"
    candidates = ReadPortalRequestCandidates([alpha, " " + alpha + " ", beta, alpha], fallback)
    check_value("Duplicate addresses do not consume attempts", 2, candidates.Count())
    check_value("Path case and first-seen priority are preserved", beta, candidates[1])
    single = ReadPortalRequestCandidates([alpha, alpha], fallback)
    check_value("One distinct address keeps single-attempt timeout", 20000, PlanPortalAttemptBudget(single.Count()).timeoutMs)
    usable = ReadPortalRequestCandidates(["  " + alpha + "  "], fallback)
    check_value("Address sent to transport is trimmed", alpha, usable[0])
    empty = ReadPortalRequestCandidates([" ", invalid], fallback)
    check_value("No usable address retains established fallback", fallback, empty[0])
    print "FAILURES=";m.failures
end sub
