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

