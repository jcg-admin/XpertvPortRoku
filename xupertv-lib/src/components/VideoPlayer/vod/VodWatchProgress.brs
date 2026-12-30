function IsWatchProgressId(value as Dynamic, allowEmpty as Boolean) as Boolean
    if Type(value) <> "String" and Type(value) <> "roString" then return false
    if Len(value) = 0 then return allowEmpty
    if Len(value) > 128 then return false
    allowed = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789._-"
    for i = 1 to Len(value)
        if Instr(1, allowed, Mid(value, i, 1)) = 0 then return false
    end for
    return true
end function

function IsWatchProgressRecord(record as Dynamic) as Boolean
    if Type(record) <> "roAssociativeArray" then return false
    if not IsWatchProgressId(record.contentId, false) or not IsWatchProgressId(record.seriesId, true) then return false
    if Type(record.position) <> "Integer" and Type(record.position) <> "roInt" then return false
    if record.position <= 0 or record.position > 86400 then return false
    if record.scope <> invalid and not IsWatchScope(record.scope) then return false
    if record.duration <> invalid
        if Type(record.duration) <> "Integer" and Type(record.duration) <> "roInt" then return false
        if record.duration < record.position or record.duration > 86400 then return false
    end if
    if record.completed <> invalid
        if Type(record.completed) <> "Boolean" and Type(record.completed) <> "roBoolean" then return false
        if record.completed = true
            if record.duration = invalid then return false
            if record.duration - record.position > 2 then return false
        end if
    end if
    return true
end function

function WatchNativeDuration(value as Dynamic) as Dynamic
    kind = LCase(Type(value))
    if kind <> "integer" and kind <> "roint" and kind <> "float" and kind <> "rofloat" and kind <> "double" and kind <> "rodouble" then return invalid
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
    SaveVodWatchProgress(confirmed, now, false)
end sub

function ProjectWatchRecord(record as Object) as Object
    result = {contentId:record.contentId, seriesId:record.seriesId, position:record.position}
    if IsWatchScope(record.scope) then result.scope = record.scope
    if record.duration <> invalid then result.duration = record.duration
    if record.completed = true then result.completed = true
    return result
end function

sub SaveVodWatchProgress(progress as Object, now as Integer, terminal as Boolean)
    if not IsWatchProgressRecord(progress) or not IsWatchScope(progress.scope) then return
    if m.vodWatchProgressLastWrite <> invalid
        if now < m.vodWatchProgressLastWrite
            m.vodWatchProgressLastWrite = now
            return
        end if
        if not terminal and now - m.vodWatchProgressLastWrite < 15 then return
    end if
    if progress.scope <> CurrentWatchScope() then return
    reg = CreateObject("roRegistrySection", "jglcustoms")
    if reg = invalid then return
    records = []
    if reg.Exists("watchProgress")
        raw = reg.Read("watchProgress")
        if Len(raw) > 8192 then return
        records = ParseJSON(raw)
        if Type(records) <> "roArray" then return
    end if
    current = ProjectWatchRecord(progress)
    ' Sólo identidad, segundos y evidencia explícita de término. No URL ni respuesta.
    if records.Count() > 0 and IsWatchProgressRecord(records[0])
        prior = ProjectWatchRecord(records[0])
        if prior.scope = current.scope and prior.contentId = current.contentId and prior.seriesId = current.seriesId and prior.position = current.position and prior.duration = current.duration and prior.completed = current.completed then return
    end if
    out = [current]
    ownCount = 1
    for each record in records
        if Type(record) = "roAssociativeArray" and record.scope = progress.scope and IsWatchProgressRecord(record)
            if record.contentId <> progress.contentId or record.seriesId <> progress.seriesId
                if ownCount < 10
                    out.Push(ProjectWatchRecord(record))
                    ownCount++
                end if
            end if
        else
            ' Conservar otros contextos y registros sin procedencia comprobada.
            out.Push(record)
        end if
    end for
    encoded = FormatJson(out)
    if Len(encoded) > 8192 or CurrentWatchScope() <> progress.scope then return
    if reg.Write("watchProgress", encoded)
        if reg.Flush() then m.vodWatchProgressLastWrite = now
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
    if m.osdMode <> "vod" or m.vodSourceInstalled <> true or m.vodPlaybackState <> "PLAYBACK_PLAYING" then return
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
        if m.video.state <> "paused" and m.video.state <> "playing" then return
        ' La salida explícita consume una única muestra confirmada antes del STOP.
        m.vodWatchReturned = confirmed
        m.vodWatchProgressConfirmed = invalid
        m.vodWatchProgressSample = invalid
        SaveVodWatchProgress(confirmed, now, true)
    else if state = "paused" or state = "stop"
        if state = "paused" and m.video.state <> "paused" then return
        if m.video.state <> "paused" and m.video.state <> "playing" then return
        ' Sólo el último avance comprobado, nunca la posición del aviso terminal.
        SaveVodWatchProgress(confirmed, now, false)
        if state = "stop" then m.vodWatchProgressConfirmed = invalid
    end if
end sub


function ReadVodWatchRecords(reg as Object) as Object
    if not reg.Exists("watchProgress") then return []
    raw = reg.Read("watchProgress")
    if Len(raw) > 8192 then return []
    decoded = ParseJson(raw)
    if Type(decoded) <> "roArray" then return []
    return decoded
end function

function ReadVodWatchSnapshot() as Object
    reg = CreateObject("roRegistrySection", "jglcustoms")
    if reg = invalid then return []
    scope = CurrentWatchScope()
    if scope = invalid then return []
    out = []
    for each record in ReadVodWatchRecords(reg)
        if IsWatchProgressRecord(record) and record.scope = scope then out.Push(record)
    end for
    return out
end function

function FindVodWatchPosition(records as Object, contentId as Dynamic, seriesId as Dynamic) as Dynamic
    if not IsWatchProgressId(contentId, false) or not IsWatchProgressId(seriesId, true) then return invalid
    scope = CurrentWatchScope()
    if scope = invalid then return invalid
    position = invalid
    found = false
    for each record in records
        if IsWatchProgressRecord(record)
            if record.scope = scope and record.contentId = contentId and record.seriesId = seriesId
                if found then return invalid
                found = true
                if record.completed <> true then position = record.position
            end if
        end if
    end for
    return position
end function

function ReadVodWatchPosition(contentId as Dynamic, seriesId as Dynamic) as Dynamic
    ' Consulta local sin activar un salto ni inferir duración o caducidad.
    if not IsWatchProgressId(contentId, false) or not IsWatchProgressId(seriesId, true) then return invalid
    return FindVodWatchPosition(ReadVodWatchSnapshot(), contentId, seriesId)
end function

function ResolveExplicitVodResume(request as Dynamic, contentId as String, seriesId as String) as Integer
    if Type(request) <> "roAssociativeArray" then return 0
    if Type(request.position) <> "Integer" and Type(request.position) <> "roInt" then return 0
    if request.mode <> "resume" or request.contentId <> contentId or request.seriesId <> seriesId then return 0
    if request.scope = invalid or request.scope <> CurrentWatchScope() then return 0
    position = ReadVodWatchPosition(contentId, seriesId)
    if position = invalid or position <> request.position then return 0
    return position
end function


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
