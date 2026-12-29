sub Main()
    request = ParseJson(ReadAsciiFile("pkg:/inbox.json"))
    state = request.adapter
    intent = invalid
    consumed = false
    if request.action = "start"
        intent = BeginEngineJob(state, request.job_id)
    else if request.action = "cancel"
        intent = CancelEngineJob(state, request.job_id, request.generation)
    else if request.action = "recover"
        intent = RecoverEngineJob(state, request.job_id, request.generation)
    else if request.action = "release"
        intent = ReleaseEngineJob(state, request.job_id, request.generation)
    else if request.action = "event"
        message = request.event
        if message.kind = "released"
            ack = AcknowledgeEngineRelease(state, message.job_id, message.generation)
            if ack <> invalid
                consumed = true
                intent = ack.intent
            end if
        else
            consumed = UpdateEngineJob(state, message.job_id, message.generation, message.kind, message.progress)
        end if
    end if
    print FormatJson({adapter: state, intent: intent, consumed: consumed})
end sub
