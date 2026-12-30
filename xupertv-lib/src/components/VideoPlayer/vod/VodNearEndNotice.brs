function BuildVodNearEndNotice() as Dynamic
    if m.vodNextEpisodeProjectionEnabled <> true or m.top = invalid or m.video = invalid then return invalid
    if m.osdMode <> "vod" or m.vodSourceInstalled <> true or m.vodPlaybackState <> "PLAYBACK_PLAYING" then return invalid
    if m.top.visible <> true or m.top.displayMode <> "fullscreen" or m.menuOpen = true then return invalid
    if m.video.state <> "playing" or m.video.content = invalid then return invalid
    if m.positionHasNoticeEpoch <> true or m.videoStateHasNoticeEpoch <> true then return invalid
    if m.playingBridge = true or m.bridgeUsed = true or m.bridgeTask <> invalid then return invalid
    if m.vodManualSeek <> invalid or m.vodRetrySeek <> invalid or m.vodStartupSeekAnchor <> invalid or m.vodWatchTimer <> invalid then return invalid
    if m.pendingVodSeek <> invalid and m.pendingVodSeek > 0 then return invalid
    if VodNextEpisodeMode() = "off" then return invalid
    confirmed = m.vodWatchProgressConfirmed
    if confirmed = invalid then return invalid
    scope = CurrentWatchScope()
    if not IsWatchScope(scope) or scope <> confirmed.scope or scope <> m.vodWatchAttemptScope then return invalid
    if confirmed.generation <> m.vodGen or confirmed.attempt <> m.audioMenuPlaybackSerial then return invalid
    if not IsWatchProgressId(confirmed.seriesId,false) then return invalid
    if confirmed.contentId <> m.top.vodContentId or confirmed.seriesId <> m.top.vodSeriesContentId then return invalid
    if confirmed.contentId <> m.rendererVodTitle or confirmed.seriesId <> m.rendererVodSeries then return invalid
    duration = WatchNativeDuration(m.video.duration)
    position = WatchNativeDuration(m.video.position)
    if duration = invalid or position = invalid then return invalid
    if duration <> confirmed.duration or position <> confirmed.position then return invalid
    remaining = m.video.duration - m.video.position
    if not (remaining > 0 and remaining <= 10) then return invalid
    seconds = Int(remaining)
    if seconds < remaining then seconds++
    navigation = m.top.episodeNavigation
    if Type(navigation) <> "roAssociativeArray" or navigation.epoch = invalid then return invalid
    if navigation.contentId <> confirmed.contentId or navigation.seriesId <> confirmed.seriesId then return invalid
    if navigation.nextPending = true then return invalid
    if not IsWatchProgressId(navigation.nextId,false) or not IsWatchProgressId(navigation.nextSeriesId,false) then return invalid
    if navigation.nextId = confirmed.contentId and navigation.nextSeriesId = confirmed.seriesId then return invalid
    return {direction:"next",epoch:navigation.epoch,contentId:confirmed.contentId,seriesId:confirmed.seriesId,targetId:navigation.nextId,targetSeriesId:navigation.nextSeriesId,pending:false,remainingSeconds:seconds,generation:m.vodGen,attempt:m.audioMenuPlaybackSerial}
end function

function SameVodNearEndOwner(left as Dynamic, right as Dynamic) as Boolean
    if Type(left) <> "roAssociativeArray" or Type(right) <> "roAssociativeArray" then return false
    return left.epoch = right.epoch and left.contentId = right.contentId and left.seriesId = right.seriesId and left.targetId = right.targetId and left.targetSeriesId = right.targetSeriesId and left.generation = right.generation and left.attempt = right.attempt
end function

sub ClearVodNearEndNotice()
    if m.top = invalid then return
    notice = m.top.vodNextEpisodeNotice
    if Type(notice) = "roAssociativeArray" and notice.Count() > 0 then m.top.vodNextEpisodeNotice = {}
end sub

sub RefreshVodNearEndNotice()
    notice = BuildVodNearEndNotice()
    if notice = invalid
        ClearVodNearEndNotice()
        return
    end if
    previous = m.top.vodNextEpisodeNotice
    if SameVodNearEndOwner(previous,notice)
        if previous.remainingSeconds = notice.remainingSeconds then return
    end if
    m.top.vodNextEpisodeNotice = notice
end sub

function GetVodNextEpisodeNotice() as Dynamic
    notice = BuildVodNearEndNotice()
    if notice = invalid then return invalid
    if not SameVodNearEndOwner(m.top.vodNextEpisodeNotice,notice) then return invalid
    return notice
end function

sub OnVodNearEndContextChanged(event as Object)
    sender = event.GetRoSGNode()
    if sender = invalid or m.top = invalid then return
    if not sender.IsSameNode(m.top) then return
    ClearVodNearEndNotice()
end sub
