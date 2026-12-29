function BuildDebugStatusHeader(channelVersion as String, kitVersion as Dynamic) as String
    versionSuffix = ""
    if kitVersion <> invalid then versionSuffix = " v" + CoerceInteger(kitVersion).ToStr()
    return "Versión del canal: " + channelVersion + Chr(10) + "Modo:               auto-activado (paquete local" + versionSuffix + ")" + Chr(10)
end function

function AppendVodDiagnostic(previous as Dynamic, formatError as Boolean, detail as Dynamic) as Object
    allowed = ["VOD-005:format", "VOD-002:source_timeout", "VOD-002:startup_timeout", "VOD-002:buffering_timeout", "VOD-002:unspecified"]
    entry = "VOD-002:unspecified"
    if formatError
        entry = "VOD-005:format"
    else if Type(detail) = "String" or Type(detail) = "roString"
        if detail = "vod_timeout_portal" then entry = "VOD-002:source_timeout"
        if detail = "vod_timeout_startup" then entry = "VOD-002:startup_timeout"
        if detail = "vod_timeout_buffering" then entry = "VOD-002:buffering_timeout"
    end if
    history = []
    if Type(previous) = "roArray"
        first = previous.Count() - 7
        if first < 0 then first = 0
        for idx = first to previous.Count() - 1
            saved = previous[idx]
            if Type(saved) = "String" or Type(saved) = "roString"
                for each code in allowed
                    if saved = code then history.Push(code)
                end for
            end if
        end for
    end if
    history.Push(entry)
    return history
end function
