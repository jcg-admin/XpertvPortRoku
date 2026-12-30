function BuildSettingsConnectionPresentation(linked as Dynamic, online as Dynamic) as Object
    status = "no disponible"
    if online = true then status = "con conexión"
    if online = false then status = "sin conexión"
    localPrefix = ""
    if linked = true then localPrefix = "Red local: con enlace. "
    if linked = false then localPrefix = "Red local: sin enlace. "
    return {
        networkText: localPrefix + "Internet (estado guardado por Roku): " + status + "."
        limitsText: "Sin observación directa: DNS · HTTP · PortalCore · CDN · Reproductor."
    }
end function

function BuildSettingsRuntimeSnapshot(renewing as Dynamic, required as Dynamic, blocked as Dynamic, contextPresent as Dynamic, player as Dynamic) as Object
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
    return {portal:portal, video:video}
end function

function BuildSettingsRuntimeText(observation as Dynamic) as String
    portal = "Sin observación"
    video = "Sin observación de sesión visible vigente"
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
    end if
    return "Portal: " + portal + Chr(10) + "Reproductor (estado declarado): " + video + Chr(10) + "CDN: Sin observación directa."
end function
