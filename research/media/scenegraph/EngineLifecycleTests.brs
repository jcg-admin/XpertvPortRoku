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
    effects = RecoverEngineJob(state, "case-a", 1)
    AssertLifecycle("Recovery releases old attempt before fresh start", effects[0].action = "release" and effects[0].generation = 1 and effects[1].action = "start" and effects[1].generation = 2 and state.progress = 0)
    AssertLifecycle("Retired completion cannot settle recovered attempt", not UpdateEngineJob(state, "case-a", 1, "ready", 100))
    AssertLifecycle("Owned cancel is issued once", CancelEngineJob(state, "case-a", 2) <> invalid and CancelEngineJob(state, "case-a", 2) = invalid)
    AssertLifecycle("Cancelled attempt ignores completion", not UpdateEngineJob(state, "case-a", 2, "ready", 100))
    AssertLifecycle("Cancelled attempt can only be released once", ReleaseEngineJob(state, "case-a", 2) <> invalid and ReleaseEngineJob(state, "case-a", 2) = invalid)
    start = BeginEngineJob(state, "case-a")
    AssertLifecycle("Reused job ID receives fresh ownership", start.generation = 3 and not UpdateEngineJob(state, "case-a", 2, "ready", 100))
    AssertLifecycle("Owned validated completion is accepted", UpdateEngineJob(state, "case-a", 3, "ready", 100) and state.phase = "ready")
    AssertLifecycle("Released completion cannot be revived", ReleaseEngineJob(state, "case-a", 3) <> invalid and not UpdateEngineJob(state, "case-a", 3, "ready", 100))
end sub
