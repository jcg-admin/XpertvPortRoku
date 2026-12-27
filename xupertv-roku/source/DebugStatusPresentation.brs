function BuildDebugStatusHeader(channelVersion as String, otaSource as Boolean, kitVersion as Dynamic) as String
    source = "paquete local"
    if otaSource then source = "GitHub OTA"
    versionSuffix = ""
    if kitVersion <> invalid then versionSuffix = " v" + CoerceInteger(kitVersion).ToStr()
    return "Versión del canal: " + channelVersion + Chr(10) + "Modo:               auto-activado (" + source + versionSuffix + ")" + Chr(10)
end function
