function VodMetadataCacheKey(kind as String, title as Object, contentId as String, itemType as String) as Dynamic
    scope = CurrentWatchScope()
    if m.vodMetadataScope <> scope
        m.vodMetadataCache = invalid
        m.vodMetadataScope = scope
    end if
    catalogContext = CurrentPortalCatalogContext()
    if not IsWatchScope(scope) or catalogContext = invalid then return invalid
    if itemType <> "0" and itemType <> "1" then return invalid
    if kind <> "detail" and kind <> "season" then return invalid
    if not WatchContextId(contentId) or not HasPlayableEpisodeId(title.contentId) then return invalid
    titleId = SafeStr(title.contentId)
    if not WatchContextId(titleId) or not IsAvailableVodSeasonRow(title) then return invalid
    version = VodContentVersion(title)
    if version <> "" and not WatchContextId(version) then return invalid
    return VodMetadataCacheContextPrefix(scope,catalogContext) + FormatJson([kind,titleId,contentId,itemType,version])
end function

function VodMetadataCacheContextPrefix(scope as String, catalogContext as String) as String
    return scope + ":" + Len(catalogContext).ToStr() + ":" + catalogContext + "|"
end function

function VodMetadataCacheContextMatches(key as Dynamic) as Boolean
    if Type(key) <> "String" and Type(key) <> "roString" then return false
    scope = CurrentWatchScope()
    context = CurrentPortalCatalogContext()
    if not IsWatchScope(scope) or context = invalid then return false
    prefix = VodMetadataCacheContextPrefix(scope,context)
    return Left(key,Len(prefix)) = prefix and Len(key) > Len(prefix)
end function

function ReadVodMetadataCache(key as Dynamic) as Dynamic
    if not VodMetadataCacheContextMatches(key) or m.vodMetadataCache = invalid then return invalid
    now = CreateObject("roDateTime").AsSeconds()
    for each entry in m.vodMetadataCache
        if entry.key = key and entry.scope = CurrentWatchScope()
            if now >= entry.at and now - entry.at <= 120 then return ParseJson(entry.data)
        end if
    end for
    return invalid
end function

sub RememberVodMetadataCache(key as Dynamic, data as Object)
    if not VodMetadataCacheContextMatches(key) or not IsWatchScope(m.vodMetadataScope) then return
    if m.vodMetadataScope <> CurrentWatchScope() then return
    projected = VodCacheMetadataRow(data, true)
    if projected = invalid or projected.Count() = 0 then return
    encoded = FormatJson(projected)
    if Len(encoded) > 32768 then return
    now = CreateObject("roDateTime").AsSeconds()
    entries = []
    if m.vodMetadataCache <> invalid
        for each entry in m.vodMetadataCache
            if entry.key <> key and entry.scope = m.vodMetadataScope and now >= entry.at and now - entry.at <= 120 then entries.Push(entry)
        end for
    end if
    entries.Push({key:key,scope:m.vodMetadataScope,at:now,data:encoded})
    while entries.Count() > 4
        entries.Shift()
    end while
    m.vodMetadataCache = entries
end sub

function VodCacheMetadataRow(row as Dynamic, includeLists as Boolean) as Dynamic
    ' Sólo se guardan campos explícitamente consumidos por ficha/catálogo.
    if not HasVodSeasonRestrictionShape(row) then return invalid
    for each field in ["_historyScope","_homeContinueScope"]
        explicitScope = row[field]
        if explicitScope <> invalid
            if not IsWatchScope(explicitScope) or explicitScope <> CurrentWatchScope() then return invalid
        end if
    end for
    copy = {}
    scalarFields = ["contentId","seriesContentId","name","title","programType","type","restricted","isLock","seasonNumber","season","seasonNum","seasonNo","seriesNo","episodeNumber","episode","episodeNum","episodeNo","seriesEpisode","seriesNumber","contentVersion","mediaVersion","assetVersion","updateTime","modifyTime","version","description","desc","synopsis","summary","shortDescription","introduce","introduction","plot","programDesc","brief","story","remark","overview","programUpdateContent","viewPoint","director","actorDisplay","actors","genres","genre","genreName","categoryName","tags","releaseYear","year","premiereYear","publishYear","releaseTime","resolution","videoResolution","definition","quality","duration","timeLen","totalTime","playTime","length","audioCodec","audioFormat","audio_codec","soundFormat","encodeFormat","videoCodec","video_codec","vCodec","videoEncoding","videoCoding","codec","videoFormat","channelCode","id","columnId","isFavCat"]
    artworkFields = ["showIconUrl","posterUrl","showPosterUrl","poster","image","iconUrl","icon","coverUrl","cover","imageUrl","picture","pic","backdropUrl","backdrop","landscapeUrl","landscape","wideImage","bannerImage","showBackdropUrl"]
    for each field in scalarFields
        value = row[field]
        if value <> invalid
            if Type(value) = "roArray"
                if value.Count() > 128 then return invalid
                parts = []
                for each part in value
                    if not VodCacheMetadataScalar(part) then return invalid
                    parts.Push(part)
                end for
                copy[field] = parts
            else
                if not VodCacheMetadataScalar(value) then return invalid
                copy[field] = value
            end if
        end if
    end for
    for each field in artworkFields
        value = row[field]
        if value <> invalid
            if not VodCacheArtwork(value) then return invalid
            copy[field] = value
        end if
    end for
    ' No se proyectan estructuras desconocidas (pistas/licencias/URLs).
    ' Ante metadatos técnicos anidados se requiere respuesta fresca.
    for each field in ["posterList","videoInfo","videoTrack","technicalInfo","mediaInfo","selectedTrack"]
        if row[field] <> invalid then return invalid
    end for
    ' El techo de caracteres también limita UTF-8 a 131072 bytes.
    size = Len(FormatJson(copy))
    if size > 32768 then return invalid
    if includeLists
        for each field in ["simpleProgramList","sameSeasonSeriesList"]
            value = row[field]
            if value <> invalid
                if Type(value) <> "roArray" or value.Count() > 128 then return invalid
                rows = []
                for each child in value
                    converted = VodCacheMetadataRow(child,false)
                    if converted = invalid or not HasPlayableEpisodeId(converted.contentId) or not HasVodSeasonRestrictionShape(converted) then return invalid
                    size += Len(FormatJson(converted))
                    if size > 32768 then return invalid
                    rows.Push(converted)
                end for
                copy[field] = rows
            end if
        end for
    end if
    return copy
end function

function VodCacheMetadataScalar(value as Dynamic) as Boolean
    kind = LCase(Type(value))
    if kind = "string" or kind = "rostring"
        return Len(value) <= 8192 and Instr(1,LCase(value),"://") = 0
    end if
    return kind = "integer" or kind = "roint" or kind = "longinteger" or kind = "rolonginteger" or kind = "boolean" or kind = "roboolean" or kind = "float" or kind = "rofloat" or kind = "double" or kind = "rodouble"
end function

function VodCacheArtwork(value as Dynamic) as Boolean
    kind = LCase(Type(value))
    if kind <> "string" and kind <> "rostring" then return false
    if Len(value) > 512 then return false
    if value = "" then return true
    lower = LCase(value)
    if Left(lower,8) <> "https://" and Left(lower,7) <> "http://" then return false
    for each forbidden in ["?","#","@"," ","\",Chr(9),Chr(10),Chr(13)]
        if Instr(1,value,forbidden) > 0 then return false
    end for
    return Right(lower,4) = ".jpg" or Right(lower,4) = ".png" or Right(lower,5) = ".jpeg" or Right(lower,5) = ".webp"
end function

function VodDetailOpenRequestKey(item as Object, mode as String, itemType as String) as Dynamic
    key = VodMetadataCacheKey("detail",item,SafeStr(item.contentId),itemType)
    if key = invalid then return invalid
    if m.NAV = invalid or m.navIdx = invalid then return invalid
    if m.navIdx < 0 or m.navIdx >= m.NAV.Count() then return invalid
    scope = CurrentWatchScope()
    if item._historyScope <> invalid and item._historyScope <> scope then return invalid
    if item._homeContinueScope <> invalid and item._homeContinueScope <> scope then return invalid
    parent = ""
    if item._historySeriesMode = true
        parent = SafeStr(item._historySeriesContentId)
        if not WatchContextId(parent) then return invalid
    end if
    ' Vincular la solicitud exacta a su vista y contexto de episodio.
    return FormatJson([key,mode,m.NAV[m.navIdx].id,m.catIdx,parent])
end function
