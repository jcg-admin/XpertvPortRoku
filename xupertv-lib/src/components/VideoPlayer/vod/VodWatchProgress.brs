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
    records = ReadVodWatchRecords(reg)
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
    return ReadVodWatchRecords(reg)
end function

function FindVodWatchPosition(records as Object, contentId as Dynamic, seriesId as Dynamic) as Dynamic
    if not IsWatchProgressId(contentId, false) or not IsWatchProgressId(seriesId, true) then return invalid
    position = invalid
    for each record in records
        if IsWatchProgressRecord(record)
            if record.contentId = contentId and record.seriesId = seriesId
                if position <> invalid then return invalid
                position = record.position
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
    position = ReadVodWatchPosition(contentId, seriesId)
    if position = invalid or position <> request.position then return 0
    return position
end function
