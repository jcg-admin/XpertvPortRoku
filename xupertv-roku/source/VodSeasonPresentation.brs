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
