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
    return record.position > 0 and record.position <= 86400
end function

sub ObserveVodWatchProgress(progress as Object, now as Integer)
    ' Un salto o primera muestra no confirma reproducción del intento.
    if not IsWatchProgressRecord(progress)
        m.vodWatchProgressSample = invalid
        return
    end if
    previous = m.vodWatchProgressSample
    m.vodWatchProgressSample = {contentId:progress.contentId, seriesId:progress.seriesId, generation:progress.generation, attempt:progress.attempt, position:progress.position}
    if previous = invalid then return
    if previous.generation <> progress.generation or previous.attempt <> progress.attempt then return
    if previous.contentId <> progress.contentId or previous.seriesId <> progress.seriesId then return
    if progress.position <= previous.position or progress.position - previous.position > 10 then return
    if m.vodWatchProgressLastWrite <> invalid
        if now < m.vodWatchProgressLastWrite
            m.vodWatchProgressLastWrite = now
            return
        end if
        if now - m.vodWatchProgressLastWrite < 15 then return
    end if
    m.vodWatchProgressLastWrite = now
    reg = CreateObject("roRegistrySection", "jglcustoms")
    if reg = invalid then return
    records = []
    if reg.Exists("watchProgress")
        raw = reg.Read("watchProgress")
        if Len(raw) <= 8192
            decoded = ParseJson(raw)
            if Type(decoded) = "roArray" then records = decoded
        end if
    end if
    ' Sólo se persiste identidad de contenido y segundos; no URL ni respuesta.
    out = [{contentId:progress.contentId, seriesId:progress.seriesId, position:progress.position}]
    for each record in records
        if out.Count() >= 10 then exit for
        if IsWatchProgressRecord(record)
            if record.contentId <> progress.contentId or record.seriesId <> progress.seriesId
                out.Push({contentId:record.contentId, seriesId:record.seriesId, position:record.position})
            end if
        end if
    end for
    if reg.Write("watchProgress", FormatJson(out)) then reg.Flush()
end sub
