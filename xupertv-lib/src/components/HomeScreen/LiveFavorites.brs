function LiveFavoriteIdentity(value as Dynamic) as Dynamic
    kind = LCase(Type(value))
    if kind <> "string" and kind <> "rostring" and kind <> "integer" and kind <> "roint" and kind <> "rointeger" and kind <> "longinteger" and kind <> "rolonginteger" then return invalid
    id = SafeStr(value)
    if not WatchContextId(id) then return invalid
    return id
end function

function LiveFavoriteRestrictionAllowed(item as Dynamic) as Boolean
    if Type(item) <> "roAssociativeArray" then return false
    if not HasVodSeasonRestrictionShape(item) then return false
    lockType = LCase(Type(item.isLock))
    if item.isLock <> invalid
        if lockType <> "boolean" and lockType <> "roboolean" then return false
    end if
    if item.restricted <> invalid
        kind = LCase(Type(item.restricted))
        if kind <> "string" and kind <> "rostring" and kind <> "integer" and kind <> "roint" and kind <> "rointeger" and kind <> "longinteger" and kind <> "rolonginteger" then return false
        value = SafeStr(item.restricted)
        if value <> "0" and value <> "1" then return false
    end if
    return not IsLocked(item)
end function

function LiveFavoriteText(value as Dynamic, limit as Integer) as Dynamic
    kind = LCase(Type(value))
    if kind <> "string" and kind <> "rostring" then return invalid
    if Len(value) > limit or value.Trim() = "" then return invalid
    for each forbidden in ["/","\","?","=","@","#"]
        if Instr(1,value,forbidden) > 0 then return invalid
    end for
    for i = 1 to Len(value)
        if Asc(Mid(value,i,1)) < 32 then return invalid
    end for
    lower = LCase(value.Trim())
    if Left(lower,4) = "www." or Left(lower,7) = "bearer " or Left(lower,6) = "basic " then return invalid
    return value
end function

function LiveFavoriteColumn(value as Dynamic) as Dynamic
    raw = LiveFavoriteIdentity(value)
    if raw = invalid then return invalid
    number = Val(raw)
    if number < 1 or number > 2147483647 then return invalid
    if Int(number).ToStr() <> raw then return invalid
    return Int(number)
end function

function ProjectLiveFavoriteDescriptor(item as Dynamic, scope as String) as Dynamic
    if not IsWatchScope(scope) or not LiveFavoriteRestrictionAllowed(item) then return invalid
    if item._historyScope <> invalid and item._historyScope <> scope then return invalid
    if item._homeContinueScope <> invalid and item._homeContinueScope <> scope then return invalid
    if item._historyKind <> invalid and item._historyKind <> "live" then return invalid
    code = LiveFavoriteIdentity(item.channelCode)
    if code = invalid then return invalid
    descriptor = {channelCode:code,name:"Canal"}
    for each field in ["id","contentId"]
        if item[field] <> invalid
            id = LiveFavoriteIdentity(item[field])
            if id = invalid then return invalid
            descriptor[field] = id
        end if
    end for
    name = LiveFavoriteText(item.name,512)
    if name = invalid then name = LiveFavoriteText(item.title,512)
    if name <> invalid then descriptor.name = name
    column = LiveFavoriteColumn(item._favColumnId)
    if column = invalid then column = LiveFavoriteColumn(item._historyColumnId)
    if column <> invalid then descriptor._favColumnId = column
    category = LiveFavoriteText(item._favCategoryName,128)
    if category <> invalid then descriptor._favCategoryName = category
    ' Sólo una referencia de imagen pública validada, nunca un manifiesto.
    imageUri = CreateObject("roRegex","^https://[A-Za-z0-9.-]+(:[0-9]{1,5})?/[A-Za-z0-9._/-]+$","i")
    for each field in ["showIconUrl","posterUrl","showPosterUrl","iconUrl","imageUrl"]
        logo = item[field]
        if Type(logo) = "String" or Type(logo) = "roString"
            if imageUri.IsMatch(logo) and VodCacheArtwork(logo)
                descriptor.posterUrl = logo
                exit for
            end if
        end if
    end for
    return descriptor
end function

function MergeLiveFavoriteRows(previous as Object, candidate as Object, removedCode as Dynamic, scope as String) as Dynamic
    oldRows = []
    oldCodes = {}
    oldCodes.SetModeCaseSensitive()
    for each row in previous
        projected = ProjectLiveFavoriteDescriptor(row,scope)
        keep = true
        if projected <> invalid
            if removedCode <> invalid and projected.channelCode = removedCode
                keep = false
            else
                oldCodes[projected.channelCode] = true
            end if
        end if
        ' Una edición explícita no elimina ni reasigna filas históricas opacas.
        if keep then oldRows.Push(row)
    end for
    out = []
    seen = {}
    seen.SetModeCaseSensitive()
    for each row in candidate
        projected = ProjectLiveFavoriteDescriptor(row,scope)
        if projected = invalid then return invalid
        if seen.DoesExist(projected.channelCode) then return invalid
        if removedCode <> invalid and projected.channelCode = removedCode then return invalid
        seen[projected.channelCode] = true
        if not oldCodes.DoesExist(projected.channelCode) then out.Push(projected)
    end for
    for each row in oldRows
        out.Push(row)
    end for
    return out
end function
