function SettingsScopedEntryCount(reg as Object, key as String, field as String, scope as String, grouped as Boolean) as Dynamic
    if not reg.Exists(key) then return 0
    raw = reg.Read(key)
    if Len(raw) > 32768 then return invalid
    raw = raw.Trim()
    if Len(raw) < 2 or Left(raw, 1) <> "[" or Right(raw, 1) <> "]" then return invalid
    entries = ParseJSON(raw)
    if Type(entries) <> "roArray" then return invalid
    count = 0
    found = false
    for each entry in entries
        if Type(entry) <> "roAssociativeArray" then return invalid
        if entry[field] = scope
            if grouped
                if found or Type(entry.items) <> "roArray" then return invalid
                found = true
                count = entry.items.Count()
                if entry.DoesExist("vodItems")
                    if Type(entry.vodItems) <> "roArray" then return invalid
                    count += entry.vodItems.Count()
                end if
            else
                count++
            end if
        end if
    end for
    return count
end function

function SettingsStorageCountLabel(value as Dynamic) as String
    if value = invalid then return "No determinado"
    return value.ToStr()
end function

function BuildSettingsStoragePresentation(reg as Object, scope as Dynamic) as String
    if reg = invalid or not IsWatchScope(scope) then return "Contexto local no disponible."
    history = SettingsScopedEntryCount(reg, "historyScopedV1", "_historyScope", scope, false)
    progress = SettingsScopedEntryCount(reg, "watchProgress", "scope", scope, false)
    favorites = SettingsScopedEntryCount(reg, "favoritesScopedV1", "scope", scope, true)
    return "Historial: " + SettingsStorageCountLabel(history) + " · Progreso: " + SettingsStorageCountLabel(progress) + " · Favoritos: " + SettingsStorageCountLabel(favorites)
end function
