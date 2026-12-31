function BuildRetainedSeasonRows(contentId as String, seriesId as String) as Object
    rows = []
    if not WatchContextId(contentId) or not WatchContextId(seriesId) then return rows
    if m.vodDetailMode <> "episode" or m.vodDetailSeries = invalid or m.vodDetailItem = invalid then return rows
    if SafeStr(m.vodDetailItem.contentId) <> contentId or SafeStr(m.vodEpisodeParentId) <> seriesId then return rows
    if m.vodDetailLoading = true or m.vodSeasonRequest <> invalid or m.vodDetailSeasonIdx < 0 or m.vodDetailSeasonIdx >= m.vodDetailSeasons.Count() then return rows
    if m.catIdx >= 0 and m.catIdx < m.categories.Count() and IsCatAdult(m.categories[m.catIdx]) then return rows
    season = m.vodDetailSeasons[m.vodDetailSeasonIdx]
    if season.loaded <> true or SafeStr(season.seasonId) <> seriesId or Type(season.episodes) <> "roArray" then return rows
    counts = {}
    counts.SetModeCaseSensitive()
    for each row in season.episodes
        if Type(row) = "roAssociativeArray" and HasPlayableEpisodeId(row.contentId)
            id = SafeStr(row.contentId)
            if WatchContextId(id)
                if counts[id] = invalid then counts[id] = 0
                counts[id]++
            end if
        end if
    end for
    origin = false
    for i = 0 to season.episodes.Count() - 1
        row = season.episodes[i]
        if Type(row) = "roAssociativeArray" and HasPlayableEpisodeId(row.contentId)
            id = SafeStr(row.contentId)
            if WatchContextId(id) and counts[id] = 1 and IsAvailableVodSeasonRow(row)
                if id = contentId then origin = true
                number = VodVisibleNumber(EpisodeNumberText(row), row.contentId)
                fallback = "Episodio"
                if number <> "" then fallback = fallback + " " + number
                label = VodDetailTitle(row, invalid, fallback, VodSeriesHeading(m.vodDetailSeries, m.vodDetailSeriesData), VodVisibleNumber(SafeStr(season.key)), number)
                if Len(label) > 45 then label = Left(label,42) + "..."
                rows.Push({id:id,index:i,label:label})
            end if
        end if
    end for
    if not origin then return []
    return rows
end function

function RetainedSeasonListRequestMatches(request as Dynamic) as Boolean
    if Type(request) <> "roAssociativeArray" or request.direction <> "list" then return false
    if m.top.visible <> true or m.player = invalid then return false
    if m.vodPlaybackScope = invalid or m.vodPlaybackScope <> CurrentWatchScope() then return false
    navigation = m.player.episodeNavigation
    if Type(navigation) <> "roAssociativeArray" or navigation.listAvailable <> true then return false
    if request.epoch = invalid or request.epoch <> navigation.epoch or request.epoch <> m.vodEpisodeNavigationEpoch then return false
    if request.contentId <> navigation.contentId or request.seriesId <> navigation.seriesId then return false
    if request.contentId <> m.player.vodContentId or request.seriesId <> m.player.vodSeriesContentId then return false
    if m.lastVodPlaybackSeriesMode <> true or m.lastVodPlaybackItem = invalid or SafeStr(m.lastVodPlaybackItem.contentId) <> request.contentId or m.lastVodPlaybackSeriesId <> request.seriesId then return false
    return BuildRetainedSeasonRows(request.contentId,request.seriesId).Count() > 0
end function

function BeginRetainedSeasonList(request as Dynamic) as Boolean
    if m.vodRetainedDetail <> invalid or m.vodRetainedPauseObserver <> true or not m.player.visible or m.player.state <> "playing" then return false
    if not RetainedSeasonListRequestMatches(request) then return false
    scene = m.top.GetScene()
    if scene = invalid or scene.dialog <> invalid then return false
    return TryReturnVodDetailPaused(request)
end function

function ShowRetainedSeasonList(request as Object, page as Integer) as Boolean
    if m.vodRetainedDetail = invalid or m.vodRetainedDetail.phase <> "paused" then return false
    if not RetainedSeasonListRequestMatches(request) or not m.player.CallFunc("CanPresentVodRetainedPause",request.contentId,request.seriesId) then return false
    scene = m.top.GetScene()
    if scene = invalid or scene.dialog <> invalid then return false
    rows = BuildRetainedSeasonRows(request.contentId,request.seriesId)
    if page < 0 or page*2 >= rows.Count() then return false
    dlg = CreateObject("roSGNode", "StandardMessageDialog")
    if dlg = invalid then return false
    labels = [] : actions = []
    for i = page*2 to page*2+1
        if i < rows.Count()
            row = rows[i]
            text = row.label
            if row.id = request.contentId then text = "Continuar: " + text
            labels.Push(text)
            actions.Push({kind:"select",row:row})
        end if
    end for
    if page > 0 then labels.Push("Página anterior") : actions.Push({kind:"page",page:page-1})
    if (page+1)*2 < rows.Count() then labels.Push("Página siguiente") : actions.Push({kind:"page",page:page+1})
    labels.Push("Cancelar y continuar") : actions.Push({kind:"cancel"})
    m.vodRetainedEpisodeList = {dialog:dlg,request:request,actions:actions}
    if not dlg.ObserveField("buttonSelected","OnRetainedEpisodeListAction") or not dlg.ObserveField("wasClosed","OnRetainedEpisodeListAction")
        RetireRetainedEpisodeList()
        return false
    end if
    dlg.title = "Episodios de la temporada actual"
    dlg.message = ["En pausa · Elige un episodio o vuelve al video.", "Página " + (page+1).ToStr()]
    dlg.buttons = labels
    scene.dialog = dlg
    return true
end function

sub RetireRetainedEpisodeList()
    owner = m.vodRetainedEpisodeList
    m.vodRetainedEpisodeList = invalid
    if owner = invalid then return
    owner.dialog.UnobserveField("buttonSelected")
    owner.dialog.UnobserveField("wasClosed")
    scene = m.top.GetScene()
    if scene <> invalid and scene.dialog <> invalid and owner.dialog.IsSameNode(scene.dialog) then scene.dialog = invalid
    owner.dialog.close = true
end sub

sub OnRetainedEpisodeListAction(event as Object)
    owner = m.vodRetainedEpisodeList
    sender = event.GetRoSGNode()
    if owner = invalid or sender = invalid or not owner.dialog.IsSameNode(sender) then return
    field = event.GetField()
    selected = event.GetData()
    if field = "wasClosed"
        if selected <> true then return
    else if field = "buttonSelected"
        if (Type(selected) <> "Integer" and Type(selected) <> "roInt") then return
        if selected < 0 or selected >= owner.actions.Count() then return
    else
        return
    end if
    scene = m.top.GetScene()
    if scene = invalid then return
    if scene.dialog <> invalid and not owner.dialog.IsSameNode(scene.dialog)
        RetireRetainedEpisodeList()
        return
    end if
    action = {kind:"cancel"}
    if field = "buttonSelected"
        ' Sólo una selección del diálogo visible puede cambiar episodio.
        ' El cierre terminal conserva su propio retorno al renderer.
        if scene.dialog = invalid or sender.wasClosed = true then return
        action = owner.actions[selected]
    end if
    RetireRetainedEpisodeList()
    request = owner.request
    if not RetainedSeasonListRequestMatches(request) or m.vodRetainedDetail = invalid or m.vodRetainedDetail.phase <> "paused" then return
    if not m.player.CallFunc("CanPresentVodRetainedPause",request.contentId,request.seriesId) then return
    if action.kind = "page"
        if ShowRetainedSeasonList(request,action.page) then return
    else if action.kind = "select" and action.row.id <> request.contentId
        for each row in BuildRetainedSeasonRows(request.contentId,request.seriesId)
            if row.id = action.row.id and row.index = action.row.index
                target = m.vodDetailSeasons[m.vodDetailSeasonIdx].episodes[row.index]
                ClosePlayer(false)
                m.vodDetailEpisodeIdx = row.index
                m.vodDetailData = m.vodDetailSeriesData
                OpenVodEpisodeDetail(target)
                return
            end if
        end for
    end if
    ResumeRetainedVodDetail()
end sub
