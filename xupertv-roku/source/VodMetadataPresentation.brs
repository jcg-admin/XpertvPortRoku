function VodRawValue(primary as Dynamic, secondary as Dynamic, keys as Object) as Dynamic
    for each source in [primary, secondary]
        if source <> invalid
            for each key in keys
                value = source[key]
                if value <> invalid
                    if GetInterface(value, "ifArray") <> invalid then return value
                    if SafeStr(value) <> "" then return value
                end if
            end for
        end if
    end for
    return invalid
end function
function VodTextValue(primary as Dynamic, secondary as Dynamic, keys as Object) as String
    value = VodRawValue(primary, secondary, keys)
    if value = invalid then return ""
    if GetInterface(value, "ifArray") <> invalid
        out = ""
        for each part in value
            text = SafeStr(part)
            if text <> ""
                if out <> "" then out = out + " · "
                out = out + text
            end if
        end for
        return out
    end if
    return SafeStr(value)
end function

function BuildVodSynopsis(item as Object, data as Dynamic, isEpisode as Boolean, series as Dynamic, seriesData as Dynamic) as String
    synKeys = ["synopsis", "summary", "description", "introduce", "introduction", "plot", "programDesc", "brief", "story", "remark"]
    txt = VodTextValue(data, item, synKeys)
    if txt = "" and isEpisode
        txt = VodTextValue(seriesData, series, synKeys)
    end if
    if txt = ""
        vp = VodTextValue(data, item, ["viewPoint"])
        if Len(vp) > 12 then txt = vp
    end if
    if txt = ""
        srcDir = VodTextValue(data, item, ["director"])
        srcCast = VodTextValue(data, item, ["actorDisplay", "actors"])
        if srcDir <> "" or srcCast <> ""
            parts = []
            if srcDir <> "" then parts.Push("Dirección: " + srcDir)
            if srcCast <> "" then parts.Push("Reparto: " + srcCast)
            txt = parts[0]
            if parts.Count() > 1 then txt = txt + "  ·  " + parts[1]
        end if
    end if
    return txt
end function
function VodSecondaryLine(item as Object, data as Dynamic) as String
    out = ""
    year = VodTextValue(data, item, ["releaseYear", "year", "premiereYear", "publishYear", "releaseTime"])
    if Len(year) > 4 and Mid(year, 5, 1) = "-" then year = Left(year, 4)
    genre = VodTextValue(data, item, ["genres", "genre", "genreName", "categoryName", "tags"])
    duration = VodTextValue(data, item, ["duration", "timeLen", "totalTime", "playTime", "length"])
    for each value in [year, genre, duration]
        if value <> ""
            if out <> "" then out = out + "  ·  "
            out = out + value
        end if
    end for
    return out
end function
