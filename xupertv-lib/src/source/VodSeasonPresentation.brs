function BuildVodSeasonGroups(episodes as Object, seasonKeyFor as Dynamic) as Object
    groups = []
    positions = {}
    positions.SetModeCaseSensitive()
    for each ep in episodes
        key = NormalizeVodSeasonKey(seasonKeyFor(ep))
        parent = VodEpisodeDeclaredSeasonId(ep)
        mapKey = FormatJson([key,parent])
        idxValue = positions[mapKey]
        if idxValue = invalid
            label = "Episodios"
            if key <> "" then label = "Temporada " + key
            group = {key:key,name:label,episodes:[]}
            if parent <> "" then group.declaredSeasonId = parent
            groups.Push(group)
            idxValue = groups.Count() - 1
            positions[mapKey] = idxValue
        end if
        groups[idxValue].episodes.Push(ep)
    end for
    for each group in groups
        OrderVisibleVodEpisodes(group.episodes)
    end for
    return groups
end function

sub MergeVodSeasonDirectory(groups as Object, directory as Object, currentId as String, validId as Dynamic, admitRow as Dynamic)
    seen = {}
    seen.SetModeCaseSensitive()
    directoryIds = {}
    directoryIds.SetModeCaseSensitive()
    directoryNumbers = {}
    directoryNumbers.SetModeCaseSensitive()
    numberConflicts = {}
    numberConflicts.SetModeCaseSensitive()
    directoryPairs = {}
    directoryPairs.SetModeCaseSensitive()
    directoryKeyCounts = {}
    directoryKeyCounts.SetModeCaseSensitive()
    for each descriptor in directory
        if Type(descriptor) = "roAssociativeArray" and validId(descriptor.contentId)
            directoryId = SafeStr(descriptor.contentId)
            directoryIds[directoryId] = true
            if validId(descriptor.seasonNumber)
                directoryKey = NormalizeVodSeasonKey(SafeStr(descriptor.seasonNumber))
                if directoryNumbers[directoryId] <> invalid and directoryNumbers[directoryId] <> directoryKey then numberConflicts[directoryId] = true
                directoryNumbers[directoryId] = directoryKey
                pairKey = FormatJson([directoryId,directoryKey])
                if not directoryPairs.DoesExist(pairKey)
                    directoryPairs[pairKey] = true
                    if directoryKeyCounts[directoryKey] = invalid then directoryKeyCounts[directoryKey] = 0
                    directoryKeyCounts[directoryKey] += 1
                end if
            end if
        end if
    end for
    accepted = []
    initialCount = groups.Count()
    for each descriptor in directory
        if Type(descriptor) = "roAssociativeArray" and validId(descriptor.contentId) and admitRow(descriptor)
            seasonId = SafeStr(descriptor.contentId)
            if not seen.DoesExist(seasonId)
                seen[seasonId] = true
                key = ""
                if validId(descriptor.seasonNumber)
                    key = NormalizeVodSeasonKey(SafeStr(descriptor.seasonNumber))
                end if
                if numberConflicts[seasonId] = true then key = ""
                accepted.Push({seasonId:seasonId, key:key})
            end if
        end if
    end for
    for each descriptor in accepted
        seasonId = descriptor.seasonId
        key = descriptor.key
        matched = invalid
        ownerMatches = 0
        for each group in groups
            if numberConflicts[seasonId] = true then exit for
            if group.seasonId = invalid and group.declaredSeasonId = seasonId
                ' El identificador declarado podría ser de la serie completa.
                ' No atribuir un número contradictorio a este directorio.
                if key = "" or group.key = "" or group.key = key
                    matched = group
                    ownerMatches += 1
                end if
            end if
        end for
        if ownerMatches <> 1 then matched = invalid
        ' El ID de la ficha sólo es un ámbito de serie cuando no aparece
        ' en el directorio. El número debe identificar una sola temporada.
        rootMatch = false
        if matched = invalid and ownerMatches = 0 and currentId <> "" and not directoryIds.DoesExist(currentId) and key <> "" and directoryKeyCounts[key] = 1
            for each group in groups
                if group.seasonId = invalid and group.declaredSeasonId = currentId and group.key = key
                    matched = group
                    rootMatch = true
                    exit for
                end if
            end for
        end if
        for each group in groups
            if matched <> invalid or numberConflicts[seasonId] = true then exit for
            if group.seasonId = invalid and group.declaredSeasonId = invalid
                if (key <> "" and directoryKeyCounts[key] = 1 and group.key = key) or (seasonId = currentId and group.key = "" and initialCount = 1)
                    matched = group
                    exit for
                end if
            end if
        end for
        if matched = invalid
            label = "Temporada sin número"
            if key <> "" then label = "Temporada " + key
            groups.Push({key:key, name:label, seasonId:seasonId, episodes:[], loaded:false})
        else
            if (matched.declaredSeasonId = seasonId or rootMatch) and key <> "" and directoryKeyCounts[key] = 1 and matched.key = key
                ' Sólo el número inequívoco del directorio puede completar
                ' la fila que ya tiene el propietario explícito.
                for idx = groups.Count() - 1 to 0 step -1
                    anonymous = groups[idx]
                    if anonymous.seasonId = invalid and anonymous.declaredSeasonId = invalid and anonymous.key = key
                        MergeVodSeasonEpisodeRows(matched.episodes,anonymous.episodes,validId)
                        groups.Delete(idx)
                    end if
                end for
                OrderVisibleVodEpisodes(matched.episodes)
            end if
            matched.seasonId = seasonId
            matched.loaded = true
            if matched.key = "" and key <> ""
                matched.key = key
                matched.name = "Temporada " + key
            end if
        end if
    end for
    if directoryIds.Count() > 0
        ' El directorio aporta propietarios concretos. No usar un padre
        ' alternativo para capítulos que no pudieron vincularse.
        for each group in groups
            if group.seasonId = invalid then group.ownerUnresolved = true
        end for
    end if
end sub

function AdmitVodEpisodes(rows as Object, series as Object, validId as Dynamic, admitRow as Dynamic, imageFor as Dynamic, detail = invalid as Dynamic, parentDetail = invalid as Dynamic) as Object
    episodes = []
    ' Las fuentes de respaldo provienen exclusivamente de los padres
    ' admitidos para esta solicitud; nunca de otra fila de catálogo.
    fallbacks = []
    seen = {}
    seen.SetModeCaseSensitive()
    parents = [{row:detail,kind:"season-fallback"},{row:parentDetail,kind:"title-fallback"},{row:series,kind:"series-fallback"}]
    for each parent in parents
        if Type(parent.row) = "roAssociativeArray" and admitRow(parent.row)
            art = imageFor(parent.row)
            if art <> "" and not seen.DoesExist(art)
                seen[art] = true
                fallbacks.Push({fileUrl:art,fileType:parent.kind})
            end if
        end if
    end for
    for each episode in rows
        if Type(episode) = "roAssociativeArray" and validId(episode.contentId) and admitRow(episode)
            projected = {}
            projected.Append(episode)
            own = imageFor(episode)
            projected._episodeArtworkInherited = own = ""
            if own = "" and fallbacks.Count() > 0 then projected.posterUrl = fallbacks[0].fileUrl
            if fallbacks.Count() > 0
                candidates = []
                if Type(episode.posterList) = "roArray"
                    ' Reservar hasta tres entradas al final sin aumentar
                    ' el presupuesto preexistente de 64 filas inspeccionadas.
                    for each candidate in episode.posterList
                        if candidates.Count() >= 64 - fallbacks.Count() then exit for
                        candidates.Push(candidate)
                    end for
                end if
                for each fallback in fallbacks
                    if fallback.fileUrl <> own and fallback.fileUrl <> projected.posterUrl then candidates.Push(fallback)
                end for
                if candidates.Count() > 0 then projected.posterList = candidates
            end if
            episodes.Push(projected)
        end if
    end for
    return episodes
end function

function IsRecognizableVodEpisodeList(rows as Object, validId as Dynamic, validRestrictions as Dynamic) as Boolean
    if rows.Count() = 0 then return true
    for each episode in rows
        if Type(episode) = "roAssociativeArray" and validId(episode.contentId) and validRestrictions(episode) then return true
    end for
    return false
end function

function VodSeasonNumericSortKey(group as Object) as String
    text = SafeStr(group.key).Trim()
    for i = 1 to Len(text)
        if Instr(1, "0123456789", Mid(text, i, 1)) = 0 then return ""
    end for
    while Len(text) > 1 and Left(text, 1) = "0"
        text = Mid(text, 2)
    end while
    return text
end function

function VodSeasonComesBefore(candidate as Object, previous as Object) as Boolean
    candidateNumber = VodSeasonNumericSortKey(candidate)
    previousNumber = VodSeasonNumericSortKey(previous)
    if candidateNumber = "" then return false
    if previousNumber = "" then return true
    if Len(candidateNumber) <> Len(previousNumber) then return Len(candidateNumber) < Len(previousNumber)
    return candidateNumber < previousNumber
end function

sub OrderVisibleVodSeasons(groups as Object)
    ' Orden numérico estable; los rótulos sin número conservan su orden.
    for i = 1 to groups.Count() - 1
        candidate = groups[i]
        j = i - 1
        while j >= 0
            if not VodSeasonComesBefore(candidate, groups[j]) then exit while
            groups[j + 1] = groups[j]
            j -= 1
        end while
        groups[j + 1] = candidate
    end for
end sub

function VodEpisodeOrderKey(episode as Object) as String
    for each field in ["episodeNumber", "episode", "episodeNum", "episodeNo", "seriesEpisode", "seriesNumber"]
        value = episode[field]
        kind = LCase(Type(value))
        if kind = "string" or kind = "rostring" or kind = "integer" or kind = "roint" or kind = "longinteger" or kind = "rolonginteger"
            text = SafeStr(value).Trim()
            if text <> "" and text <> SafeStr(episode.contentId)
                number = VodSeasonNumericSortKey({key:text})
                if number <> "" then return number
            end if
        end if
    end for
    return ""
end function

sub OrderVisibleVodEpisodes(episodes as Object)
    ' Ordenar referencias de episodios admitidos, nunca sustituir sus IDs.
    for i = 1 to episodes.Count() - 1
        candidate = episodes[i]
        candidateKey = {key:VodEpisodeOrderKey(candidate)}
        j = i - 1
        while j >= 0
            if not VodSeasonComesBefore(candidateKey, {key:VodEpisodeOrderKey(episodes[j])}) then exit while
            episodes[j + 1] = episodes[j]
            j -= 1
        end while
        episodes[j + 1] = candidate
    end for
end sub

function ResolveVodEpisodeNeighbor(season as Dynamic, contentId as String, seriesId as String, direction as Integer, validId as Dynamic, admitRow as Dynamic) as Dynamic
    if Type(season) <> "roAssociativeArray" or season.loaded <> true then return invalid
    if not validId(season.seasonId) or SafeStr(season.seasonId) <> seriesId or not validId(contentId) then return invalid
    if direction <> -1 and direction <> 1 then return invalid
    if Type(season.episodes) <> "roArray" then return invalid
    index = -1
    for i = 0 to season.episodes.Count() - 1
        row = season.episodes[i]
        if Type(row) = "roAssociativeArray" and validId(row.contentId) and SafeStr(row.contentId) = contentId
            if index >= 0 or not admitRow(row) then return invalid
            index = i
        end if
    end for
    if index < 0 then return invalid
    targetIndex = index + direction
    if targetIndex < 0 or targetIndex >= season.episodes.Count() then return invalid
    target = season.episodes[targetIndex]
    if Type(target) <> "roAssociativeArray" or not validId(target.contentId) or not admitRow(target) then return invalid
    targetId = SafeStr(target.contentId)
    if targetId = contentId then return invalid
    count = 0
    for each row in season.episodes
        if Type(row) = "roAssociativeArray" and validId(row.contentId) and SafeStr(row.contentId) = targetId then count += 1
    end for
    if count <> 1 then return invalid
    return {item:target,index:targetIndex}
end function

function ResolveVodSeriesNeighbor(seasons as Object, seasonIndex as Integer, contentId as String, seriesId as String, direction as Integer, validId as Dynamic, admitRow as Dynamic) as Dynamic
    if seasonIndex < 0 or seasonIndex >= seasons.Count() then return invalid
    source = seasons[seasonIndex]
    same = ResolveVodEpisodeNeighbor(source, contentId, seriesId, direction, validId, admitRow)
    if same <> invalid
        same.seasonIndex = seasonIndex
        same.seriesId = seriesId
        return same
    end if
    if source.loaded <> true or SafeStr(source.seasonId) <> seriesId or not validId(seriesId) then return invalid
    if direction <> 1 and direction <> -1 then return invalid
    if Type(source.episodes) <> "roArray" or source.episodes.Count() = 0 then return invalid
    boundary = 0
    if direction = 1 then boundary = source.episodes.Count() - 1
    origin = source.episodes[boundary]
    if Type(origin) <> "roAssociativeArray" or not validId(origin.contentId) or SafeStr(origin.contentId) <> contentId or not admitRow(origin) then return invalid
    occurrences = 0
    for each row in source.episodes
        if Type(row) = "roAssociativeArray" and validId(row.contentId) and SafeStr(row.contentId) = contentId then occurrences += 1
    end for
    if occurrences <> 1 then return invalid
    targetSeasonIndex = seasonIndex + direction
    if targetSeasonIndex < 0 or targetSeasonIndex >= seasons.Count() then return invalid
    targetSeason = seasons[targetSeasonIndex]
    targetSeries = SafeStr(targetSeason.seasonId)
    if not validId(targetSeason.seasonId) or targetSeries = seriesId then return invalid
    sourceNumber = VodSeasonNumericSortKey(source)
    targetNumber = VodSeasonNumericSortKey(targetSeason)
    if sourceNumber = "" or targetNumber = "" or Len(sourceNumber) > 5 or Len(targetNumber) > 5 then return invalid
    if Val(sourceNumber) < 1 or Val(targetNumber) < 1 or Val(targetNumber) <> Val(sourceNumber) + direction then return invalid
    sourceCount = 0 : targetCount = 0 : sourceNumberCount = 0 : targetNumberCount = 0
    for each season in seasons
        if SafeStr(season.seasonId) = seriesId then sourceCount += 1
        if SafeStr(season.seasonId) = targetSeries then targetCount += 1
        number = VodSeasonNumericSortKey(season)
        if number = sourceNumber then sourceNumberCount += 1
        if number = targetNumber then targetNumberCount += 1
    end for
    if sourceCount <> 1 or targetCount <> 1 or sourceNumberCount <> 1 or targetNumberCount <> 1 then return invalid
    if targetSeason.loaded <> true
        if Type(targetSeason.episodes) <> "roArray" or targetSeason.episodes.Count() <> 0 then return invalid
        return {pending:true,seasonIndex:targetSeasonIndex,seriesId:targetSeries}
    end if
    if Type(targetSeason.episodes) <> "roArray" or targetSeason.episodes.Count() = 0 then return invalid
    targetIndex = 0
    if direction = -1 then targetIndex = targetSeason.episodes.Count() - 1
    target = targetSeason.episodes[targetIndex]
    if Type(target) <> "roAssociativeArray" or not validId(target.contentId) or not admitRow(target) then return invalid
    targetId = SafeStr(target.contentId)
    occurrences = 0
    for each row in targetSeason.episodes
        if Type(row) = "roAssociativeArray" and validId(row.contentId) and SafeStr(row.contentId) = targetId then occurrences += 1
    end for
    if occurrences <> 1 then return invalid
    return {item:target,index:targetIndex,seasonIndex:targetSeasonIndex,seriesId:targetSeries}
end function

function VodExplicitSeasonNumberMatches(row as Object, season as Object) as Boolean
    ' Sólo las variantes de número ya reconocidas por la agrupación.
    expected = VodSeasonNumericSortKey(season)
    for each field in ["seasonNumber", "season", "seasonNum", "seasonNo", "seriesNo"]
        value = row[field]
        if value <> invalid
            hasValue = true
            if Type(value) = "String" or Type(value) = "roString" then hasValue = value.Trim() <> ""
            if hasValue
                kind = LCase(Type(value))
                if kind <> "string" and kind <> "rostring" and kind <> "integer" and kind <> "roint" and kind <> "longinteger" and kind <> "rolonginteger" then return false
                ' Todas las variantes declaradas deben identificar la misma temporada.
                number = VodSeasonNumericSortKey({key:SafeStr(value)})
                if expected = "" or number = "" or number <> expected then return false
            end if
        end if
    end for
    return true
end function

function ResolveVodRawSeasonBoundary(rows as Object, season as Object, direction as Integer, validId as Dynamic, admitRow as Dynamic) as Dynamic
    if rows.Count() = 0 then return invalid
    ordered = []
    numbered = false
    unplacedRejected = false
    for each row in rows
        if Type(row) <> "roAssociativeArray" then return invalid
        if not VodExplicitSeasonNumberMatches(row, season) then return invalid
        parent = row.seriesContentId
        if parent <> invalid
            if not validId(parent)
                if Type(parent) <> "String" and Type(parent) <> "roString" then return invalid
                if parent.Trim() <> "" then return invalid
            else if SafeStr(parent) <> SafeStr(season.seasonId)
                return invalid
            end if
        end if
        orderKey = VodEpisodeOrderKey(row)
        if orderKey <> ""
            numbered = true
        else if not validId(row.contentId) or not admitRow(row)
            unplacedRejected = true
        end if
        ordered.Push(row)
    end for
    ' Una fila descartada sin posición no acredita que esté fuera del borde.
    if numbered and unplacedRejected then return invalid
    OrderVisibleVodEpisodes(ordered)
    index = 0
    if direction = -1 then index = ordered.Count() - 1
    edge = ordered[index]
    if not validId(edge.contentId) or not admitRow(edge) then return invalid
    edgeId = SafeStr(edge.contentId)
    edgeNumber = VodEpisodeOrderKey(edge)
    identityCount = 0
    numberCount = 0
    for each row in ordered
        if validId(row.contentId) and SafeStr(row.contentId) = edgeId then identityCount += 1
        if edgeNumber <> "" and VodEpisodeOrderKey(row) = edgeNumber then numberCount += 1
    end for
    if identityCount <> 1 or numberCount > 1 then return invalid
    return edgeId
end function


function NormalizeVodSeasonKey(value as String) as String
    number = VodSeasonNumericSortKey({key:value})
    if number <> "" then return number
    return value
end function

function VodEpisodeDeclaredSeasonId(row as Object) as String
    value = row.seriesContentId
    kind = LCase(Type(value))
    if kind <> "string" and kind <> "rostring" and kind <> "integer" and kind <> "roint" and kind <> "rointeger" and kind <> "longinteger" and kind <> "rolonginteger" then return ""
    ' Desempaquetar sólo enteros de tipo conocido antes de convertir.
    if kind = "roint" or kind = "rointeger"
        value = value.GetInt()
    else if kind = "rolonginteger"
        value = value.GetLongInt()
    end if
    id = value.ToStr()
    if id.Trim() = "" then return ""
    return id
end function


sub MergeVodSeasonEpisodeRows(target as Object,incoming as Object,validId as Dynamic)
    seen = {}
    seen.SetModeCaseSensitive()
    for each row in target
        if validId(row.contentId) then seen[SafeStr(row.contentId)] = true
    end for
    for each row in incoming
        if validId(row.contentId)
            id = SafeStr(row.contentId)
            if not seen.DoesExist(id)
                seen[id] = true
                target.Push(row)
            end if
        end if
    end for
end sub
