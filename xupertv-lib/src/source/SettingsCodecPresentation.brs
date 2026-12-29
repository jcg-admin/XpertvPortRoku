' Presenta el estado informado, sin consultar el dispositivo ni el registro.
function BuildSettingsCodecGuidance(avc as Dynamic, hevc as Dynamic) as Object
    if avc = true and hevc = true
        return {color:"0x34D399FF", text:"Roku informó compatibilidad H.264/H.265; el perfil y transporte real pueden variar.", alternativeNote:""}
    else if avc = true and hevc = false
        return {color:"0x34D399FF", text:"H.264 compatible para reproducción directa. Perfil HEVC probado: no compatible.", alternativeNote:"Si existe otra variante H.264 compatible, puedes seleccionarla para reproducción directa."}
    else if avc = false and hevc = true
        return {color:"0x34D399FF", text:"Perfil HEVC probado: compatible. Perfil H.264 probado: no compatible.", alternativeNote:""}
    else if avc = invalid or hevc = invalid
        return {color:"0x94A3B8FF", text:"No se pudo determinar la compatibilidad de video.", alternativeNote:""}
    end if
    return {color:"0xFF5A6EFF", text:"El Roku informó incompatibilidad con los perfiles H.264 y HEVC probados; otros formatos o perfiles pueden variar.", alternativeNote:""}
end function

' La tabla Roku especifica capacidad de familia; no acredita el SKU regional.
function SettingsDocumentedFamily(info as Object) as String
    name = LCase(SafeStr(info.modelName).Trim())
    if name = "roku express 4k" or name = "express 4k"
        return "Familia Express 4K: hasta 4K/60 (ref.)"
    end if
    if name = "roku express 4k+" or name = "express 4k+"
        return "Familia Express 4K+: hasta 4K/60 (ref.)"
    end if
    for each identifier in [info.model, info.modelNumber]
        model = UCase(SafeStr(identifier).Trim())
        if model = "3940X" or model = "3941X" or model = "3940X2" or model = "3941X2" or model = "3942X2"
            return "Familia Express 4K: hasta 4K/60 (ref.)"
        end if
        if model = "3900X" or model = "3930X" or model = "3930EU"
            return "Familia Express: hasta 1080p (ref.)"
        end if
    end for
    return "Capacidad máxima: no determinada"
end function

function SettingsReportedText(value as Dynamic) as String
    text = SafeStr(value).Trim()
    if text = "" then return "No determinado"
    return text
end function

function BuildSettingsDevicePresentation(info as Dynamic, graphicsMode as Dynamic) as String
    if info = invalid then info = {}
    model = SafeStr(info.modelName).Trim()
    if model = "" then model = "Roku"
    identifier = SafeStr(info.modelNumber).Trim()
    if identifier = "" then identifier = SafeStr(info.model).Trim()
    if identifier <> "" then model = model + " [" + identifier + "]"
    result = "Modelo: " + model + "   ·   Roku OS: " + SettingsReportedText(info.os)
    result = result + Chr(10) + "Salida de video actual: " + SettingsReportedText(info.videoMode)
    result = result + "   ·   Interfaz Roku: " + SettingsReportedText(graphicsMode)
    result = result + Chr(10) + SettingsDocumentedFamily(info)
    result = result + "   ·   HEVC 4K (consulta): Main " + HardwareSupportStatusText(info.hevcMain4k)
    return result + " · Main 10 " + HardwareSupportStatusText(info.hevcMain10)
end function
