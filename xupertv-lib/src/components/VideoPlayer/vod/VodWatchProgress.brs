function WatchNativeDuration(value as Dynamic) as Dynamic
    kind = LCase(Type(value))
    if kind <> "integer" and kind <> "roint" and kind <> "rointeger" and kind <> "float" and kind <> "rofloat" and kind <> "double" and kind <> "rodouble" then return invalid
    if kind = "roint" or kind = "rointeger" then value = value.GetInt()
    if not (value >= 1 and value <= 86400) then return invalid
    return Int(value)
end function

function SameWatchAttempt(previous as Object, current as Object) as Boolean
    if previous = invalid or current = invalid then return false
    return previous.scope = current.scope and previous.generation = current.generation and previous.attempt = current.attempt and previous.contentId = current.contentId and previous.seriesId = current.seriesId
end function

sub ObserveVodWatchProgress(progress as Object, now as Integer)
    ' Un salto o primera muestra no confirma reproducción del intento.
    current = {scope:m.vodWatchAttemptScope, contentId:progress.contentId, seriesId:progress.seriesId, generation:progress.generation, attempt:progress.attempt, position:progress.position}
    if not IsWatchScope(current.scope) or not IsWatchProgressRecord(current)
        m.vodWatchProgressSample = invalid
        m.vodWatchProgressConfirmed = invalid
        return
    end if
    if SameWatchAttempt(m.vodWatchReturned, current) then return
    duration = WatchNativeDuration(progress.duration)
    if duration <> invalid and duration >= current.position then current.duration = duration
    previous = m.vodWatchProgressSample
    m.vodWatchProgressSample = current
    if not SameWatchAttempt(previous, current)
        m.vodWatchProgressConfirmed = invalid
        return
    end if
    if current.position = previous.position
        if previous.duration <> current.duration then m.vodWatchProgressConfirmed = invalid
        return
    end if
    if current.position < previous.position or current.position - previous.position > 10
        m.vodWatchProgressConfirmed = invalid
        return
    end if
    confirmed = {scope:current.scope, contentId:current.contentId, seriesId:current.seriesId, generation:current.generation, attempt:current.attempt, position:current.position}
    if current.duration <> invalid and current.duration = previous.duration then confirmed.duration = current.duration
    m.vodWatchProgressConfirmed = confirmed
    if Type(m.vodSubs) = "roArray" and m.vodSourceInstalled = true
        if m.vodSubs.Count() > 0 then RestoreDurableExternalSubtitlePreference(confirmed)
    end if
    SaveVodWatchProgress(confirmed, now, false)
end sub

sub SaveVodWatchProgress(progress as Object, now as Integer, terminal as Boolean)
    if not IsWatchProgressRecord(progress) or not IsWatchScope(progress.scope) then return
    owner = m.vodWatchProgressWriteOwner
    sameRecord = false
    if owner <> invalid
        sameRecord = owner.scope = progress.scope and owner.contentId = progress.contentId and owner.seriesId = progress.seriesId
    end if
    ' La cadencia limita escrituras consecutivas del mismo registro; no
    ' impide guardar el primer avance comprobado de un título distinto.
    if sameRecord and m.vodWatchProgressLastWrite <> invalid
        if now < m.vodWatchProgressLastWrite
            m.vodWatchProgressLastWrite = now
            return
        end if
        if not terminal and now - m.vodWatchProgressLastWrite < 15 then return
    end if
    CaptureVodWatchTracks(progress)
    if WriteVodWatchRecord(progress)
        m.vodWatchProgressLastWrite = now
        m.vodWatchProgressWriteOwner = {scope:progress.scope, contentId:progress.contentId, seriesId:progress.seriesId}
    end if
end sub


' La identidad sólo proviene del renderer directo y del contexto activo.
function CurrentVodTrackOwner() as Dynamic
    if m.osdMode <> "vod" or m.vodSourceInstalled <> true then return invalid
    if m.video = invalid or m.top = invalid or m.video.content = invalid then return invalid
    if m.bridgeTask <> invalid or m.playingBridge = true or m.bridgeUsed = true then return invalid
    scope = m.vodWatchAttemptScope
    if not IsWatchScope(scope) or scope <> CurrentWatchScope() then return invalid
    context = m.vodPlaybackCatalogContext
    if context = invalid or context <> CurrentPortalCatalogContext() then return invalid
    if not IsWatchProgressId(m.top.vodContentId,false) or not IsWatchProgressId(m.top.vodSeriesContentId,true) then return invalid
    if m.rendererVodTitle <> m.top.vodContentId or m.rendererVodSeries <> m.top.vodSeriesContentId then return invalid
    if m.vodGen = invalid or m.audioMenuPlaybackSerial = invalid then return invalid
    return {scope:scope,catalogContext:context,contentId:m.top.vodContentId,seriesId:m.top.vodSeriesContentId,generation:m.vodGen,attempt:m.audioMenuPlaybackSerial}
end function

function ReadOwnedVodTrackRecord(owner as Object) as Dynamic
    if owner = invalid then return invalid
    found = invalid
    for each record in ReadVodWatchSnapshot()
        if record.scope = owner.scope and record.contentId = owner.contentId and record.seriesId = owner.seriesId
            if found <> invalid then return invalid
            found = record
        end if
    end for
    if not SameWatchAttempt(owner,CurrentVodTrackOwner()) or owner.catalogContext <> m.vodPlaybackCatalogContext then return invalid
    return found
end function

sub CaptureVodWatchTracks(progress as Object)
    ' No reutilizar una selección de una muestra anterior al guardar de nuevo.
    progress.Delete("audioLanguage")
    progress.Delete("subtitleMode")
    progress.Delete("subtitleLanguage")
    owner = CurrentVodTrackOwner()
    if not SameWatchAttempt(progress,owner) then return
    audio = m.nativeAudioPreference
    if audio <> invalid and audio.confirmed = true
        if SameWatchAttempt(audio,owner) and audio.catalogContext = owner.catalogContext and m.currentAudioTrackHasNoticeEpoch = true and m.audioTracksHaveNoticeEpoch = true
            if NativeAudioFieldText(m.video.audioTrack) = audio.trackId and NativeAudioFieldText(m.video.currentAudioTrack) = audio.trackId
                tracks = m.video.availableAudioTracks
                if Type(tracks) = "roArray"
                    count = 0
                    language = ""
                    for each track in tracks
                        if NativeAudioTrackId(track) = audio.trackId
                            count += 1
                            language = NativeAudioLanguageIdentity(track.Language)
                        end if
                    end for
                    if count = 1 and language = audio.language and WatchTrackLanguage(language) <> invalid then progress.audioLanguage = language
                end if
            end if
        end if
    end if
    if m.subLangIdx <> -1
        external = m.externalSubtitleRequest
        if external <> invalid and external.ready = true and m.srtTask = invalid
            if SameWatchAttempt(external,owner) and external.catalogContext = owner.catalogContext and OwnsExternalSubtitleResource(external)
                if Type(m.subCues) = "roArray" and m.video.globalCaptionMode = "Off"
                    if m.subCues.Count() > 0 and UniqueExternalSubtitleLanguageIndex(external.language) = m.subLangIdx
                        progress.subtitleMode = "external"
                        progress.subtitleLanguage = external.language
                    end if
                end if
            end if
        end if
        return
    end if
    caption = m.nativeCaptionPreference
    mode = m.video.globalCaptionMode
    if mode = "Off"
        manual = m.nativeCaptionManualOwner
        if manual <> invalid and manual.kind = "off" and m.captionOffRequested = true
            if SameWatchAttempt(manual,owner) and manual.catalogContext = owner.catalogContext and m.video.subtitleTrack = "" then progress.subtitleMode = "off"
        end if
    else if mode = "On" or mode = "Instant replay" or mode = "When mute"
        if caption <> invalid and caption.confirmed = true
            if SameWatchAttempt(caption,owner) and caption.catalogContext = owner.catalogContext and m.currentSubtitleTrackHasNoticeEpoch = true and m.availableSubtitleTracksHasNoticeEpoch = true
                if CaptionFieldText(m.video.subtitleTrack) = caption.trackId and CaptionFieldText(m.video.currentSubtitleTrack) = caption.trackId
                    tracks = m.video.availableSubtitleTracks
                    if Type(tracks) = "roArray"
                        count = 0
                        language = ""
                        for each track in tracks
                            if CaptionTrackId(track) = caption.trackId
                                count += 1
                                language = NativeCaptionLanguageIdentity(track.Language)
                            end if
                        end for
                        if count = 1 and language = caption.language and WatchTrackLanguage(language) <> invalid
                            progress.subtitleMode = "language"
                            progress.subtitleLanguage = language
                        end if
                    end if
                end if
            end if
        end if
    end if
end sub

sub CommitVodReturnProgress(contentId as String, seriesId as String)
    confirmed = m.vodWatchProgressConfirmed
    if confirmed = invalid then return
    if confirmed.contentId <> contentId or confirmed.seriesId <> seriesId then return
    FinalizeVodWatchProgress("return", CreateObject("roDateTime").AsSeconds())
end sub

sub FinalizeVodWatchProgress(state as String, now as Integer)
    confirmed = m.vodWatchProgressConfirmed
    if confirmed = invalid then return
    if m.osdMode <> "vod" or m.vodSourceInstalled <> true then return
    ' Un fallo terminal no borra el avance ya confirmado del mismo intento.
    ' Sólo la salida explícita puede consumirlo; no reabrir ni marcar fin.
    errorReturn = state = "return" and m.vodPlaybackState = "PLAYBACK_FAILED" and m.video <> invalid
    if errorReturn then errorReturn = m.video.state = "error"
    if m.vodPlaybackState <> "PLAYBACK_PLAYING" and not errorReturn then return
    if m.video = invalid or m.video.content = invalid or m.bridgeTask <> invalid or m.playingBridge = true or m.bridgeUsed = true then return
    if m.rendererVodTitle <> confirmed.contentId or m.rendererVodSeries <> confirmed.seriesId then return
    if m.top.vodContentId <> confirmed.contentId or m.top.vodSeriesContentId <> confirmed.seriesId then return
    if m.vodGen <> confirmed.generation or m.audioMenuPlaybackSerial <> confirmed.attempt then return
    if m.vodStartupSeekAnchor <> invalid or m.vodRetrySeek <> invalid then return
    if m.pendingVodSeek <> invalid and m.pendingVodSeek > 0 then return
    if state = "finished"
        if m.videoStateHasNoticeEpoch <> true or m.video.state <> "finished" then return
        duration = WatchNativeDuration(m.video.duration)
        if duration = invalid or duration <> confirmed.duration then return
        if duration - confirmed.position > 2 then return
        confirmed.completed = true
        navigation = m.top.episodeNavigation
        if m.positionHasNoticeEpoch = true and confirmed.scope = CurrentWatchScope()
            if Type(navigation) = "roAssociativeArray" and navigation.epoch <> invalid
                if confirmed.contentId = navigation.contentId and confirmed.seriesId = navigation.seriesId and confirmed.seriesId <> ""
                    targetSeries = navigation.nextSeriesId
                    if targetSeries = invalid then targetSeries = confirmed.seriesId
                    pending = navigation.nextPending = true
                    hasChild = IsWatchProgressId(navigation.nextId, false) and (navigation.nextId <> confirmed.contentId or targetSeries <> confirmed.seriesId)
                    hasSeason = pending and navigation.nextId = "" and targetSeries <> confirmed.seriesId
                    if IsWatchProgressId(targetSeries, false) and ((not pending and hasChild) or hasSeason)
                        m.vodCompletedEpisode = {owner:confirmed, epoch:navigation.epoch, targetId:navigation.nextId, targetSeriesId:targetSeries,pending:pending}
                    end if
                end if
            end if
        end if
        m.vodWatchProgressConfirmed = invalid
        SaveVodWatchProgress(confirmed, now, true)
    else if state = "return"
        if m.positionHasNoticeEpoch <> true or m.videoStateHasNoticeEpoch <> true then return
        ' El buffer puede suspender la reproducción después de un avance ya
        ' acreditado; guardar esa evidencia, nunca la posición del buffer.
        if m.video.state <> "paused" and m.video.state <> "playing" and m.video.state <> "buffering" and not errorReturn then return
        ' La salida explícita consume una única muestra confirmada antes del STOP.
        m.vodWatchReturned = confirmed
        m.vodWatchProgressConfirmed = invalid
        m.vodWatchProgressSample = invalid
        SaveVodWatchProgress(confirmed, now, true)
    else if state = "paused" or state = "stop"
        if state = "paused" and m.video.state <> "paused" then return
        if m.video.state <> "paused" and m.video.state <> "playing" then return
        ' Pausa y salida guardan el último avance comprobado aun dentro de la
        ' cadencia. El almacén omite representaciones idénticas.
        SaveVodWatchProgress(confirmed, now, true)
        if state = "stop" then m.vodWatchProgressConfirmed = invalid
    end if
end sub

function TakeVodCompletedEpisode() as Dynamic
    ' Consumir la prueba antes de cambiar de título; no reutilizar registro.
    completion = m.vodCompletedEpisode
    m.vodCompletedEpisode = invalid
    if completion = invalid then return invalid
    owner = completion.owner
    if not IsWatchScope(owner.scope) or owner.scope <> CurrentWatchScope() or owner.scope <> m.vodWatchAttemptScope then return invalid
    if m.osdMode <> "vod" or m.vodPlaybackState <> "PLAYBACK_FINISHED" or m.vodSourceInstalled <> true then return invalid
    if m.video = invalid or m.video.content = invalid or m.video.state <> "finished" or m.top.state <> "finished" then return invalid
    if m.vodGen <> owner.generation or m.audioMenuPlaybackSerial <> owner.attempt then return invalid
    if m.rendererVodTitle <> owner.contentId or m.rendererVodSeries <> owner.seriesId then return invalid
    if m.top.vodContentId <> owner.contentId or m.top.vodSeriesContentId <> owner.seriesId then return invalid
    navigation = m.top.episodeNavigation
    if Type(navigation) <> "roAssociativeArray" then return invalid
    if navigation.epoch <> completion.epoch or navigation.contentId <> owner.contentId or navigation.seriesId <> owner.seriesId or navigation.nextId <> completion.targetId then return invalid
    targetSeries = navigation.nextSeriesId
    if targetSeries = invalid then targetSeries = owner.seriesId
    if targetSeries <> completion.targetSeriesId or (navigation.nextPending = true) <> completion.pending then return invalid
    ' Revocar el aviso terminal antes de que Home asigne el sucesor.
    m.top.state = "loading"
    return {epoch:completion.epoch,contentId:owner.contentId,seriesId:owner.seriesId,targetId:completion.targetId,targetSeriesId:completion.targetSeriesId,pending:completion.pending,direction:"next"}
end function
