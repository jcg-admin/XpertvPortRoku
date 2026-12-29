' Los comandos son intenciones; este módulo nunca ejecuta trabajos.
function EngineIntent(action as String, state as Object) as Object
    return {action: action, job_id: state.jobId, generation: state.generation}
end function

function BeginEngineJob(state as Object, jobId as String) as Dynamic
    if state.phase <> "idle" or jobId = "" then return invalid
    state.generation += 1
    state.jobId = jobId
    state.phase = "running"
    state.progress = 0
    return EngineIntent("start", state)
end function

function OwnsEngineJob(state as Object, jobId as String, generation as Integer) as Boolean
    return state.phase <> "idle" and state.jobId = jobId and state.generation = generation
end function

' Ready solo debe provenir de una validación externa de accepted_result.
function UpdateEngineJob(state as Object, jobId as String, generation as Integer, eventKind as String, progress as Integer) as Boolean
    if not OwnsEngineJob(state, jobId, generation) then return false
    if state.phase = "cancelling" and eventKind = "cancelled"
        state.phase = "cancelled"
        return true
    end if
    if state.phase <> "running" then return false
    if eventKind = "progress"
        if progress <= state.progress or progress >= 100 then return false
        state.progress = progress
    else if eventKind = "ready"
        state.phase = "ready"
        state.progress = 100
    else if eventKind = "failed"
        state.phase = "failed"
    else
        return false
    end if
    return true
end function

function CancelEngineJob(state as Object, jobId as String, generation as Integer) as Dynamic
    if state.phase <> "running" or not OwnsEngineJob(state, jobId, generation) then return invalid
    state.phase = "cancelling"
    return EngineIntent("cancel", state)
end function

function ReleaseEngineJob(state as Object, jobId as String, generation as Integer) as Dynamic
    if not OwnsEngineJob(state, jobId, generation) then return invalid
    if state.phase <> "ready" and state.phase <> "failed" and state.phase <> "cancelled" then return invalid
    state.phase = "releasing"
    return EngineIntent("release", state)
end function

function RecoverEngineJob(state as Object, jobId as String, generation as Integer) as Dynamic
    if state.phase <> "failed" or not OwnsEngineJob(state, jobId, generation) then return invalid
    state.phase = "recovering"
    return EngineIntent("release", state)
end function

' La confirmación debe proceder del ejecutor que liberó los recursos.
function AcknowledgeEngineRelease(state as Object, jobId as String, generation as Integer) as Dynamic
    if not OwnsEngineJob(state, jobId, generation) then return invalid
    if state.phase <> "releasing" and state.phase <> "recovering" then return invalid
    recovering = state.phase = "recovering"
    state.phase = "idle"
    state.jobId = invalid
    state.progress = 0
    started = invalid
    if recovering
        started = BeginEngineJob(state, jobId)
        started.action = "recover-start"
    end if
    return {intent: started}
end function
