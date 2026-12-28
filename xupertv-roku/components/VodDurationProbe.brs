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
    dur = event.GetData()
    if dur <> invalid and dur > 60
        m.vodDuration = dur
        if m.osdMode = "vod"
            UpdateVodOsdMeta()
            UpdateVodProgress(CurPos())
        end if
    end if
end sub
