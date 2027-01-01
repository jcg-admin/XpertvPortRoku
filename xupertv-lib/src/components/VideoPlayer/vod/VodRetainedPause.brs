function RetainedVodPauseOwnerMatches(owner as Dynamic) as Boolean
    if owner = invalid or m.video = invalid then return false
    if owner.scope <> m.vodWatchAttemptScope or m.vodWatchAttemptScope <> CurrentWatchScope() then return false
    if m.vodPlaybackCatalogContext = invalid or owner.catalogContext <> m.vodPlaybackCatalogContext then return false
    if CurrentPortalCatalogContext() <> owner.catalogContext then return false
    if m.osdMode <> "vod" or m.vodSourceInstalled <> true or m.vodPlaybackState <> "PLAYBACK_PLAYING" then return false
    if m.video.content = invalid or m.videoStateHasNoticeEpoch <> true then return false
    if m.playingBridge = true or m.bridgeUsed = true or m.bridgeTask <> invalid or m.tsProxyTask <> invalid then return false
    if m.vodStartupSeekAnchor <> invalid or m.vodRetrySeek <> invalid or m.vodSeekIntent <> invalid then return false
    if m.pendingVodSeek <> invalid and m.pendingVodSeek > 0 then return false
    if not owner.renderer.IsSameNode(m.video) then return false
    if m.top.vodContentId <> owner.contentId or m.top.vodSeriesContentId <> owner.seriesId then return false
    if m.rendererVodTitle <> owner.contentId or m.rendererVodSeries <> owner.seriesId then return false
    return m.vodGen = owner.generation and m.audioMenuPlaybackSerial = owner.attempt and m.video.playbackNoticeEpoch = owner.epoch
end function

function CanRequestRetainedSeasonList(contentId as String, seriesId as String) as Boolean
    if contentId = "" or seriesId = "" or m.video = invalid or m.video.state <> "playing" then return false
    if m.vodRetainedPause <> invalid or m.top.displayMode <> "fullscreen" then return false
    epoch = m.video.playbackNoticeEpoch
    if Type(epoch) <> "Integer" and Type(epoch) <> "roInt" then return false
    owner = {renderer:m.video,generation:m.vodGen,attempt:m.audioMenuPlaybackSerial,epoch:epoch,contentId:contentId,seriesId:seriesId,scope:m.vodWatchAttemptScope,catalogContext:m.vodPlaybackCatalogContext}
    return RetainedVodPauseOwnerMatches(owner)
end function

function RequestVodRetainedPause(contentId as String, seriesId as String, episodeList = invalid as Dynamic) as Boolean
    ' Solicitar no acredita pausa ni autoriza ocultar o mover el Video.
    if contentId = "" or m.video = invalid then return false
    if episodeList <> invalid
        if Type(episodeList) <> "roAssociativeArray" or not CanRequestRetainedSeasonList(contentId,seriesId) then return false
        if episodeList.generation <> m.vodGen or episodeList.attempt <> m.audioMenuPlaybackSerial or episodeList.rendererEpoch <> m.video.playbackNoticeEpoch then return false
    end if
    epoch = m.video.playbackNoticeEpoch
    if Type(epoch) <> "Integer" and Type(epoch) <> "roInt" then return false
    owner = {renderer:m.video, generation:m.vodGen, attempt:m.audioMenuPlaybackSerial, epoch:epoch, contentId:contentId, seriesId:seriesId, scope:m.vodWatchAttemptScope, catalogContext:m.vodPlaybackCatalogContext}
    if not RetainedVodPauseOwnerMatches(owner) then return false
    if m.vodRetainedPause <> invalid
        if RetainedVodPauseOwnerMatches(m.vodRetainedPause) then return true
        CancelVodRetainedPause()
    end if
    if m.video.state = "paused"
        ' La pausa ya proyectada del mismo renderer no necesita otro comando.
        if m.top.state <> "paused" then return false
        if m.vodPauseIntent <> invalid
            if m.vodPauseIntent.expected = "playing" then return false
        end if
        m.vodRetainedPause = owner
        m.top.vodRetainedPauseStatus = "paused"
        return true
    end if
    if m.video.state <> "playing" then return false
    m.vodRetainedPause = owner
    m.top.vodRetainedPauseStatus = "pending"
    m.video.control = "pause"
    return true
end function

sub ApplyVodRetainedPauseNotice(renderer as Object, state as String, epoch as Integer)
    owner = m.vodRetainedPause
    if owner = invalid or renderer = invalid or m.video = invalid then return
    if not renderer.IsSameNode(m.video) or epoch <> m.video.playbackNoticeEpoch then return
    if not RetainedVodPauseOwnerMatches(owner)
        CancelVodRetainedPause()
        return
    end if
    if state <> m.video.state then return
    if state = "paused"
        m.top.vodRetainedPauseStatus = "paused"
    else if state <> "playing" or m.top.vodRetainedPauseStatus = "paused"
        CancelVodRetainedPause()
    end if
end sub

sub CancelVodRetainedPause()
    ' Revocar el permiso de retener no equivale a reanudar ni a detener.
    m.vodRetainedPause = invalid
    m.top.vodRetainedPauseStatus = "idle"
end sub

function CanPresentVodRetainedPause(contentId as String, seriesId as String) as Boolean
    owner = m.vodRetainedPause
    if owner = invalid then return false
    if owner.contentId <> contentId or owner.seriesId <> seriesId then return false
    if not RetainedVodPauseOwnerMatches(owner) then return false
    return m.top.vodRetainedPauseStatus = "paused" and m.video.state = "paused"
end function

function ResumeVodRetainedPause(contentId as String, seriesId as String) as Boolean
    if not CanPresentVodRetainedPause(contentId, seriesId) then return false
    if m.top.visible <> true then return false
    CancelVodRetainedPause()
    m.video.control = "resume"
    return true
end function
