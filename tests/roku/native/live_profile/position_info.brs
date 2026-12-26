' Sólo conserva identidad y reloj en memoria; nunca imprime valores crudos.
function XprRenderSample(current as Dynamic, previous as Dynamic) as Object
    if Type(current) <> "roAssociativeArray" then return {}
    if not XprLiveBounded(current.clip_id, 0, 2147483647) then return {}
    if Int(current.clip_id) <> current.clip_id then return {}
    if not XprLiveBounded(current.epoch, 0, 1) then return {}
    if Int(current.epoch) <> current.epoch then return {}
    nextSample = {clip_id:current.clip_id, epoch:current.epoch}
    fields = {}
    for each key in ["audio", "video"]
        if XprLiveBounded(current[key], 0, 2147483647)
            nextSample[key] = current[key]
            if previous <> invalid and previous.clip_id = current.clip_id and previous.epoch = current.epoch
                if previous[key] <> invalid and current[key] >= previous[key]
                    fields[key + "_render_advanced"] = current[key] > previous[key]
                end if
            end if
        end if
    end for
    return {fields:fields, sample:nextSample}
end function

sub XprAddRenderEvidence(row as Object, kind as String, elapsed as Integer)
    if kind = "source_start" or kind = "state_mismatch" or kind = "hidden"
        m.xprRenderPrior = invalid
    else if kind = "state" and m.video.state <> "playing"
        m.xprRenderPrior = invalid
    else if kind = "sample"
        if m.video.state <> "playing" or not m.video.HasField("positionInfo")
            m.xprRenderPrior = invalid
            return
        end if
        if m.xprRenderPrior <> invalid
            if elapsed <= m.xprRenderPriorAt or elapsed - m.xprRenderPriorAt > 3500 then m.xprRenderPrior = invalid
        end if
        evidence = XprRenderSample(m.video.positionInfo, m.xprRenderPrior)
        m.xprRenderPrior = evidence.sample
        m.xprRenderPriorAt = elapsed
        if evidence.fields <> invalid
            for each key in evidence.fields
                row[key] = evidence.fields[key]
            end for
        end if
    end if
end sub
