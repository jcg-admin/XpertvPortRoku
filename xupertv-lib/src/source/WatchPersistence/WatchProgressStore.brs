function IsWatchInteger(value as Dynamic) as Boolean
    kind = LCase(Type(value))
    return kind = "integer" or kind = "roint" or kind = "rointeger" or kind = "longinteger" or kind = "rolonginteger"
end function

function WatchTrackLanguage(value as Dynamic) as Dynamic
    if Type(value) <> "String" and Type(value) <> "roString" then return invalid
    if Len(value) < 2 or Len(value) > 35 then return invalid
    tag = LCase(value.Trim())
    if tag <> value or tag = "und" or Left(tag,4) = "und-" then return invalid
    pattern = CreateObject("roRegex", "^[a-z]{2,3}(-[a-z0-9]{2,8})*$", "")
    if pattern = invalid or not pattern.IsMatch(tag) then return invalid
    return tag
end function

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
    if not IsWatchInteger(record.position) then return false
    if record.position <= 0 or record.position > 86400 then return false
    if record.scope <> invalid and not IsWatchScope(record.scope) then return false
    if record.duration <> invalid
        if not IsWatchInteger(record.duration) then return false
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

function ProjectWatchRecord(record as Object) as Object
    result = {contentId:record.contentId, seriesId:record.seriesId, position:Int(record.position)}
    if IsWatchScope(record.scope) then result.scope = record.scope
    if record.duration <> invalid then result.duration = Int(record.duration)
    if record.completed = true then result.completed = true
    audio = WatchTrackLanguage(record.audioLanguage)
    if audio <> invalid then result.audioLanguage = audio
    if record.subtitleMode = "off"
        result.subtitleMode = "off"
    else if record.subtitleMode = "language" or record.subtitleMode = "external"
        subtitle = WatchTrackLanguage(record.subtitleLanguage)
        if subtitle <> invalid
            result.subtitleMode = record.subtitleMode
            result.subtitleLanguage = subtitle
        end if
    end if
    return result
end function

function WriteVodWatchRecord(progress as Object) as Boolean
    if not IsWatchProgressRecord(progress) or not IsWatchScope(progress.scope) then return false
    if progress.scope <> CurrentWatchScope() then return false
    reg = CreateObject("roRegistrySection", "jglcustoms")
    if reg = invalid then return false
    records = []
    existed = reg.Exists("watchProgress")
    raw = ""
    if existed
        raw = reg.Read("watchProgress")
        if Type(raw) <> "String" and Type(raw) <> "roString" then return false
        if Len(raw) > 8192 then return false
        records = ParseJSON(raw)
        if Type(records) <> "roArray" then return false
    end if
    current = ProjectWatchRecord(progress)
    ' Conservar preferencias del mismo título sólo cuando su identidad es única.
    priorMatch = invalid
    matches = 0
    for each record in records
        if IsWatchProgressRecord(record) and record.scope = progress.scope
            if record.contentId = progress.contentId and record.seriesId = progress.seriesId
                matches++
                priorMatch = ProjectWatchRecord(record)
            end if
        end if
    end for
    if matches = 1
        if current.audioLanguage = invalid and priorMatch.audioLanguage <> invalid then current.audioLanguage = priorMatch.audioLanguage
        if current.subtitleMode = invalid and priorMatch.subtitleMode <> invalid
            current.subtitleMode = priorMatch.subtitleMode
            if priorMatch.subtitleLanguage <> invalid then current.subtitleLanguage = priorMatch.subtitleLanguage
        end if
    end if
    ' Sólo identidad, segundos y preferencias explícitas. No URL ni respuesta.
    if records.Count() > 0 and IsWatchProgressRecord(records[0])
        prior = ProjectWatchRecord(records[0])
        if prior.scope = current.scope and prior.contentId = current.contentId and prior.seriesId = current.seriesId and prior.position = current.position and prior.duration = current.duration and prior.completed = current.completed
            if prior.audioLanguage = current.audioLanguage and prior.subtitleMode = current.subtitleMode and prior.subtitleLanguage = current.subtitleLanguage then return false
        end if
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
    if Len(encoded) > 8192 or CurrentWatchScope() <> progress.scope then return false
    ' No sustituir cambios ocurridos desde la lectura ni confirmar otro contexto.
    if not VodWatchStorageMatches(reg, existed, raw) then return false
    if CurrentWatchScope() <> progress.scope then return false
    accepted = reg.Write("watchProgress", encoded)
    if accepted then accepted = VodWatchStorageMatches(reg, true, encoded)
    if accepted then accepted = CurrentWatchScope() = progress.scope
    if accepted then accepted = reg.Flush()
    if accepted then accepted = VodWatchStorageMatches(reg, true, encoded)
    if accepted then accepted = CurrentWatchScope() = progress.scope
    if accepted then return true
    ' Restaurar sólo nuestra representación; no sobrescribir un valor ajeno.
    if not RestoreVodWatchStorage(reg, existed, raw, encoded)
        ReserveWatchStorageGuard()
    end if
    return false
end function

function VodWatchStorageMatches(reg as Object, existed as Boolean, raw as String) as Boolean
    if reg.Exists("watchProgress") <> existed then return false
    if not existed then return true
    return reg.Read("watchProgress") = raw
end function

function RestoreVodWatchStorage(reg as Object, existed as Boolean, raw as String, encoded as String) as Boolean
    if not VodWatchStorageMatches(reg, existed, raw)
        if not VodWatchStorageMatches(reg, true, encoded) then return false
        restored = false
        if existed
            restored = reg.Write("watchProgress", raw)
        else
            restored = reg.Delete("watchProgress")
        end if
        if not restored then return false
    end if
    if not VodWatchStorageMatches(reg, existed, raw) then return false
    if not reg.Flush() then return false
    return VodWatchStorageMatches(reg, existed, raw)
end function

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
        if IsWatchProgressRecord(record) and record.scope = scope then out.Push(ProjectWatchRecord(record))
    end for
    ' La lectura no concede acceso si su dueño cambió durante la operación.
    if scope <> CurrentWatchScope() then return []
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
                if record.completed <> true then position = Int(record.position)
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
    if not IsWatchInteger(request.position) then return 0
    if request.mode <> "resume" or request.contentId <> contentId or request.seriesId <> seriesId then return 0
    if request.scope = invalid or request.scope <> CurrentWatchScope() then return 0
    position = ReadVodWatchPosition(contentId, seriesId)
    ' Un título y una posición iguales en otro contexto no son el mismo permiso.
    if request.scope <> CurrentWatchScope() then return 0
    if position = invalid or position <> request.position then return 0
    return position
end function
