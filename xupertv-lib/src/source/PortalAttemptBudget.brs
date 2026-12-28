function PlanPortalAttemptBudget(candidateCount as Integer) as Object
    attemptLimit = candidateCount
    if attemptLimit > 6 then attemptLimit = 6
    timeoutMs = 20000
    if attemptLimit > 1 then timeoutMs = 11000
    return {attemptLimit: attemptLimit, timeoutMs: timeoutMs}
end function

function PortalAttemptTimeoutError(timeoutMs as Integer) as String
    return "timeout_" + Int(timeoutMs / 1000).ToStr() + "s"
end function
