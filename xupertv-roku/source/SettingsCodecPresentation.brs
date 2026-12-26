' Presenta el estado informado, sin consultar el dispositivo ni el registro.
function BuildSettingsCodecGuidance(avc as Dynamic, hevc as Dynamic) as Object
    if avc = true and hevc = true
        return {color:"0x34D399FF", text:"Esta TV puede reproducir películas y series H.264/H.265 compatibles.", needsBridgeNote:false}
    else if avc = true and hevc = false
        return {color:"0x34D399FF", text:"H.264 compatible para reproducción directa. Perfil HEVC probado: no compatible.", needsBridgeNote:true}
    else if avc = invalid or hevc = invalid
        return {color:"0x94A3B8FF", text:"No se pudo determinar la compatibilidad de video.", needsBridgeNote:false}
    end if
    return {color:"0xFF5A6EFF", text:"El Roku informó incompatibilidad con los perfiles H.264 y HEVC probados; otros formatos o perfiles pueden variar.", needsBridgeNote:false}
end function

function SettingsBridgeCodecNote(configured as Boolean) as String
    if configured then return "El Puente PC está configurado, pero su disponibilidad no se ha verificado."
    return "El Puente PC está desactivado. Si hay una variante H.264 compatible, puedes reproducirla sin PC."
end function
