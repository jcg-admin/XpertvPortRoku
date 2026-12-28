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
