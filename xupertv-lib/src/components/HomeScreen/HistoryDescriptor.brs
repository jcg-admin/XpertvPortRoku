function HistoryDescriptorIdentityType(kind as String) as Boolean
    kind = LCase(kind)
    return kind = "string" or kind = "rostring" or kind = "integer" or kind = "roint" or kind = "rointeger" or kind = "longinteger" or kind = "rolonginteger"
end function

function HistoryDescriptorId(value as Dynamic) as Dynamic
    if not HistoryDescriptorIdentityType(Type(value)) then return invalid
    id = SafeStr(value)
    if not IsWatchProgressId(id, false) then return invalid
    return id
end function

function HistoryDescriptorText(value as Dynamic, limit as Integer) as Dynamic
    kind = LCase(Type(value))
    if kind <> "string" and kind <> "rostring" then return invalid
    if Len(value) > limit or Instr(1,value,"://") > 0 then return invalid
    for i = 1 to Len(value)
        if Asc(Mid(value,i,1)) < 32 then return invalid
    end for
    if value.Trim() = "" then return invalid
    return value
end function

function ProjectHistoryDescriptor(item as Object, kind as String, scope as String) as Dynamic
    if kind <> "live" and kind <> "vod" then return invalid
    if item._historyScope <> invalid and item._historyScope <> scope then return invalid
    if item._homeContinueScope <> invalid and item._homeContinueScope <> scope then return invalid
    if not HasVodSeasonRestrictionShape(item) then return invalid
    if IsLocked(item) then return invalid
    descriptor = {_historyKind:kind,_historyScope:scope}
    fields = ["contentId"]
    if kind = "live" then fields = ["channelCode","contentId","id"]
    for each field in fields
        if item[field] <> invalid
            id = HistoryDescriptorId(item[field])
            if id = invalid then return invalid
            descriptor[field] = id
        end if
    end for
    for each field in ["name","title"]
        label = HistoryDescriptorText(item[field],512)
        if label <> invalid then descriptor[field] = label
    end for
    if descriptor.name = invalid and descriptor.title <> invalid then descriptor.name = descriptor.title
    if kind = "vod"
        ' El padre de reproducción es la temporada exacta, no el título raíz.
        descriptor._historySeriesMode = item._historySeriesMode = true
        if descriptor._historySeriesMode
            parent = HistoryDescriptorId(item._historySeriesContentId)
            if parent <> invalid then descriptor._historySeriesContentId = parent
        end if
        label = HistoryDescriptorText(item.programType,32)
        if label <> invalid then descriptor.programType = label
        if item._searchResultKind = "seriesList" or item._searchResultKind = "resourceList" then descriptor._searchResultKind = item._searchResultKind
        typeValue = HistoryDescriptorId(item.type)
        if typeValue = "0" or typeValue = "1" then descriptor.type = typeValue
    else
        column = HistoryDescriptorId(item._historyColumnId)
        if column <> invalid
            number = Val(column)
            if number > 0 and number <= 2147483647 and Int(number).ToStr() = column then descriptor._historyColumnId = Int(number)
        end if
        category = HistoryDescriptorText(item._favCategoryName,128)
        if category <> invalid then descriptor._favCategoryName = category
    end if
    ' Reutilizar los candidatos de imagen que consume el catálogo, pero
    ' persistir solamente una ruta pública admitida, nunca la lista ni firmas.
    for each url in ImageUrlsForItem(item)
        if VodCacheArtwork(url) and url <> ""
            descriptor.posterUrl = url
            exit for
        end if
    end for
    return descriptor
end function
