function ResolveVodPageTotal(total as Dynamic, previousTotal as Dynamic) as Dynamic
    totalType = LCase(Type(total))
    if totalType = "integer" or totalType = "roint" or totalType = "longinteger" or totalType = "rolonginteger" or totalType = "float" or totalType = "rofloat" or totalType = "double" or totalType = "rodouble"
        if total >= 0 then return total
    end if
    return previousTotal
end function

sub MergeVodPageRows(currentRows as Object, pageRows as Object)
    ' Conserva el primero; no colapsa IDs con distinta capitalización.
    seenIds = {}
    seenIds.SetModeCaseSensitive()
    for each item in currentRows
        if Type(item) = "roAssociativeArray"
            contentId = SafeStr(item.contentId)
            if contentId <> "" then seenIds[contentId] = true
        end if
    end for
    for each item in pageRows
        if Type(item) = "roAssociativeArray"
            contentId = SafeStr(item.contentId)
            if contentId = "" or not seenIds.DoesExist(contentId)
                currentRows.Push(item)
                if contentId <> "" then seenIds[contentId] = true
            end if
        end if
    end for
end sub
