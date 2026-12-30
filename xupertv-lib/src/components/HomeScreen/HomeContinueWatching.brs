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
