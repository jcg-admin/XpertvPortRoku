function BuildDebugStatusHeader(channelVersion as String, kitVersion as Dynamic) as String
    versionSuffix = ""
    if kitVersion <> invalid then versionSuffix = " v" + CoerceInteger(kitVersion).ToStr()
    return "Versión del canal: " + channelVersion + Chr(10) + "Modo:               auto-activado (paquete local" + versionSuffix + ")" + Chr(10)
end function
