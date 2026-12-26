' Política pasiva: clasifica operaciones existentes; no inicia solicitudes.
function DiagnosticsHttpOutcome(statusCode as Integer, transportState as String) as String
    if transportState = "cancelled" then return "cancelled"
    if transportState = "timeout" then return "timeout"
    if transportState <> "finished" or statusCode < 100 or statusCode > 599 then return "transport_error"
    if statusCode >= 200 and statusCode < 300 then return "ok"
    if statusCode = 408 then return "timeout"
    if statusCode = 401 or statusCode = 403 then return "unauthorized"
    if statusCode = 429 or statusCode = 503 then return "unavailable"
    return "http_error"
end function

function DiagnosticsCanRetry(resultKind as String, attemptsMade as Integer, idempotent as Boolean) as Boolean
    if not idempotent or attemptsMade <> 1 then return false
    return resultKind = "timeout" or resultKind = "unavailable" or resultKind = "transport_error"
end function

function DiagnosticsOneOf(value as Dynamic, allowed as Object, fallback as String) as String
    if type(value) <> "String" and type(value) <> "roString" then return fallback
    for each choice in allowed
        if choice = value then return choice
    end for
    return fallback
end function

function DiagnosticsMetric(value as Dynamic, limit as Integer) as Integer
    kind = type(value)
    if kind <> "Integer" and kind <> "LongInteger" and kind <> "Float" and kind <> "Double" and kind <> "roInt" and kind <> "roFloat" and kind <> "roDouble" then return -1
    if value >= 0 and value <= limit then return Int(value)
    return -1
end function

function DiagnosticsOperation(eventKind as String, resultKind as String, statusCode as Integer, elapsedMs as Integer) as Dynamic
    kind = DiagnosticsOneOf(eventKind, ["http", "authentication", "renewal", "catalog", "catalog_live"], "")
    result = DiagnosticsOneOf(resultKind, ["ok", "timeout", "cancelled", "partial", "unauthorized", "http_error", "transport_error", "invalid_response", "unavailable"], "")
    if kind = "" or result = "" then return invalid
    if kind <> "http" or statusCode < 100 or statusCode > 599 then statusCode = 0
    return {kind: kind, result: result, status: statusCode, duration_ms: DiagnosticsMetric(elapsedMs, 900000)}
end function

function DiagnosticsSignedError(value as Dynamic) as Dynamic
    if type(value) <> "Integer" and type(value) <> "roInt" then return invalid
    if value < -999999999 or value > 999999999 then return invalid
    return value
end function

function DiagnosticsPlayback(snapshot as Dynamic) as Dynamic
    if type(snapshot) <> "roAssociativeArray" then return invalid
    return {
        kind: "playback"
        result: DiagnosticsOneOf(snapshot.state, ["none", "buffering", "playing", "paused", "finished", "stopped", "stopping", "closed", "error"], "unknown")
        mode: DiagnosticsOneOf(snapshot.mode, ["live", "vod"], "unknown")
        attempt: DiagnosticsMetric(snapshot.attempt, 2147483647)
        elapsed_ms: DiagnosticsMetric(snapshot.elapsed_ms, 2147483647)
        buffer_pct: DiagnosticsMetric(snapshot.buffer_pct, 100)
        position_s: DiagnosticsMetric(snapshot.position_s, 8640000)
        error_code: DiagnosticsSignedError(snapshot.error_code)
        download_ms: DiagnosticsMetric(snapshot.download_ms, 900000)
        download_successes: DiagnosticsMetric(snapshot.download_successes, 2147483647)
        download_failures: DiagnosticsMetric(snapshot.download_failures, 2147483647)
        audio_format: DiagnosticsOneOf(snapshot.audio_format, ["aac", "ac3", "eac3", "mp3", "opus", "vorbis", "flac", "pcm"], "unknown")
        video_format: DiagnosticsOneOf(snapshot.video_format, ["avc", "hevc", "hevc_b", "mpeg2", "mpeg4_10b", "mpeg4_15", "vp8", "vp9", "av1"], "unknown")
    }
end function

sub DiagnosticsPublish(row as Dynamic)
    if row = invalid or m.global = invalid then return
    if not m.global.HasField("xprDiagnosticEvent") then return
    ' Reloj común a Main, SceneGraph y Tasks. No es tiempo de pared.
    row.uptime_s = UpTime(0)
    m.global.xprDiagnosticEvent = row
end sub

sub DiagnosticsEmit(eventKind as String, resultKind as String, statusCode as Integer, elapsedMs as Integer)
    DiagnosticsPublish(DiagnosticsOperation(eventKind, resultKind, statusCode, elapsedMs))
end sub

sub DiagnosticsEmitPlayback(snapshot as Object)
    DiagnosticsPublish(DiagnosticsPlayback(snapshot))
end sub

sub DiagnosticsEmitNetwork(link as String, online as Boolean)
    result = "offline"
    if online then result = "online"
    DiagnosticsPublish({kind: "network", result: result, link: DiagnosticsOneOf(link, ["WiFiConnection", "WiredConnection"], "unknown")})
end sub

sub DiagnosticsAppend(model as Object, row as Object)
    kind = row.kind
    if DiagnosticsOneOf(kind, ["network", "http", "authentication", "renewal", "catalog", "catalog_live", "playback"], "") = "" then return
    old = model.latest[kind]
    model.latest[kind] = row
    if kind = "playback" and old <> invalid
        ' El progreso actual queda disponible sin inundar la cronología.
        if old.attempt = row.attempt and old.result = row.result and old.download_failures = row.download_failures then return
    end if
    if kind = "network" and old <> invalid
        if old.result = row.result and old.link = row.link then return
    end if
    if model.events.Count() >= 32 then model.events.Shift()
    model.events.Push(row)
end sub
