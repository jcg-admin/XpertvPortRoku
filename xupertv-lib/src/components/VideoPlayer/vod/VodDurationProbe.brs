sub StartVodDurTask(url as String, headers as Dynamic)
    StopVodDurTask()
    dt = CreateObject("roSGNode", "VodDurTask")
    if dt = invalid then return
    dt.generation = m.vodGen
    dt.url = url
    dt.headers = headers
    if not dt.ObserveField("duration", "OnVodDurDone") then return
    m.vodDurTask = dt
    dt.control = "RUN"
end sub
sub StopVodDurTask()
    retiringTask = m.vodDurTask
    m.vodDurTask = invalid
    if retiringTask <> invalid
        retiringTask.UnobserveField("duration")
        retiringTask.cancelled = true
        retiringTask.control = "STOP"
    end if
end sub
sub OnVodDurDone(event as Object)
    src = event.GetRoSGNode()
    if src = invalid or m.vodDurTask = invalid then return
    if not src.isSameNode(m.vodDurTask) then return
    if src.generation <> m.vodGen then return
    if m.osdMode = "vod"
        if m.vodPlaybackState = "PLAYBACK_FAILED" or m.vodPlaybackState = "PLAYBACK_FINISHED" or m.vodPlaybackState = "PLAYBACK_CANCELLED" then return
        if m.vodSourceInstalled = true and m.video <> invalid
            if m.vodPlaybackState = "PLAYBACK_PLAYING"
                ' Video puede adelantar su aviso terminal en la cola.
                if m.video.state = "error" or m.video.state = "finished" then return
            end if
            ' El cálculo PTS es provisional. No sustituir el reloj nativo
            ' ya aceptado, incluso si una interrupción suspendió SyncVodDuration.
            if m.vodPreviousNativeDuration = invalid and m.vodDuration <> invalid and m.video.duration <> invalid
                if m.video.duration > 0 and m.vodDuration = Int(m.video.duration) then return
            end if
        end if
    end if
    dur = event.GetData()
    if dur <> invalid and dur > 60
        m.vodDuration = dur
        if m.osdMode = "vod"
            UpdateVodOsdMeta()
            UpdateVodProgress(CurPos())
        end if
    end if
end sub
