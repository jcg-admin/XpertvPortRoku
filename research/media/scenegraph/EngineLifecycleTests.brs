sub AssertLifecycle(label as String, ok as Boolean)
    if ok
        print "PASS "; label
    else
        print "FAIL "; label
    end if
end sub

sub Main()
    state = {generation: 0, phase: "idle"}
    start = BeginEngineJob(state, "case-a")
    AssertLifecycle("Start issues one intent", start <> invalid and state.phase = "running")
    AssertLifecycle("Duplicate start cannot replace owner", BeginEngineJob(state, "case-b") = invalid)
    AssertLifecycle("Foreign progress cannot change owner", not UpdateEngineJob(state, "case-b", 1, "progress", 60))
    AssertLifecycle("Owned progress increases", UpdateEngineJob(state, "case-a", 1, "progress", 60) and state.progress = 60)
    AssertLifecycle("Regressive progress is ignored", not UpdateEngineJob(state, "case-a", 1, "progress", 59))
    AssertLifecycle("Running job cannot be released", ReleaseEngineJob(state, "case-a", 1) = invalid)
    AssertLifecycle("Owned failure is terminal", UpdateEngineJob(state, "case-a", 1, "failed", 0) and state.phase = "failed")
    retired = RecoverEngineJob(state, "case-a", 1)
    AssertLifecycle("Recovery issues only release", retired.action = "release" and retired.generation = 1 and state.phase = "recovering")
    AssertLifecycle("Recovery cannot skip release acknowledgement", BeginEngineJob(state, "case-a") = invalid)
    AssertLifecycle("Foreign release acknowledgement is ignored", AcknowledgeEngineRelease(state, "case-b", 1) = invalid)
    AssertLifecycle("Retired completion cannot settle recovering attempt", not UpdateEngineJob(state, "case-a", 1, "ready", 100))
    ack = AcknowledgeEngineRelease(state, "case-a", 1)
    AssertLifecycle("Owned release acknowledgement starts recovery", ack.intent.action = "recover-start" and ack.intent.generation = 2 and state.phase = "running" and state.progress = 0)
    AssertLifecycle("Old release acknowledgement is not replayable", AcknowledgeEngineRelease(state, "case-a", 1) = invalid)
    AssertLifecycle("Retired completion cannot settle recovered attempt", not UpdateEngineJob(state, "case-a", 1, "ready", 100))
    AssertLifecycle("Owned cancel is issued once", CancelEngineJob(state, "case-a", 2) <> invalid and CancelEngineJob(state, "case-a", 2) = invalid)
    AssertLifecycle("Cancellation ignores completion", not UpdateEngineJob(state, "case-a", 2, "ready", 100))
    AssertLifecycle("Cancellation cannot skip acknowledgement", ReleaseEngineJob(state, "case-a", 2) = invalid)
    AssertLifecycle("Foreign cancellation acknowledgement ignored", not UpdateEngineJob(state, "case-b", 2, "cancelled", 0))
    AssertLifecycle("Owned cancelled acknowledgement accepted", UpdateEngineJob(state, "case-a", 2, "cancelled", 0) and state.phase = "cancelled")
    AssertLifecycle("Duplicate cancellation acknowledgement ignored", not UpdateEngineJob(state, "case-a", 2, "cancelled", 0))
    AssertLifecycle("Cancelled attempt can only be released once", ReleaseEngineJob(state, "case-a", 2) <> invalid and ReleaseEngineJob(state, "case-a", 2) = invalid)
    AssertLifecycle("Release cannot skip acknowledgement", BeginEngineJob(state, "case-a") = invalid)
    AssertLifecycle("Release reaches idle without a new intent", AcknowledgeEngineRelease(state, "case-a", 2).intent = invalid and state.phase = "idle")
    start = BeginEngineJob(state, "case-a")
    AssertLifecycle("Reused job ID receives fresh ownership", start.generation = 3 and not UpdateEngineJob(state, "case-a", 2, "ready", 100))
    AssertLifecycle("Owned validated completion is accepted", UpdateEngineJob(state, "case-a", 3, "ready", 100) and state.phase = "ready")
    AssertLifecycle("Released completion cannot be revived", ReleaseEngineJob(state, "case-a", 3) <> invalid and not UpdateEngineJob(state, "case-a", 3, "ready", 100))
end sub
