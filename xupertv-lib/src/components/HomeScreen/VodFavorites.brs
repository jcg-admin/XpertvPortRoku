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
    if not RecoverFavoriteStorage(reg,scope) then return "error"
    snapshot = {}
    groups = ReadFavoriteGroups(reg,snapshot)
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
    if not PersistFavoriteStorage(reg,scope,encoded,snapshot) then return "error"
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

function CurrentVodDetailFavorite() as Dynamic
    if m.vodDetailMode <> "movie" and m.vodDetailMode <> "series" then return invalid
    if m.vodDetailLoading = true or m.vodDetailContextRetired = true or m.vodErrorActive = true then return invalid
    if m.vodDetailPinGrant <> invalid or m.vodRetainedDetail <> invalid or m.vodSeasonRequest <> invalid then return invalid
    if m.top.visible <> true or m.vodDetailOverlay = invalid or m.vodDetailOverlay.visible <> true then return invalid
    scope = CurrentWatchScope()
    context = CurrentPortalCatalogContext()
    origin = m.vodDetailViewContext
    if not IsWatchScope(scope) or m.favoritesPersistenceSuspended = true or m.favoritesScope <> scope then return invalid
    if Type(origin) <> "roAssociativeArray" or context = invalid then return invalid
    if origin.scope <> scope or origin.catalogContext <> context then return invalid
    if m.categories <> invalid and m.catIdx <> invalid
        if m.catIdx >= 0 and m.catIdx < m.categories.Count()
            if IsCatAdult(m.categories[m.catIdx]) then return invalid
        end if
    end if
    item = m.vodDetailItem
    if m.vodDetailMode = "series" then item = m.vodDetailSeries
    if Type(item) <> "roAssociativeArray" then return invalid
    if Type(m.vodDetailData) = "roAssociativeArray"
        if not LiveFavoriteRestrictionAllowed(m.vodDetailData) then return invalid
    end if
    if VodFavoriteKind(item) <> m.vodDetailMode then return invalid
    key = VodFavoriteKey(item)
    if key = "" then return invalid
    selected = m.vodFavs <> invalid and m.vodFavs[key] <> invalid
    action = Tern(selected,"Quitar de Favoritos","Agregar a Favoritos")
    return {item:item,key:key,scope:scope,context:context,label:action,selected:selected}
end function

function RenderVodDetailFavorite(g as Object,x as Integer,y as Integer,w as Integer,h as Integer) as Boolean
    owner = CurrentVodDetailFavorite()
    if owner = invalid then return false
    focused = m.vodDetailRegion = "favorite" and m.vodDetailRailFocused <> true
    surface = g.CreateChild("Rectangle")
    surface.translation = [x,y] : surface.width = w : surface.height = h
    surface.color = Tern(focused,THEME_ACCENT(),"0x101F38E8")
    if focused
        frame = g.CreateChild("FocusFrame")
        frame.translation = surface.translation : frame.frameWidth = w : frame.frameHeight = h
    end if
    icon = g.CreateChild("Poster")
    icon.id = "vodDetailFavoriteIcon"
    size = h-20
    icon.translation = [x+Int((w-size)/2),y+Int((h-size)/2)]
    icon.width = size : icon.height = size
    icon.loadWidth = size : icon.loadHeight = size : icon.loadDisplayMode = "scaleToFit"
    icon.uri = Tern(owner.selected,"pkg:/images/ui/star_white.png","pkg:/images/ui/star_outline.png")
    icon.blendColor = THEME_ACCENT_LT()
    failure = m.vodDetailFavoriteFailure
    if failure <> invalid and failure.key = owner.key and failure.scope = owner.scope and failure.context = owner.context
        notice = g.CreateChild("Label")
        notice.translation = [x+w+16,y] : notice.width = 420 : notice.height = h
        notice.text = "No se pudo guardar. OK para reintentar."
        notice.font = ThemeFont(16,false) : notice.color = THEME_MUTED()
        notice.wrap = true : notice.vertAlign = "center"
    end if
    return true
end function

sub AnnounceVodDetailFavorite(label as String)
    ' roAudioGuide sólo habla cuando el lector de pantalla está habilitado.
    guide = CreateObject("roAudioGuide")
    if guide <> invalid then guide.Say(label,false,false)
end sub

sub ApplyVodDetailFavorite()
    owner = CurrentVodDetailFavorite()
    if owner = invalid
        m.vodDetailRegion = Tern(m.vodDetailMode = "series","seasons","play")
        RenderVodDetail()
        return
    end if
    outcome = ToggleVodFavorite(owner.item)
    m.vodDetailFavoriteFailure = invalid
    if outcome = "error"
        m.vodDetailFavoriteFailure = {key:owner.key,scope:owner.scope,context:owner.context}
    else
        m.tileGridSignature = ""
        if m.NAV <> invalid
            if IsVodFavoriteShelf() then LoadFavoriteShelf()
            if IsHomeShelf("favorites") then LoadHomeFavoriteShelf()
        end if
        RefreshFavCategoryLabel()
    end if
    RenderVodDetail()
    if outcome = "error"
        AnnounceVodDetailFavorite("No se pudo guardar Favoritos")
    else
        current = CurrentVodDetailFavorite()
        if current <> invalid then AnnounceVodDetailFavorite(current.label)
    end if
end sub
