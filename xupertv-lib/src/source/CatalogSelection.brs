function ResolveCatalogSelection(rows as Object, previousRow as Dynamic, previousIndex as Integer, keepSelection as Boolean, isHistory as Boolean, itemCodeFor as Dynamic) as Integer
    ' La selección usa identidad de contenido; el índice sólo es un respaldo sin ID.
    if rows.Count() = 0 or not keepSelection then return 0
    previousId = ""
    if previousRow <> invalid then previousId = itemCodeFor(previousRow)
    if previousId <> ""
        for idx = 0 to rows.Count() - 1
            row = rows[idx]
            sameHistoryKind = not isHistory or row._historyKind = previousRow._historyKind
            if sameHistoryKind and isHistory and row._historyKind = "vod" then sameHistoryKind = HistoryVodParentsMatch(row, previousRow)
            if sameHistoryKind and itemCodeFor(row) = previousId and row._searchResultKind = previousRow._searchResultKind then return idx
        end for
        return 0
    end if
    if previousIndex >= rows.Count() then return rows.Count() - 1
    if previousIndex >= 0 then return previousIndex
    return 0
end function

function HistoryVodParentsMatch(first as Object, second as Object) as Boolean
    firstSeries = first._historySeriesMode = true
    secondSeries = second._historySeriesMode = true
    if firstSeries <> secondSeries then return false
    if not firstSeries then return true
    parent = first._historySeriesContentId
    other = second._historySeriesContentId
    kindParent = LCase(Type(parent))
    kindOther = LCase(Type(other))
    if (kindParent = "string" or kindParent = "rostring") and (kindOther = "string" or kindOther = "rostring")
        return parent.Trim() <> "" and parent = other
    end if
    return false
end function

function HomeHistoryVodParent(row as Object) as Dynamic
    if row._historyKind <> "vod" then return invalid
    if row._historySeriesMode = true
        parent = row._historySeriesContentId
        if not IsWatchProgressId(parent, false) then return invalid
        return parent
    end if
    if row._historySeriesContentId <> invalid and row._historySeriesContentId <> "" then return invalid
    return ""
end function

function ProjectHomeContinueWatching(history as Object, records as Object, scope as Dynamic, admitRow as Dynamic) as Object
    rows = []
    if not IsWatchScope(scope) then return rows
    for each record in records
        if IsWatchProgressRecord(record) and record.scope = scope and record.completed <> true
            recordCount = 0
            for each other in records
                if IsWatchProgressRecord(other) and other.scope = scope and other.contentId = record.contentId and other.seriesId = record.seriesId then recordCount += 1
            end for
            if recordCount = 1
                position = record.position
                matches = 0
                chosen = invalid
                for each item in history
                    if Type(item) = "roAssociativeArray" and item._historyScope = scope and HomeHistoryVodContentId(item) = record.contentId
                        parent = HomeHistoryVodParent(item)
                        if parent <> invalid and parent = record.seriesId
                            matches += 1
                            if admitRow(item) then chosen = item
                        end if
                    end if
                end for
                if matches = 1 and chosen <> invalid
                    name = chosen.name
                    if (Type(name) = "String" or Type(name) = "roString") and name.Trim() <> ""
                        copy = ParseJson(FormatJson(chosen))
                        if copy <> invalid
                            copy._homeContinueScope = scope
                            copy._homeWatchPosition = position
                            rows.Push(copy)
                        end if
                    end if
                end if
            end if
        end if
    end for
    return rows
end function

function HomeHistoryVodContentId(row as Object) as String
    kind = LCase(Type(row.contentId))
    if kind <> "string" and kind <> "rostring" and kind <> "integer" and kind <> "roint" and kind <> "longinteger" and kind <> "rolonginteger" then return ""
    id = SafeStr(row.contentId)
    if not IsWatchProgressId(id, false) then return ""
    return id
end function
