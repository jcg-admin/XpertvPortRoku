sub Main()
    m.failures = 0
    check_value("Cancellation is not an HTTP failure", "cancelled", DiagnosticsHttpOutcome(200, "cancelled"))
    check_value("Interrupted body is not successful HTTP", "transport_error", DiagnosticsHttpOutcome(200, "interrupted"))
    check_value("HTTP 408 maps to timeout", "timeout", DiagnosticsHttpOutcome(408, "finished"))
    check_value("HTTP 403 is not transient", false, DiagnosticsCanRetry(DiagnosticsHttpOutcome(403, "finished"), 1, true))
    check_value("Retry budget is exhausted", false, DiagnosticsCanRetry("timeout", 2, true))
    check_value("A write is not automatically retried", false, DiagnosticsCanRetry("timeout", 1, false))
    value = DiagnosticsOperation("catalog_live", "partial", 403, -1)
    check_value("Live coverage remains partial, not http status", "partial:0", value.result + ":" + value.status.ToStr())
    value = DiagnosticsPlayback({state:"playing", mode:"live", position_s:3, buffer_pct:101, error_code:-8, url:"test-private", audio_format:"test-private"})
    check_value("No private fields leave playback collector", false, value.DoesExist("url"))
    check_value("Unknown audio not inferred to be incompatible", "unknown", value.audio_format)
    check_value("Out of range buffering stays unknown", -1, value.buffer_pct)
    check_value("Signed Roku error code survives", -8, value.error_code)
    model = {latest:{}, events:[]}
    for i = 1 to 48
        DiagnosticsAppend(model, {kind:"http",result:"ok",uptime_s:i})
    end for
    check_value("Memory is bounded", 32, model.events.Count())
    check_value("Oldest events are retired", 17, model.events[0].uptime_s)
    DiagnosticsAppend(model, {kind:"playback",result:"playing",attempt:1,download_failures:0,position_s:1})
    DiagnosticsAppend(model, {kind:"playback",result:"playing",attempt:1,download_failures:0,position_s:2})
    check_value("Position refresh does not add duplicate history", "2:48", model.latest.playback.position_s.ToStr() + ":" + model.events[30].uptime_s.ToStr())
    print "FAILURES="; m.failures
end sub
