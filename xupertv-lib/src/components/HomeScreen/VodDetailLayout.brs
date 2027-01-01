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
    border = g.CreateChild("Rectangle")
    border.translation = [100, 88]
    border.width = layout.width + 8
    border.height = layout.height + 8
    border.color = "0x39BBFFFF"
    surface = g.CreateChild("Rectangle")
    surface.translation = [104, 92]
    surface.width = layout.width
    surface.height = layout.height
    surface.color = "0x081321FF"
    if m.vodDetailPoster <> invalid
        retained = ReattachVodDetailPoster(g,layout)
        if retained <> invalid then return
        RetireVodDetailPoster()
    end if
    poster = g.CreateChild("Poster")
    if poster = invalid then return
    poster.translation = [104, 92]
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
    end if
    return presentation
end function
