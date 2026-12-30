function UnavailableStorageRead(key as String) as Dynamic
    if key = "favoritesScopedV1" then return invalid
    return m.keys[key]
end function
sub Main()
    m.failures = 0
    registry = {keys:{historyScopedV1:"[{""_historyScope"":""fixture-scope""}]",watchProgress:"[]",favoritesScopedV1:"[]"},reads:0,Exists:SampleExists,Read:SampleRead}
    oversized = "[]"
    for index = 1 to 8192
        oversized += " "
    end for
    registry.keys.watchProgress = oversized
    check_value("Progress diagnostic uses the playback reader bound", "Historial: 1 · Progreso: No determinado · Favoritos: 0", BuildSettingsStoragePresentation(registry,"fixture-scope"))
    registry.keys.watchProgress = "[]"
    registry.keys.historyScopedV1 = "[{""_historyScope"":""fixture-scope"",""_homeContinueScope"":""other""}]"
    check_value("Conflicting history ownership cannot be measured", "Historial: No determinado · Progreso: 0 · Favoritos: 0", BuildSettingsStoragePresentation(registry,"fixture-scope"))
    registry.keys.historyScopedV1 = "[{""_historyScope"":""other"",""_homeContinueScope"":""fixture-scope""}]"
    check_value("Conflicting continue ownership cannot be reported empty", "Historial: No determinado · Progreso: 0 · Favoritos: 0", BuildSettingsStoragePresentation(registry,"fixture-scope"))
    registry.keys.historyScopedV1 = "[{""legacy"":true},{""_historyScope"":""fixture-scope""}]"
    registry.keys.favoritesScopedV1 = "[{""scope"":""fixture-scope"",""items"":[{}]},{""scope"":""other"",""items"":[]},{""scope"":""other"",""items"":[]}]"
    check_value("Duplicate foreign group invalidates authoritative favorites", "Historial: 1 · Progreso: 0 · Favoritos: No determinado", BuildSettingsStoragePresentation(registry,"fixture-scope"))
    registry.keys.favoritesScopedV1 = "[{""scope"":""fixture-scope"",""items"":[{}]},{""scope"":""other"",""items"":{}}]"
    check_value("Malformed foreign group invalidates authoritative favorites", "Historial: 1 · Progreso: 0 · Favoritos: No determinado", BuildSettingsStoragePresentation(registry,"fixture-scope"))
    registry.keys.favoritesScopedV1 = "[]"
    registry.Read = UnavailableStorageRead
    check_value("Failed existing-key read remains unknown", "Historial: 1 · Progreso: 0 · Favoritos: No determinado", BuildSettingsStoragePresentation(registry,"fixture-scope"))
    print "FAILURES=";m.failures
end sub
