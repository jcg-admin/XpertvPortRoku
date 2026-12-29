sub Main()
    request = ParseJson(ReadAsciiFile("pkg:/inbox.json"))
    state = request.adapter
    intent = invalid
    consumed = false
    if request.action = "start"
        intent = BeginEngineJob(state, request.job_id)
    else if request.action = "cancel"
        intent = CancelEngineJob(state, request.job_id, request.generation)
    else if request.action = "release"
        intent = ReleaseEngineJob(state, request.job_id, request.generation)
    else if request.action = "event"
        message = request.event
        consumed = UpdateEngineJob(state, message.job_id, message.generation, message.kind, message.progress)
    end if
    print FormatJson({adapter: state, intent: intent, consumed: consumed})
end sub
