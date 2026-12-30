function VodFavoriteKind(item as Object) as String
    if item._historySeriesMode = true then return ""
    if not IsAvailableVodSeasonRow(item) then return ""
    if HomeHistoryVodContentId(item) = "" or VodFavoriteLabel(item) = "" then return ""
    if IsSeries(item) then return "series"
    return "movie"
end function

function VodFavoriteKey(item as Object) as String
    kind = VodFavoriteKind(item)
    if kind = "" then return ""
    return FormatJson([kind,HomeHistoryVodContentId(item)])
end function

sub LoadVodFavoriteRows(rows as Object)
    for each item in rows
        if Type(item) = "roAssociativeArray"
            kind = VodFavoriteKind(item)
            key = VodFavoriteKey(item)
            if key <> "" and kind = item._vodFavKind and m.vodFavs[key] = invalid and (item._historyScope = invalid or item._historyScope = CurrentWatchScope())
                m.vodFavList.Push(item)
                m.vodFavs[key] = item
            end if
        end if
    end for
end sub

function FavoriteVodRows(kind as String) as Object
    rows = []
    if m.favoritesPersistenceSuspended = true or m.favoritesScope = invalid or m.favoritesScope <> CurrentWatchScope() or m.vodFavList = invalid then return rows
    for each item in m.vodFavList
        if VodFavoriteKind(item) = kind and item._vodFavKind = kind then rows.Push(item)
    end for
    return rows
end function

function ToggleVodFavorite(item as Object) as String
    scope = CurrentWatchScope()
    if not IsWatchScope(scope) or m.favoritesPersistenceSuspended = true or m.favoritesScope <> scope then return "error"
    if item._historyScope <> invalid and item._historyScope <> scope then return "error"
    kind = VodFavoriteKind(item)
    key = VodFavoriteKey(item)
    if key = "" then return "error"
    reg = CreateObject("roRegistrySection", "jglcustoms")
    groups = ReadFavoriteGroups(reg)
    if groups = invalid then return "error"
    rows = []
    live = []
    for each group in groups
        if group.scope = scope
            live = group.items
            if Type(group.vodItems) = "roArray" then rows = group.vodItems
        end if
    end for
    replacement = []
    seen = {}
    seen.SetModeCaseSensitive()
    removed = false
    for each row in rows
        if Type(row) = "roAssociativeArray"
            rowKey = VodFavoriteKey(row)
            if rowKey <> "" and row._vodFavKind = VodFavoriteKind(row) and (row._historyScope = invalid or row._historyScope = scope)
                if rowKey = key and row._vodFavKind = kind
                    removed = true
                else if not seen.DoesExist(rowKey)
                    seen[rowKey] = true
                    replacement.Push(row)
                end if
            end if
        end if
    end for
    if not removed
        copy = ParseJson(FormatJson(item))
        if copy = invalid then return "error"
        copy._vodFavKind = kind
        copy.name = VodFavoriteLabel(item)
        copy.Delete("_homeContinueScope")
        copy.Delete("_homeWatchPosition")
        replacement.Unshift(copy)
    end if
    out = [{scope:scope,items:live,vodItems:replacement}]
    for each group in groups
        if group.scope <> scope then out.Push(group)
    end for
    encoded = FormatJson(out)
    if Len(encoded) > 32768 or CurrentWatchScope() <> scope then return "error"
    original = "[]"
    if reg.Exists("favoritesScopedV1") then original = reg.Read("favoritesScopedV1")
    if not reg.Write("favoritesScopedV1", encoded) then return "error"
    if not reg.Flush()
        reg.Write("favoritesScopedV1", original)
        reg.Flush()
        return "error"
    end if
    m.vodFavList = []
    m.vodFavs = {}
    m.vodFavs.SetModeCaseSensitive()
    LoadVodFavoriteRows(replacement)
    if removed then return "removed"
    return "added"
end function


function VodFavoriteLabel(item as Object) as String
    for each field in ["name", "title"]
        value = item[field]
        if Type(value) = "String" or Type(value) = "roString"
            text = value.Trim()
            if text <> "" and text <> HomeHistoryVodContentId(item) then return text
        end if
    end for
    return ""
end function
