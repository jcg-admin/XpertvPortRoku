' Presenta el estado informado, sin consultar el dispositivo ni el registro.
function BuildSettingsCodecGuidance(avc as Dynamic, hevc as Dynamic) as Object
    text = "Consulta general: H.264 " + HardwareSupportStatusText(avc) + " · HEVC " + HardwareSupportStatusText(hevc)
    text = text + ". No confirma una fuente concreta ni su perfil."
    color = "0x34D399FF"
    alternativeNote = ""
    if avc = true and hevc = false
        alternativeNote = "Si existe otra variante H.264 compatible, puedes seleccionarla para reproducción directa."
    end if
    if avc = invalid or hevc = invalid
        color = "0x94A3B8FF"
    else if avc = false and hevc = false
        color = "0xFF5A6EFF"
    end if
    return {color:color, text:text, alternativeNote:alternativeNote}
end function

' La tabla Roku especifica capacidad de familia; no acredita el SKU regional.
function SettingsDocumentedFamily(info as Object) as String
    family = ""
    for each identifier in [info.model, info.modelNumber]
        model = UCase(SettingsReportedText(identifier))
        detected = ""
        if model = "3940X" then detected = "Familia Express 4K: hasta 4K/60 (ref.)"
        if model = "3941X" or model = "3940X2" or model = "3941X2" then detected = "Familia Express 4K+: hasta 4K/60 (ref.)"
        if model = "3900X" or model = "3930X" or model = "3930EU" then detected = "Familia Express: hasta 1080p (ref.)"
        if detected <> ""
            if family <> "" and family <> detected then return "Capacidad máxima: no determinada"
            family = detected
        end if
    end for
    if family <> "" then return family
    name = LCase(SettingsReportedText(info.modelName))
    if name = "roku express 4k" or name = "express 4k"
        return "Familia Express 4K: hasta 4K/60 (ref.)"
    end if
    if name = "roku express 4k+" or name = "express 4k+"
        return "Familia Express 4K+: hasta 4K/60 (ref.)"
    end if
    if name = "roku express" or name = "express" then return "Familia Express: hasta 1080p (ref.)"
    return "Capacidad máxima: no determinada"
end function

function SettingsReportedText(value as Dynamic) as String
    if Type(value) <> "String" and Type(value) <> "roString" then return "No determinado"
    text = value.Trim()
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
    result += Chr(10) + "HEVC 1080p (consulta): Main " + HardwareSupportStatusText(info.hevcMain1080)
    result += " · Main 10 " + HardwareSupportStatusText(info.hevcMain10At1080) + " · nivel 4.1"
    result += Chr(10) + "HEVC 4K (consulta): Main " + HardwareSupportStatusText(info.hevcMain4k)
    result += " · Main 10 " + HardwareSupportStatusText(info.hevcMain10) + " · nivel 5.1"
    return result + Chr(10) + "No prueba una fuente concreta ni una reproducción efectiva."
end function
