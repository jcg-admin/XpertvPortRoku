function BuildSettingsConnectionPresentation(linked as Dynamic, online as Dynamic) as Object
    status = "no disponible"
    if online = true then status = "con conexión"
    if online = false then status = "sin conexión"
    localPrefix = ""
    if linked = true then localPrefix = "Red local: con enlace. "
    if linked = false then localPrefix = "Red local: sin enlace. "
    return {
        networkText: localPrefix + "Internet (estado guardado por Roku): " + status + "."
        limitsText: "Sin pruebas directas: DNS · HTTP · CDN. Portal y reproductor: estados locales declarados."
    }
end function

function BuildSettingsRuntimeSnapshot(renewing as Dynamic, required as Dynamic, blocked as Dynamic, contextPresent as Dynamic, player as Dynamic, recentVod = invalid as Dynamic, recentLive = invalid as Dynamic) as Object
    ' Estados observados del propietario, no comprobaciones de conectividad.
    portal = "unobserved"
    if contextPresent = true then portal = "cached_context"
    if required = true then portal = "required"
    if renewing = true then portal = "renewing"
    if blocked = true then portal = "blocked"
    video = "unobserved"
    if player <> invalid
        if player.visible = true and player.requestGeneration <> invalid and player.requestGeneration = player.stateGeneration
            state = player.state
            for each allowed in ["playing","buffering","paused","stopped","closed","finished","error","loading","nocodec"]
                if state = allowed then video = allowed
            end for
        end if
    end if
    return {portal:portal, video:video, recentVod:SettingsRecentVodCode(recentVod), recentLive:SettingsRecentLiveCode(recentLive)}
end function

function SettingsRecentVodCode(value as Dynamic) as String
    if Type(value) <> "String" and Type(value) <> "roString" then return ""
    for each allowed in ["VOD-005:format","VOD-002:source_timeout","VOD-002:startup_timeout","VOD-002:buffering_timeout","VOD-002:unspecified"]
        if value = allowed then return allowed
    end for
    return ""
end function

function SettingsRecentLiveCode(value as Dynamic) as String
    if Type(value) <> "String" and Type(value) <> "roString" then return ""
    if value = "LIVE-003" then return value
    return ""
end function

function BuildSettingsRuntimeText(observation as Dynamic) as String
    portal = "Sin observación"
    video = "Sin observación de sesión visible vigente"
    recent = "sin observación"
    live = "sin observación"
    if Type(observation) = "roAssociativeArray"
        if observation.portal = "cached_context" then portal = "contexto técnico guardado; acceso no verificado"
        if observation.portal = "required" then portal = "renovación pendiente"
        if observation.portal = "renewing" then portal = "renovación en curso"
        if observation.portal = "blocked" then portal = "renovación bloqueada"
        state = observation.video
        if state = "playing" then video = "reproduciendo"
        if state = "buffering" then video = "en búfer"
        if state = "paused" then video = "pausado"
        if state = "stopped" or state = "closed" then video = "detenido"
        if state = "finished" then video = "finalizado"
        if state = "error" then video = "error indicado"
        if state = "loading" then video = "carga indicada"
        if state = "nocodec" then video = "incompatibilidad indicada"
        if SettingsRecentLiveCode(observation.recentLive) = "LIVE-003" then live = "fallo terminal de recuperación"
        code = SettingsRecentVodCode(observation.recentVod)
        if code = "VOD-005:format" then recent = "incompatibilidad indicada"
        if code = "VOD-002:source_timeout" then recent = "tiempo agotado al resolver fuente"
        if code = "VOD-002:startup_timeout" then recent = "tiempo agotado al iniciar"
        if code = "VOD-002:buffering_timeout" then recent = "tiempo agotado durante búfer"
        if code = "VOD-002:unspecified" then recent = "error sin etapa determinada"
    end if
    return "Portal: " + portal + Chr(10) + "Reproductor (estado declarado): " + video + Chr(10) + "CDN: Sin observación directa." + Chr(10) + "Último VOD (observación previa): " + recent + "." + Chr(10) + "Último Live (observación previa): " + live + "."
end function
