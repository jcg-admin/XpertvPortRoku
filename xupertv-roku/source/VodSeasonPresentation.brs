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

function IsAvailableVodSeasonRow(row as Object) as Boolean
    restrictionType = Type(row.restricted)
    lockType = Type(row.isLock)
    if restrictionType = "roAssociativeArray" or restrictionType = "roArray" then return false
    if lockType = "roAssociativeArray" or lockType = "roArray" then return false
    return not IsLocked(row)
end function

sub MergeVodSeasonDirectory(groups as Object, directory as Object, currentId as String)
    seen = {}
    seen.SetModeCaseSensitive()
    keyCounts = {}
    initialCount = groups.Count()
    for each descriptor in directory
        if Type(descriptor) = "roAssociativeArray" and HasPlayableEpisodeId(descriptor.contentId) and HasPlayableEpisodeId(descriptor.seasonNumber) and IsAvailableVodSeasonRow(descriptor)
            key = SafeStr(descriptor.seasonNumber)
            if keyCounts[key] = invalid then keyCounts[key] = 0
            keyCounts[key] += 1
        end if
    end for
    for each descriptor in directory
        if Type(descriptor) = "roAssociativeArray" and HasPlayableEpisodeId(descriptor.contentId) and IsAvailableVodSeasonRow(descriptor)
            seasonId = SafeStr(descriptor.contentId)
            if not seen.DoesExist(seasonId)
                seen[seasonId] = true
                key = ""
                if HasPlayableEpisodeId(descriptor.seasonNumber) then key = SafeStr(descriptor.seasonNumber)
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
            end if
        end if
    end for
end sub
