function BuildVodSeasonGroups(episodes as Object, seasonKeyFor as Dynamic) as Object
    groups = []
    positions = {}
    for each ep in episodes
        key = seasonKeyFor(ep)
        mapKey = key
        if mapKey = "" then mapKey = "__episodes"
        idxValue = positions[mapKey]
        if idxValue = invalid
            label = "Episodios"
            if key <> "" then label = "Temporada " + key
            groups.Push({ key: key, name: label, episodes: [] })
            idxValue = groups.Count() - 1
            positions[mapKey] = idxValue
        end if
        groups[idxValue].episodes.Push(ep)
    end for
    return groups
end function

sub MergeVodSeasonDirectory(groups as Object, directory as Object, currentId as String, validId as Dynamic, admitRow as Dynamic)
    seen = {}
    seen.SetModeCaseSensitive()
    keyCounts = {}
    accepted = []
    initialCount = groups.Count()
    for each descriptor in directory
        if Type(descriptor) = "roAssociativeArray" and validId(descriptor.contentId) and admitRow(descriptor)
            seasonId = SafeStr(descriptor.contentId)
            if not seen.DoesExist(seasonId)
                seen[seasonId] = true
                key = ""
                if validId(descriptor.seasonNumber)
                    key = SafeStr(descriptor.seasonNumber)
                    if keyCounts[key] = invalid then keyCounts[key] = 0
                    keyCounts[key] += 1
                end if
                accepted.Push({seasonId:seasonId, key:key})
            end if
        end if
    end for
    for each descriptor in accepted
        seasonId = descriptor.seasonId
        key = descriptor.key
        matched = invalid
        for each group in groups
            if group.seasonId = invalid
                if (key <> "" and keyCounts[key] = 1 and group.key = key) or (seasonId = currentId and group.key = "" and initialCount = 1)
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
            matched.seasonId = seasonId
            matched.loaded = true
            if matched.key = "" and key <> ""
                matched.key = key
                matched.name = "Temporada " + key
            end if
        end if
    end for
end sub

function AdmitVodEpisodes(rows as Object, series as Object, validId as Dynamic, admitRow as Dynamic, imageFor as Dynamic) as Object
    episodes = []
    for each episode in rows
        if Type(episode) = "roAssociativeArray" and validId(episode.contentId) and admitRow(episode)
            if imageFor(episode) = "" then episode.posterUrl = imageFor(series)
            episodes.Push(episode)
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
