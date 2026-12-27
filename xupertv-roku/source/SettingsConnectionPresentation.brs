function BuildSettingsConnectionPresentation(hasSample as Boolean, online as Dynamic) as Object
    status = "no disponible"
    if hasSample
        if online
            status = "con conexión"
        else
            status = "sin conexión"
        end if
    end if
    return {
        networkText: "Internet (estado guardado por Roku): " + status + "."
        limitsText: "Sin observación directa: DNS · HTTP · PortalCore · CDN · Reproductor."
    }
end function
