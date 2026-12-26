sub SetupSettingsDiagnostics()
    m.diagnosticModel = {latest: {}, events: []}
    m.diagnosticDialog = invalid
    m.diagnosticDetails = false
    if m.global <> invalid and m.global.HasField("xprDiagnosticEvent")
        m.global.ObserveFieldScoped("xprDiagnosticEvent", "OnSettingsDiagnosticEvent")
    end if
end sub

sub OnSettingsDiagnosticEvent(event as Object)
    row = event.GetData()
    if type(row) = "roAssociativeArray" then DiagnosticsAppend(m.diagnosticModel, row)
end sub

sub OpenSettingsDiagnostics()
    if m.diagnosticDialog <> invalid then return
    dialog = CreateObject("roSGNode", "StandardMessageDialog")
    m.diagnosticDialog = dialog
    m.diagnosticDetails = false
    dialog.title = "Diagnóstico de XuperTV"
    dialog.ObserveField("buttonSelected", "OnSettingsDiagnosticChoice")
    dialog.ObserveField("wasClosed", "OnSettingsDiagnosticClosed")
    RefreshSettingsDiagnostics()
    m.top.GetScene().dialog = dialog
end sub

sub OnSettingsDiagnosticChoice(event as Object)
    dialog = event.GetRoSGNode()
    if dialog = invalid or m.diagnosticDialog = invalid then return
    if not dialog.IsSameNode(m.diagnosticDialog) then return
    choice = event.GetData()
    if choice = 2
        dialog.close = true
        return
    end if
    if choice = 0 then m.diagnosticDetails = not m.diagnosticDetails
    RefreshSettingsDiagnostics()
end sub

sub OnSettingsDiagnosticClosed(event as Object)
    dialog = event.GetRoSGNode()
    if dialog = invalid or m.diagnosticDialog = invalid then return
    if not dialog.IsSameNode(m.diagnosticDialog) then return
    dialog.UnobserveField("buttonSelected")
    dialog.UnobserveField("wasClosed")
    m.diagnosticDialog = invalid
    if m.top.visible then m.top.SetFocus(true)
end sub

sub RefreshSettingsDiagnostics()
    m.diagnosticDialog.buttons = ["Detalle", "Actualizar", "Cerrar"]
    if m.diagnosticDetails
        m.diagnosticDialog.buttons = ["Resumen", "Actualizar", "Cerrar"]
        m.diagnosticDialog.message = SettingsDiagnosticDetails(m.diagnosticModel)
        return
    end if
    latest = m.diagnosticModel.latest
    text = "Red Roku (estado en caché, no mide latencia ni pérdida): sin dato"
    if latest.network <> invalid
        link = "enlace no identificado"
        if latest.network.link = "WiFiConnection" then link = "Wi-Fi"
        if latest.network.link = "WiredConnection" then link = "cable"
        connectivity = "sin Internet según Roku"
        if latest.network.result = "online" then connectivity = "Internet disponible según Roku"
        text = "Red Roku: " + link + ", " + connectivity
    end if
    text = text + Chr(10) + "Autenticación: " + DiagnosticResultLabel(latest.authentication)
    text = text + Chr(10) + "Renovación: " + DiagnosticResultLabel(latest.renewal)
    text = text + Chr(10) + "Catálogo Live (última categoría): " + DiagnosticResultLabel(latest.catalog_live)
    text = text + Chr(10) + "Otras operaciones de catálogo: " + DiagnosticResultLabel(latest.catalog)
    text = text + Chr(10) + "Última reproducción: " + DiagnosticResultLabel(latest.playback)
    text = text + Chr(10) + "Actualizar no inicia solicitudes. Sólo se conserva información temporal en memoria."
    m.diagnosticDialog.message = text
end sub

function DiagnosticResultLabel(row as Dynamic) as String
    if row = invalid then return "sin observación"
    labels = {
        ok: "operación completada"
        timeout: "se agotó el tiempo de espera"
        cancelled: "operación cancelada"
        partial: "carga parcial"
        unauthorized: "solicitud no autorizada"
        http_error: "respuesta HTTP no exitosa"
        transport_error: "transferencia interrumpida"
        invalid_response: "respuesta no válida"
        unavailable: "servicio ocupado o no disponible"
        buffering: "cargando"
        playing: "en reproducción"
        paused: "en pausa"
        stopped: "detenida"
        finished: "terminada"
        error: "error del reproductor"
        none: "sin reproducción activa"
    }
    answer = labels[row.result]
    if answer = invalid then return "no determinado"
    return answer
end function

function SettingsDiagnosticDetails(model as Object) as String
    text = "Eventos recientes · t = segundos desde el arranque del Roku"
    if model.events.Count() = 0 then return text + Chr(10) + "Sin eventos capturados."
    first = model.events.Count() - 5
    if first < 0 then first = 0
    for i = first to model.events.Count() - 1
        row = model.events[i]
        text = text + Chr(10) + "t=" + row.uptime_s.ToStr() + " " + row.kind + "/" + row.result
        if row.kind = "http"
            if row.status <> 0 then text = text + " HTTP " + row.status.ToStr()
            if row.duration_ms >= 0 then text = text + " " + row.duration_ms.ToStr() + " ms"
        else if row.kind = "playback" and row.attempt >= 0
            text = text + " #" + row.attempt.ToStr()
            if row.elapsed_ms >= 0 then text = text + " +" + row.elapsed_ms.ToStr() + " ms"
        end if
    end for
    playback = model.latest.playback
    if playback = invalid then return text
    text = text + Chr(10) + playback.mode + ": video " + playback.video_format + ", audio " + playback.audio_format
    if playback.position_s >= 0 then text = text + " · pos " + playback.position_s.ToStr() + " s"
    if playback.buffer_pct >= 0 then text = text + " · buffer " + playback.buffer_pct.ToStr() + "%"
    if playback.error_code <> invalid then text = text + " · error " + playback.error_code.ToStr()
    audioCheck = "no determinado"
    device = CreateObject("roDeviceInfo")
    if device <> invalid and playback.audio_format <> "unknown"
        capability = device.CanDecodeAudio({codec: playback.audio_format})
        audioCheck = DiagnosticCapability(capability)
    end if
    videoCheck = "no determinado"
    video = playback.video_format
    if video = "mpeg4_10b" or video = "mpeg4_15" then video = "avc"
    if video = "hevc_b" then video = "hevc"
    if device <> invalid and video <> "unknown"
        videoCheck = DiagnosticCapability(device.CanDecodeVideo({codec: video}))
    end if
    text = text + Chr(10) + "Capacidad consultada: audio " + audioCheck + ", video " + videoCheck
    text = text + Chr(10) + "Descargas ok/error: " + DiagnosticCounter(playback.download_successes) + "/" + DiagnosticCounter(playback.download_failures)
    if playback.download_ms >= 0 then text = text + " · última descarga " + playback.download_ms.ToStr() + " ms"
    return text
end function

function DiagnosticCounter(count as Integer) as String
    if count < 0 then return "?"
    return count.ToStr()
end function

function DiagnosticCapability(report as Dynamic) as String
    if type(report) <> "roAssociativeArray" then return "no determinado"
    if report.result = true then return "compatible con el perfil consultado"
    if report.result = false then return "no compatible con el perfil consultado"
    return "no determinado"
end function
