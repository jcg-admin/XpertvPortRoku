function VodPanoramicSources(value as Dynamic) as Object
    projected = {}
    if Type(value) <> "roAssociativeArray" then return projected
    ' Sólo campos panorámicos explícitos del elemento ya resuelto.
    for each field in ["backdropUrl", "backdrop", "landscapeUrl", "landscape", "wideImage", "bannerImage", "showBackdropUrl"]
        candidate = value[field]
        if GetInterface(candidate, "ifString") <> invalid
            url = candidate.Trim()
            lower = LCase(url)
            if Left(lower, 8) = "https://" or Left(lower, 7) = "http://" then projected[field] = url
        end if
    end for
    return projected
end function

function ResolveVodDetailLayout(item as Dynamic, detail as Dynamic, seriesMode as Boolean) as Object
    if Type(item) <> "roAssociativeArray" then item = {}
    if Type(detail) = "roAssociativeArray"
        if item.contentId <> invalid and detail.contentId <> invalid
            if FormatJson(item.contentId) <> FormatJson(detail.contentId) then detail = invalid
        end if
    else
        detail = invalid
    end if
    panoramicItem = VodPanoramicSources(item)
    panoramicDetail = VodPanoramicSources(detail)
    if panoramicItem.Count() > 0 or panoramicDetail.Count() > 0
        ' Mantener primero todas las panorámicas del ámbito validado. Las
        ' portadas se intentan después, sin cambiar el viewport ni estirarlas.
        seen = {}
        seen.SetModeCaseSensitive()
        for each source in [panoramicItem,panoramicDetail]
            for each url in ImageUrlsForItem(source)
                seen[url] = true
            end for
        end for
        fallback = []
        for each source in [item,detail]
            if source <> invalid
                for each url in ImageUrlsForItem(source)
                    lower = LCase(url)
                    if (Left(lower,8) = "https://" or Left(lower,7) = "http://") and seen[url] = invalid
                        seen[url] = true
                        fallback.Push({fileUrl:url})
                    end if
                    if fallback.Count() >= 16 then exit for
                end for
            end if
            if fallback.Count() >= 16 then exit for
        end for
        if fallback.Count() > 0 then panoramicDetail.posterList = fallback
        if panoramicDetail.Count() = 0 then panoramicDetail = invalid
        return {item:panoramicItem, detail:panoramicDetail, width:400, height:225, textX:560}
    end if
    if seriesMode then return {item:item, detail:detail, width:260, height:390, textX:410}
    return {item:item, detail:detail, width:400, height:600, textX:560}
end function

sub RenderVodDetailArtwork(g as Object, layout as Object)
    artX=104 : artY=92
    if layout.x <> invalid then artX=layout.x
    if layout.y <> invalid then artY=layout.y
    border = g.CreateChild("Rectangle")
    border.translation = [artX-4,artY-4]
    border.width = layout.width + 8
    border.height = layout.height + 8
    border.color = "0x39BBFFFF"
    surface = g.CreateChild("Rectangle")
    surface.translation = [artX,artY]
    surface.width = layout.width
    surface.height = layout.height
    surface.color = "0x081321FF"
    if m.vodDetailPoster <> invalid
        retained = ReattachVodDetailPoster(g,layout)
        if retained <> invalid
            retained.translation = [artX,artY]
            return
        end if
        RetireVodDetailPoster()
    end if
    poster = g.CreateChild("Poster")
    if poster = invalid then return
    poster.translation = [artX,artY]
    SetupVodDetailPoster(poster, layout.item, layout.detail, layout.width, layout.height)
    if m.vodDetailPoster <> invalid then m.vodDetailPosterKey = VodDetailArtworkReuseKey(layout)
end sub

function ResolveVodEpisodeCardViewport(count as Integer,selected as Integer,lead = 3 as Integer) as Object
    if count <= 0 then return {first:0,last:-1}
    first = selected - lead
    if first < 0 then first = 0
    maxFirst = count - 5
    if maxFirst < 0 then maxFirst = 0
    if first > maxFirst then first = maxFirst
    last = first + 4
    if last >= count then last = count - 1
    return {first:first,last:last}
end function

function VodEpisodeCardGeometry(slot as Integer) as Object
    ' Cinco tarjetas de 308×270, separación 16 y arte 16:9 exacto.
    return {x:104+slot*324,y:676,width:308,height:270,artWidth:288,artHeight:162}
end function

function VodEpisodeWatchPresentation(records as Object, contentId as String, seriesId as String) as Dynamic
    if records.Count() = 0 then return invalid
    if not IsWatchProgressId(contentId,false) or not IsWatchProgressId(seriesId,false) then return invalid
    scope = CurrentWatchScope()
    if not IsWatchScope(scope) then return invalid
    selected = invalid
    for each record in records
        if IsWatchProgressRecord(record)
            if record.scope = scope and record.contentId = contentId and record.seriesId = seriesId
                if selected <> invalid then return invalid
                selected = record
            end if
        end if
    end for
    if selected = invalid or CurrentWatchScope() <> scope then return invalid
    presentation = {label:"Continuar viendo",fraction:invalid}
    if selected.completed = true then presentation.label = "Visto"
    if selected.duration <> invalid
        position# = selected.position
        duration# = selected.duration
        presentation.fraction = position# / duration#
        presentation.duration = selected.duration
    end if
    return presentation
end function

function RenderVodCinematicBackdrop(g as Object, layout as Object) as Boolean
    ' No estirar portadas ni recuperar arte de una ficha ajena.
    backdrop = ""
    for each source in [layout.item,layout.detail]
        for each uri in ImageUrlsForItem(VodPanoramicSources(source))
            if Len(uri) <= 2048
                safe = true
                for each bad in ["@","#"," ","\",Chr(9),Chr(10),Chr(13)]
                    if Instr(1,uri,bad) > 0 then safe = false
                end for
                if safe and IsSafeArtworkHost(UrlHost(uri)) then backdrop = uri : exit for
            end if
        end for
        if backdrop <> "" then exit for
    end for
    if backdrop = "" then return false
    poster = g.CreateChild("Poster")
    if poster = invalid then return false
    poster.id = "vodCinematicBackdrop"
    poster.translation = [0,0]
    poster.width = 1920 : poster.height = 1080
    poster.loadWidth = 1280 : poster.loadHeight = 720
    poster.loadDisplayMode = "scaleToZoom"
    poster.uri = backdrop
    ' Fondo decorativo sin observadores ni persistencia; el color de base
    ' conserva legibilidad cuando la imagen aún no está disponible.
    shade = g.CreateChild("Rectangle")
    shade.id = "vodCinematicShade"
    shade.width = 1920 : shade.height = 1080
    shade.color = "0x081321AB"
    colors = ["0x101F3800","0x101F3818","0x101F3830","0x101F3848","0x101F3860","0x101F3878","0x101F3890","0x101F38A8"]
    for i = 0 to colors.Count()-1
        band = g.CreateChild("Rectangle")
        band.translation = [480+i*180,0]
        band.width = 180 : band.height = 1080
        band.color = colors[i]
    end for
    return true
end function

function MovieDetailResume(item as Object) as Dynamic
    scope = CurrentWatchScope()
    if not IsWatchScope(scope) or item = invalid then return invalid
    if m.vodDetailViewContext <> invalid and m.vodDetailViewContext.scope <> scope then return invalid
    for each field in ["_historyScope","_homeContinueScope"]
        if item[field] <> invalid and item[field] <> scope then return invalid
    end for
    contentId = SafeStr(item.contentId)
    ' Las fichas históricas de episodios conservan su diálogo existente;
    ' este indicador de película no altera su identidad de temporada.
    if item._historySeriesMode = true then return invalid
    seriesId = ""
    if not IsWatchProgressId(contentId,false) or not IsWatchProgressId(seriesId,true) then return invalid
    records = ReadVodWatchSnapshot()
    position = FindVodWatchPosition(records,contentId,seriesId)
    if position = invalid or scope <> CurrentWatchScope() then return invalid
    result = {mode:"resume",position:position,scope:scope,contentId:contentId,seriesId:"",catalogContext:CurrentPortalCatalogContext()}
    for each record in records
        if record.scope = scope and record.contentId = contentId and record.seriesId = seriesId
            if record.duration <> invalid and record.duration >= position then result.duration = record.duration
        end if
    end for
    return result
end function

function VodEpisodeOwnArtwork(ep as Object, parents as Object) as Object
    if ep._episodeArtworkInherited = true then return {}
    excluded = {}
    excluded.SetModeCaseSensitive()
    for each parent in parents
        if Type(parent) = "roAssociativeArray"
            for each url in ImageUrlsForItem(parent)
                excluded[url] = true
            end for
        end if
    end for
    if Type(ep.posterList) = "roArray"
        for each candidate in ep.posterList
            if Type(candidate) = "roAssociativeArray"
                kind = SafeStr(candidate.fileType)
                if kind = "season-fallback" or kind = "title-fallback" or kind = "series-fallback"
                    excluded[SafeStr(candidate.fileUrl)] = true
                end if
            end if
        end for
    end if
    result = {}
    for each field in ["showIconUrl","posterUrl","showPosterUrl","poster","image","iconUrl","icon","coverUrl","cover","imageUrl","picture","pic","backdropUrl","backdrop","landscapeUrl","landscape","wideImage","bannerImage","showBackdropUrl"]
        value = ep[field]
        if GetInterface(value,"ifString") <> invalid
            url = value.Trim()
            lower = LCase(url)
            if excluded[url] <> true and (Left(lower,8) = "https://" or Left(lower,7) = "http://") then result[field] = url
        end if
    end for
    candidates = []
    for each url in ImageUrlsForItem(ep)
        lower = LCase(url)
        if excluded[url] <> true and (Left(lower,8) = "https://" or Left(lower,7) = "http://") then candidates.Push({fileUrl:url})
    end for
    if candidates.Count() > 0 then result.posterList = candidates
    return result
end function

function VodEpisodeDurationLabel(ep as Object, progress as Dynamic) as String
    if progress <> invalid
        if progress.duration <> invalid
            seconds% = progress.duration
            minutes% = Int(seconds%/60)
            if minutes% > 0 then return Str(minutes%).Trim() + " min"
            return Str(seconds%).Trim() + " s"
        end if
    end if
    ' Sólo aceptar duración de proveedor con unidades explícitas HH:MM:SS
    ' o MM:SS; no interpretar números opacos como segundos o minutos.
    for each field in ["duration","timeLen","totalTime","playTime","length"]
        value = ep[field]
        if GetInterface(value,"ifString") <> invalid
            label = value.Trim()
            length = Len(label)
            if length = 5 or length = 8
                valid = true
                for i = 1 to length
                    c = Mid(label,i,1)
                    if i mod 3 = 0
                        if c <> ":" then valid = false
                    else if Instr(1,"0123456789",c) = 0
                        valid = false
                    end if
                end for
                first = Val(Left(label,2))
                second = Val(Mid(label,4,2))
                third = 0
                if length = 8 then third = Val(Right(label,2))
                if valid and first < 60 and second < 60 and third < 60 and first+second+third > 0 then return label
            end if
        end if
    end for
    return ""
end function

function CurrentSeriesResumeAction(records as Object) as Dynamic
    if records.Count() = 0 or m.vodDetailMode <> "series" or m.vodDetailLoading = true or m.vodDetailContextRetired = true then return invalid
    if m.vodSeasonRequest <> invalid or m.vodRetainedDetail <> invalid or m.vodDetailPinGrant <> invalid then return invalid
    if m.top = invalid or m.top.visible <> true or m.vodDetailOverlay = invalid or m.vodDetailOverlay.visible <> true then return invalid
    if Type(m.vodDetailViewContext) <> "roAssociativeArray" or Type(m.vodDetailSeries) <> "roAssociativeArray" then return invalid
    scope = CurrentWatchScope()
    context = CurrentPortalCatalogContext()
    if not IsWatchScope(scope) or context = invalid then return invalid
    if m.vodDetailViewContext.scope <> scope or m.vodDetailViewContext.catalogContext <> context then return invalid
    if not LiveFavoriteRestrictionAllowed(m.vodDetailSeries) then return invalid
    for each field in ["_historyScope","_homeContinueScope"]
        if m.vodDetailSeries[field] <> invalid and m.vodDetailSeries[field] <> scope then return invalid
    end for
    if m.categories <> invalid and m.catIdx <> invalid
        if m.catIdx >= 0 and m.catIdx < m.categories.Count()
            if IsCatAdult(m.categories[m.catIdx]) then return invalid
        end if
    end if
    if Type(m.vodDetailData) = "roAssociativeArray"
        if not LiveFavoriteRestrictionAllowed(m.vodDetailData) then return invalid
    end if
    titleId = SafeStr(m.vodDetailSeries.contentId)
    if not IsWatchProgressId(titleId,false) then return invalid
    ' El registro guarda primero el avance más reciente; sólo considerar
    ' episodios y temporadas ya admitidos en esta ficha.
    for each record in records
        if IsWatchProgressRecord(record) and record.scope = scope and record.completed <> true and record.seriesId <> ""
            match = invalid : matches = 0 : seasonMatches = 0
            for si = 0 to m.vodDetailSeasons.Count()-1
                season = m.vodDetailSeasons[si]
                if HasPlayableEpisodeId(season.seasonId) and SafeStr(season.seasonId) = record.seriesId
                    seasonMatches++
                    if season.ownerUnresolved <> true and Type(season.episodes) = "roArray"
                        for ei = 0 to season.episodes.Count()-1
                            ep = season.episodes[ei]
                            if HasPlayableEpisodeId(ep.contentId) and SafeStr(ep.contentId) = record.contentId
                                matches++
                                allowed = LiveFavoriteRestrictionAllowed(ep)
                                for each field in ["_historyScope","_homeContinueScope"]
                                    if ep[field] <> invalid and ep[field] <> scope then allowed = false
                                end for
                                if allowed then match = {season:si,episode:ei}
                            end if
                        end for
                    end if
                end if
            end for
            if match <> invalid and matches = 1 and seasonMatches = 1
                progress = VodEpisodeWatchPresentation(records,record.contentId,record.seriesId)
                if progress <> invalid and progress.label = "Continuar viendo" and scope = CurrentWatchScope() and context = CurrentPortalCatalogContext()
                    return {scope:scope,context:context,titleId:titleId,child:record.contentId,parent:record.seriesId,position:record.position,season:match.season,episode:match.episode}
                end if
            end if
        end if
    end for
    return invalid
end function

sub ApplySeriesResumeAction()
    expected = m.vodSeriesResumeAction
    current = CurrentSeriesResumeAction(ReadVodWatchSnapshot())
    matches = expected <> invalid and current <> invalid
    if matches
        for each field in ["scope","context","titleId","child","parent","position","season","episode"]
            if expected[field] <> current[field] then matches = false
        end for
    end if
    if not matches
        m.vodDetailRegion = "seasons"
        RenderVodDetail()
        return
    end if
    m.vodDetailSeasonIdx = current.season
    m.vodDetailEpisodeIdx = current.episode
    season = m.vodDetailSeasons[current.season]
    ep = season.episodes[current.episode]
    OpenVodEpisodeDetail(ep)
    if m.vodDetailMode = "episode" and SafeStr(m.vodDetailItem.contentId) = current.child and m.vodEpisodeParentId = current.parent
        PlayVodDetail()
    end if
end sub

function ValidateMovieDetailResume(offer as Dynamic) as Boolean
    if offer = invalid or offer.mode <> "resume" or m.vodDetailMode <> "movie" or m.vodDetailContextRetired = true then return false
    if m.vodDetailLoading or m.vodErrorActive or m.vodRetainedDetail <> invalid then return false
    if m.top = invalid or m.top.visible <> true then return false
    if m.vodDetailOverlay = invalid or m.vodDetailOverlay.visible <> true then return false
    origin = m.vodDetailViewContext
    if origin = invalid or offer.catalogContext = invalid then return false
    if origin.scope <> offer.scope or origin.catalogContext <> offer.catalogContext then return false
    current = MovieDetailResume(m.vodDetailItem)
    if current = invalid then return false
    return current.scope = offer.scope and current.catalogContext = offer.catalogContext and current.contentId = offer.contentId and current.seriesId = offer.seriesId and current.position = offer.position
end function
