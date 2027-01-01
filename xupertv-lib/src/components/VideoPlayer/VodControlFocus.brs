function VodControlEpisodeAction(direction as String) as Dynamic
    if m.osdMode <> "vod" or m.video = invalid or m.vodSourceInstalled <> true or m.vodIgnoreTerminal = true then return invalid
    if m.vodPlaybackState = "PLAYBACK_CANCELLED" or m.vodPlaybackState = "PLAYBACK_FAILED" or m.vodPlaybackState = "PLAYBACK_FINISHED" then return invalid
    if m.video.content = invalid then return invalid
    if m.video.state <> "playing" and m.video.state <> "paused" then return invalid
    episode = m.top.episodeNavigation
    if Type(episode) <> "roAssociativeArray" then return invalid
    if episode.epoch = invalid or episode.contentId <> m.top.vodContentId or episode.seriesId <> m.top.vodSeriesContentId then return invalid
    if SafeStr(episode.contentId) = "" or SafeStr(episode.seriesId) = "" then return invalid
    target = invalid
    targetSeries = ""
    if direction = "previous"
        target = episode.previousId
        targetSeries = SafeStr(episode.previousSeriesId)
    else if direction = "next"
        target = episode.nextId
        targetSeries = SafeStr(episode.nextSeriesId)
    end if
    if Type(target) <> "String" and Type(target) <> "roString" then return invalid
    if target.Trim() = "" then return invalid
    if direction = "previous" and episode.previousPending = true then return invalid
    if direction = "next" and episode.nextPending = true then return invalid
    if targetSeries = "" then targetSeries = episode.seriesId
    if target = episode.contentId and targetSeries = episode.seriesId then return invalid
    return {epoch:episode.epoch,contentId:episode.contentId,seriesId:episode.seriesId,targetId:target,targetSeriesId:targetSeries,direction:direction}
end function

sub RefreshVodControlSurface()
    for each side in ["previous","next"]
        nodeId = "vodPreviousEpisode"
        if side = "next" then nodeId = "vodNextEpisode"
        label = m.top.FindNode(nodeId)
        if label <> invalid
            label.visible = VodControlEpisodeAction(side) <> invalid
            selected = side = "previous" and m.vodControlIndex = 0
            selected = selected or (side = "next" and m.vodControlIndex = 4)
            if not label.visible and selected
                m.vodControlIndex = invalid
                m.vodControlEpisodeAction = invalid
                if m.vodControlHighlight <> invalid then m.vodControlHighlight.visible = false
            end if
        end if
    end for
end sub

function OpenVodSurfaceMenu(rowId as String, episode = invalid as Dynamic) as Boolean
    if not OpenPlayerMenu("vod") then return false
    if rowId = "" or m.menuRows = invalid then return true
    for i = 0 to m.menuRows.Count() - 1
        row = m.menuRows[i]
        if row.id = rowId
            ' El menú sigue siendo la autoridad de selección de pista y episodio.
            if episode = invalid or (row.episode <> invalid and FormatJson(row.episode) = FormatJson(episode))
                m.menuCursor = i
                if row.hasSub = true or episode <> invalid then return HandleMenuKey("OK")
                RenderPlayerMenu()
                return true
            end if
        end if
    end for
    return true
end function

function HandleVodControlKey(key as String) as Boolean
    ' La tecla física Play/Pausa y los atajos de transporte conservan su ruta.
    if key <> "up" and key <> "down" and key <> "left" and key <> "right" and key <> "OK" and key <> "back" then return false
    if m.osdMode <> "vod" or m.top.displayMode <> "fullscreen" or m.menuOpen = true then return false
    if m.video = invalid or m.osd = invalid then return false
    if m.video.content = invalid or m.vodSourceInstalled <> true then return false
    if m.vodPlaybackState = "PLAYBACK_CANCELLED" or m.vodPlaybackState = "PLAYBACK_FAILED" or m.vodPlaybackState = "PLAYBACK_FINISHED" then return false
    buffering = m.video.state = "buffering"
    if not buffering and m.video.state <> "playing" and m.video.state <> "paused" then return false
    if key = "back" and m.osd.visible = true
        RetireOsdTimer()
        m.vodControlIndex = invalid
        m.vodControlEpisodeAction = invalid
        if m.vodControlHighlight <> invalid then m.vodControlHighlight.visible = false
        m.osd.visible = false
        return true
    end if
    if m.vodControlHighlight = invalid then m.vodControlHighlight = m.top.FindNode("vodControlHighlight")
    if m.vodControlHighlight = invalid then return false
    RefreshVodControlSurface()
    previous = VodControlEpisodeAction("previous")
    following = VodControlEpisodeAction("next")
    first = 1
    last = 3
    if previous <> invalid then first = 0
    if following <> invalid then last = 4
    active = m.osd.visible = true and m.vodControlHighlight.visible = true and m.vodControlIndex <> invalid
    if buffering
        if not active and key <> "up" and key <> "down" and key <> "OK" then return false
        if active and m.vodControlIndex = 8 and key = "OK" then return OpenVodSurfaceMenu("")
        m.vodControlIndex = 8
        m.vodControlReturnIndex = 2
    else if not active
        if key <> "up" and key <> "down" and key <> "OK" then return false
        m.vodControlIndex = 2
        m.vodControlReturnIndex = 2
    else if m.vodControlIndex < 5 and (m.vodControlIndex < first or m.vodControlIndex > last)
        ' Una opción que desaparece no se convierte en otro comando al pulsar OK.
        m.vodControlIndex = 2
    else if key = "down"
        if m.vodControlIndex < 5
            m.vodControlReturnIndex = m.vodControlIndex
            below = [5,6,6,7,8]
            m.vodControlIndex = below[m.vodControlIndex]
        end if
    else if key = "up"
        if m.vodControlIndex >= 5
            above = [1,2,3,4]
            m.vodControlIndex = above[m.vodControlIndex - 5]
            if m.vodControlReturnIndex <> invalid
                if m.vodControlReturnIndex >= first and m.vodControlReturnIndex <= last then m.vodControlIndex = m.vodControlReturnIndex
            end if
            if m.vodControlIndex < first then m.vodControlIndex = first
            if m.vodControlIndex > last then m.vodControlIndex = last
        end if
    else if key = "left"
        if m.vodControlIndex < 5
            if m.vodControlIndex > first then m.vodControlIndex--
        else if m.vodControlIndex > 5
            m.vodControlIndex--
            m.vodControlReturnIndex = invalid
        end if
    else if key = "right"
        if m.vodControlIndex < 5
            if m.vodControlIndex < last then m.vodControlIndex++
        else if m.vodControlIndex < 8
            m.vodControlIndex++
            m.vodControlReturnIndex = invalid
        end if
    else if key = "OK"
        if m.vodControlIndex = 0 or m.vodControlIndex = 4
            action = previous
            rowId = "previousEpisode"
            if m.vodControlIndex = 4
                action = following
                rowId = "nextEpisode"
            end if
            if action <> invalid and m.vodControlEpisodeAction <> invalid
                if FormatJson(action) = FormatJson(m.vodControlEpisodeAction) then return OpenVodSurfaceMenu(rowId, action)
            end if
        else if m.vodControlIndex >= 5
            rows = ["audio","subs","quality",""]
            return OpenVodSurfaceMenu(rows[m.vodControlIndex - 5])
        else
            commands = ["seekback","playpause","seekfwd"]
            m.top.transport = commands[m.vodControlIndex - 1]
        end if
    end if
    m.vodControlEpisodeAction = invalid
    if m.vodControlIndex = 0 then m.vodControlEpisodeAction = previous
    if m.vodControlIndex = 4 then m.vodControlEpisodeAction = following
    controls = ["vodPreviousEpisode","vodSeekBackHint","vodPlayPauseHint","vodSeekForwardHint","vodNextEpisode","vodAudioHint","vodSubtitleHint","vodQualityHint","vodOptionsHint"]
    target = m.top.FindNode(controls[m.vodControlIndex])
    if target = invalid then return false
    left = target.translation[0]
    top = target.translation[1]
    right = left + target.width
    bottom = top + target.height
    iconIds = ["","vodSeekBackIcon","vodPlayRing","vodSeekForwardIcon","","","","","vodOptionsIcon"]
    icon = invalid
    if iconIds[m.vodControlIndex] <> "" then icon = m.top.FindNode(iconIds[m.vodControlIndex])
    if icon <> invalid
        if icon.translation[0] < left then left = icon.translation[0]
        if icon.translation[1] < top then top = icon.translation[1]
        if icon.translation[0] + icon.width > right then right = icon.translation[0] + icon.width
        if icon.translation[1] + icon.height > bottom then bottom = icon.translation[1] + icon.height
    end if
    m.vodControlHighlight.translation = [left - 4, top - 4]
    m.vodControlHighlight.frameWidth = right - left + 8
    m.vodControlHighlight.frameHeight = bottom - top + 8
    m.vodControlHighlight.visible = true
    ShowOSD()
    return true
end function
