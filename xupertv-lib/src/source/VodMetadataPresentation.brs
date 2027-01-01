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

function VodSynopsisText(value as Dynamic) as String
    kind = LCase(Type(value))
    if kind = "string" or kind = "rostring" then return value.Trim()
    if kind <> "roarray" then return ""
    result = ""
    for each part in value
        kind = LCase(Type(part))
        if kind = "string" or kind = "rostring"
            text = part.Trim()
            if text <> ""
                if result <> "" then result = result + " · "
                result = result + text
            end if
        end if
    end for
    return result
end function

function ChooseVodSynopsis(primary as Dynamic, secondary as Dynamic, isEpisode as Boolean, selection = invalid as Dynamic) as String
    preferredKeys = ["description"]
    if isEpisode then preferredKeys.Push("desc")
    ' Conserva la descripción del proveedor para el mismo título o episodio.
    ' Los campos son alias de contenido; no prometen un idioma.
    sources = [primary, secondary]
    for sourceIndex = 0 to sources.Count() - 1
        source = sources[sourceIndex]
        if Type(source) = "roAssociativeArray"
            for each key in preferredKeys
                text = VodSynopsisText(source[key])
                if text <> ""
                    if selection <> invalid
                        selection.chosen = key
                        selection.source = "detail"
                        if sourceIndex = 1 then selection.source = "catalog"
                    end if
                    return text
                end if
            end for
        end if
    end for
    keys = ["synopsis", "summary", "shortDescription", "introduce", "introduction", "plot", "programDesc", "brief", "story", "remark", "overview", "programUpdateContent"]
    for sourceIndex = 0 to sources.Count() - 1
        source = sources[sourceIndex]
        if Type(source) = "roAssociativeArray"
            for each key in keys
                text = VodSynopsisText(source[key])
                if text <> ""
                    if selection <> invalid
                        selection.chosen = key
                        selection.source = "detail"
                        if sourceIndex = 1 then selection.source = "catalog"
                    end if
                    return text
                end if
            end for
        end if
    end for
    return ""
end function

function BuildVodSynopsis(item as Object, data as Dynamic, isEpisode as Boolean, series as Dynamic, seriesData as Dynamic, provenance = invalid as Dynamic) as String
    if provenance <> invalid then provenance.fromSeries = false
    txt = ChooseVodSynopsis(data, item, isEpisode)
    if txt = "" and isEpisode
        txt = ChooseVodSynopsis(seriesData, series, false)
        if txt <> "" and provenance <> invalid then provenance.fromSeries = true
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
function LocalizeVodGenre(label as String) as String
    text = label.Trim()
    labels = {
        action: "Acción", accion: "Acción", adventure: "Aventuras"
        animation: "Animación", animacion: "Animación", comedy: "Comedia"
        crime: "Crimen", documentary: "Documental", family: "Familia"
        fantasy: "Fantasía", fantasia: "Fantasía", horror: "Terror"
        mystery: "Misterio", romance: "Romance", romantico: "Romántico"
        "science fiction": "Ciencia ficción", "science-fiction": "Ciencia ficción"
        "sci-fi": "Ciencia ficción", "ciencia ficcion": "Ciencia ficción"
        thriller: "Suspenso", war: "Bélico", western: "Western"
        history: "Historia", music: "Música", sports: "Deportes", drama: "Drama"
    }
    localized = labels[LCase(text)]
    if localized <> invalid then return localized
    return text
end function

function JoinVodGenres(values as Object) as String
    names = []
    for each value in values
        kind = LCase(Type(value))
        if kind = "string" or kind = "rostring"
            for each label in value.Split(",")
                localized = LocalizeVodGenre(label)
                if localized <> "" then names.Push(localized)
            end for
        end if
    end for
    return names.Join(" · ")
end function

function VodDisplayGenres(primary as Dynamic, secondary as Dynamic) as String
    ' Proyecta sólo etiquetas; no modifica los tags enviados al catálogo.
    for each source in [primary, secondary]
        if Type(source) = "roAssociativeArray"
            for each key in ["genres", "genre", "genreName", "categoryName", "tags"]
                value = source[key]
                kind = LCase(Type(value))
                if kind = "roarray"
                    if value.Count() = 0 then return ""
                    projected = JoinVodGenres(value)
                    if projected <> "" then return projected
                end if
                if (kind = "string" or kind = "rostring") and value.Trim() <> "" then return JoinVodGenres([value])
            end for
        end if
    end for
    return ""
end function

function VodExplicitDurationLabel(primary as Dynamic, secondary as Dynamic) as String
    ' Conserva únicamente duraciones con unidades reconocibles.
    for each source in [primary, secondary]
        if Type(source) = "roAssociativeArray"
            for each field in ["duration","timeLen","totalTime","playTime","length"]
                value = source[field]
                if GetInterface(value,"ifString") <> invalid
                    label = value.Trim()
                    length = Len(label)
                    if length = 5 or length = 8
                        valid = true
                        for index = 1 to length
                            c = Mid(label,index,1)
                            if index mod 3 = 0
                                if c <> ":" then valid = false
                            else if Instr(1,"0123456789",c) = 0
                                valid = false
                            end if
                        end for
                        first = Val(Left(label,2))
                        second = Val(Mid(label,4,2))
                        third = 0
                        if length = 8 then third = Val(Right(label,2))
                        if valid and first < 60 and second < 60 and third < 60 and first+second+third > 0 then return label
                    end if
                end if
            end for
        end if
    end for
    return ""
end function

function VodSecondaryLine(item as Object, data as Dynamic) as String
    out = ""
    year = VodTextValue(data, item, ["releaseYear", "year", "premiereYear", "publishYear", "releaseTime"])
    if Len(year) > 4 and Mid(year, 5, 1) = "-" then year = Left(year, 4)
    genre = VodDisplayGenres(data, item)
    for each value in [year, genre]
        if value <> ""
            if out <> "" then out = out + "  ·  "
            out = out + value
        end if
    end for
    return out
end function

function VodDetailTitle(item as Dynamic, detail as Dynamic, fallback = "Sin título" as String, seriesTitle = "" as String, seasonNumber = "" as String, episodeNumber = "" as String) as String
    if Type(item) = "roAssociativeArray"
        title = FirstVodTitleText(item, seriesTitle, seasonNumber, episodeNumber)
        if title <> "" then return title
    end if
    if Type(detail) = "roAssociativeArray"
        if Type(item) = "roAssociativeArray" and item.contentId <> invalid and detail.contentId <> invalid
            if FormatJson(item.contentId) <> FormatJson(detail.contentId) then return fallback
        end if
        title = FirstVodTitleText(detail, seriesTitle, seasonNumber, episodeNumber)
        if title <> "" then return title
    end if
    return fallback
end function
function FirstVodTitleText(source as Object, seriesTitle = "" as String, seasonNumber = "" as String, episodeNumber = "" as String) as String
    for each field in ["name", "title"]
        value = source[field]
        kind = LCase(Type(value))
        if kind = "string" or kind = "rostring"
            text = value.Trim()
            if text <> "" and text <> SafeStr(source.contentId) and not IsGeneratedVodEpisodeTitle(text, seriesTitle, seasonNumber, episodeNumber) then return text
        end if
    end for
    return ""
end function

function VodVisibleNumber(text as String, identity = invalid as Dynamic) as String
    text = text.Trim()
    if text = SafeStr(identity) then return ""
    for i = 1 to Len(text)
        if Instr(1, "0123456789", Mid(text, i, 1)) = 0 then return ""
    end for
    return text
end function

function CanonicalVodNumber(text as String) as String
    text = VodVisibleNumber(text)
    while Len(text) > 1 and Left(text, 1) = "0"
        text = Mid(text, 2)
    end while
    return text
end function

function VodSeriesTitleWithoutTechnicalSeason(title as String, seasonNumber as String) as String
    season = CanonicalVodNumber(seasonNumber)
    if season = "" then return title
    text = title.Trim()
    words = text.Split(" ")
    if words.Count() < 2 then return title
    suffix = words.Peek()
    if Len(suffix) < 2 or LCase(Left(suffix, 1)) <> "t" then return title
    if CanonicalVodNumber(Mid(suffix, 2)) <> season then return title
    return Left(text, Len(text) - Len(suffix)).Trim()
end function

function IsGeneratedVodEpisodeTitle(text as String, seriesTitle as String, seasonNumber as String, episodeNumber as String) as Boolean
    if seriesTitle = "" or seriesTitle = "Sin título" then return false
    season = CanonicalVodNumber(seasonNumber)
    episode = CanonicalVodNumber(episodeNumber)
    if season = "" or episode = "" then return false
    ' Sólo normalizar el código completo corroborado por la ficha. Un
    ' título de serie puede incluir ya el mismo sufijo técnico de temporada.
    prefixes = ["", seriesTitle.Trim() + " "]
    base = VodSeriesTitleWithoutTechnicalSeason(seriesTitle, season)
    if base <> seriesTitle and base <> "" then prefixes.Push(base + " ")
    for each prefix in prefixes
        if Left(text, Len(prefix)) = prefix
            code = Mid(text, Len(prefix) + 1)
            if Len(code) > 1 and LCase(Left(code, 1)) = "t"
                parts = Mid(code, 2).Split("_")
                if parts.Count() = 2
                    if CanonicalVodNumber(parts[0]) = season and CanonicalVodNumber(parts[1]) = episode then return true
                else if parts.Count() = 1 and prefix <> ""
                    ' Algunos capítulos repiten sólo el nombre padre y su
                    ' temporada. El número de episodio ya debe estar acreditado.
                    if CanonicalVodNumber(parts[0]) = season then return true
                end if
            end if
        end if
    end for
    return false
end function

function VodSeriesHeading(item as Object, detail as Dynamic) as String
    title = VodDetailTitle(item, detail)
    number = VodVisibleNumber(VodTextValue(detail, item, ["seasonNumber", "season", "seasonNum", "seasonNo"]))
    if number = "" then return title
    for each suffix in [" - Temporada " + number, " Temporada " + number]
        if Len(title) > Len(suffix) and Right(title, Len(suffix)) = suffix then return Left(title, Len(title) - Len(suffix)).Trim()
    end for
    return VodSeriesTitleWithoutTechnicalSeason(title, number)
end function
