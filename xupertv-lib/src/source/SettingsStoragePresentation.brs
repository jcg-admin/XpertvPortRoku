function SettingsScopedEntryCount(reg as Object, key as String, field as String, scope as String, grouped as Boolean) as Dynamic
    if not reg.Exists(key) then return 0
    raw = reg.Read(key)
    if Type(raw) <> "String" and Type(raw) <> "roString" then return invalid
    limit = 32768
    if key = "watchProgress" then limit = 8192
    if Len(raw) > limit then return invalid
    raw = raw.Trim()
    if Len(raw) < 2 or Left(raw, 1) <> "[" or Right(raw, 1) <> "]" then return invalid
    entries = ParseJSON(raw)
    if Type(entries) <> "roArray" then return invalid
    count = 0
    seen = {}
    for each entry in entries
        if Type(entry) <> "roAssociativeArray" then return invalid
        if grouped
            ' Los favoritos sólo son utilizables cuando toda la colección de grupos es íntegra.
            if not IsWatchScope(entry[field]) or Type(entry.items) <> "roArray" then return invalid
            if seen.DoesExist(entry[field]) then return invalid
            seen[entry[field]] = true
            if entry.DoesExist("vodItems") and Type(entry.vodItems) <> "roArray" then return invalid
            if entry[field] = scope
                count = entry.items.Count()
                if entry.DoesExist("vodItems") then count += entry.vodItems.Count()
            end if
        else
            owner = entry[field]
            if key = "historyScopedV1"
                continueOwner = entry._homeContinueScope
                ' Un registro legado sin vínculo no se asigna por inferencia a este contexto.
                ' Una contradicción que afecta al contexto visible no es un cero medido.
                if IsWatchScope(continueOwner) and continueOwner = scope and (not IsWatchScope(owner) or owner <> scope) then return invalid
                if IsWatchScope(owner) and owner = scope and continueOwner <> invalid
                    if not IsWatchScope(continueOwner) or continueOwner <> scope then return invalid
                end if
            end if
            if IsWatchScope(owner) and owner = scope then count++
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
