function VodFavoriteKind(item as Object) as String
    if not LiveFavoriteRestrictionAllowed(item) then return ""
    if item._historySeriesMode <> invalid
        modeType = LCase(Type(item._historySeriesMode))
        if modeType <> "boolean" and modeType <> "roboolean" then return ""
        if item._historySeriesMode then return ""
    end if
    if item._historyKind <> invalid
        kindType = LCase(Type(item._historyKind))
        if kindType <> "string" and kindType <> "rostring" then return ""
        if item._historyKind <> "vod" then return ""
    end if
    if item._historyScope <> invalid or item._homeContinueScope <> invalid
        scope = CurrentWatchScope()
        if not IsWatchScope(scope) then return ""
        for each field in ["_historyScope","_homeContinueScope"]
            owner = item[field]
            if owner <> invalid
                if not IsWatchScope(owner) or owner <> scope then return ""
            end if
        end for
    end if
    if HomeHistoryVodContentId(item) = "" or VodFavoriteLabel(item) = "" then return ""
    if item.programType <> invalid and Type(item.programType) <> "String" and Type(item.programType) <> "roString" then return ""
    if item._searchResultKind <> invalid and Type(item._searchResultKind) <> "String" and Type(item._searchResultKind) <> "roString" then return ""
    kind = "movie"
    if IsSeries(item) then kind = "series"
    if item._vodFavKind <> invalid
        kindType = LCase(Type(item._vodFavKind))
        if kindType <> "string" and kindType <> "rostring" then return ""
        if item._vodFavKind <> kind then return ""
    end if
    return kind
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
                descriptor = ProjectVodFavoriteDescriptor(item, kind)
                if descriptor <> invalid
                    m.vodFavList.Push(descriptor)
                    m.vodFavs[key] = descriptor
                end if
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
    removed = false
    for each row in rows
        keep = true
        if Type(row) = "roAssociativeArray"
            rowKey = VodFavoriteKey(row)
            if rowKey <> "" and rowKey = key and row._vodFavKind = kind
                if ProjectVodFavoriteDescriptor(row,kind) <> invalid
                    keep = false
                    removed = true
                end if
            end if
        end if
        ' Las filas privadas históricas se conservan; sólo se elimina
        ' la identidad admitida que el usuario seleccionó explícitamente.
        if keep then replacement.Push(row)
    end for
    if not removed
        copy = ProjectVodFavoriteDescriptor(item, kind)
        if copy = invalid then return "error"
        replacement.Unshift(copy)
    end if
    out = [{scope:scope,items:live,vodItems:replacement}]
    for each group in groups
        if group.scope <> scope then out.Push(group)
    end for
    encoded = FormatJson(out)
    if Len(encoded) > 32768 or CurrentWatchScope() <> scope then return "error"
    existed = reg.Exists("favoritesScopedV1")
    original = ""
    if existed then original = reg.Read("favoritesScopedV1")
    if not reg.Write("favoritesScopedV1", encoded) then return "error"
    if not reg.Flush()
        if existed
            reg.Write("favoritesScopedV1", original)
        else
            reg.Delete("favoritesScopedV1")
        end if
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
        value = HistoryDescriptorText(item[field],512)
        if value <> invalid
            text = value.Trim()
            if text <> "" and text <> HomeHistoryVodContentId(item) then return text
        end if
    end for
    return ""
end function


function ProjectVodFavoriteDescriptor(item as Object, kind as String) as Dynamic
    id = HomeHistoryVodContentId(item)
    name = VodFavoriteLabel(item)
    if id = "" or name = "" or VodFavoriteKind(item) <> kind then return invalid
    ' Identidad y clasificación necesarias para pedir una ficha vigente.
    ' El grupo externo ya vincula el contexto; no persistir rutas ni licencias.
    descriptor = {contentId:id,name:name,_vodFavKind:kind}
    programType = HistoryDescriptorText(item.programType,32)
    if programType <> invalid then descriptor.programType = programType
    if item._searchResultKind = "seriesList" or item._searchResultKind = "resourceList" then descriptor._searchResultKind = item._searchResultKind
    kindType = LCase(Type(item.type))
    if kindType = "string" or kindType = "rostring" or kindType = "integer" or kindType = "roint"
        typeValue = SafeStr(item.type)
        if typeValue = "0" or typeValue = "1" then descriptor.type = typeValue
    end if
    ' Una portada sin parámetros ni credenciales puede acompañar al título.
    ' Las demás se recuperan al solicitar la ficha; nunca copiar URLs de video.
    for each field in ["posterUrl","showIconUrl","showPosterUrl","coverUrl","imageUrl"]
        url = item[field]
        if IsVodFavoriteArtwork(url)
            descriptor.posterUrl = url
            exit for
        end if
    end for
    return descriptor
end function


function IsVodFavoriteArtwork(value as Dynamic) as Boolean
    if not VodCacheArtwork(value) then return false
    if value = "" then return false
    ' La portada necesita autoridad y ruta, no sólo una extensión aparente.
    authorityStart = 8
    if Left(LCase(value),8) = "https://" then authorityStart = 9
    pathStart = Instr(authorityStart,value,"/")
    if pathStart <= authorityStart or pathStart = Len(value) then return false
    if Instr(authorityStart,value,"://") > 0 then return false
    for i = 1 to Len(value)
        octet = Asc(Mid(value,i,1))
        if octet < 32 or octet = 127 then return false
    end for
    return true
end function
