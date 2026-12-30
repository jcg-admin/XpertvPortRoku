function IsWatchScope(value as Dynamic) as Boolean
    return value = "fixture-scope" or value = "other"
end function
function SampleExists(key as String) as Boolean
    return m.keys.DoesExist(key)
end function
function SampleRead(key as String) as String
    m.reads++
    return m.keys[key]
end function
sub Main()
    m.failures = 0
    registry = {keys:{historyScopedV1:"[{""_historyScope"":""fixture-scope"",""title"":""Private title""},{""_historyScope"":""other""},{""_historyScope"":""fixture-scope""}]",watchProgress:"[{""scope"":""fixture-scope""},{""scope"":""other""}]",favoritesScopedV1:"[{""scope"":""fixture-scope"",""items"":[{""title"":""Secret item""},{}]},{""scope"":""other"",""items"":[{}]}]"},reads:0,Exists:SampleExists,Read:SampleRead}
    summary = BuildSettingsStoragePresentation(registry,"fixture-scope")
    check_value("Counts only the verified local context", "Historial: 2 · Progreso: 1 · Favoritos: 2", summary)
    check_value("No private title appears in the diagnostic", true, Instr(1,summary,"Private") = 0 and Instr(1,summary,"Secret") = 0)
    check_value("Reads only three scoped collection keys", 3, registry.reads)
    summary = BuildSettingsStoragePresentation(registry,invalid)
    check_value("Missing verified context does not read registry", 3, registry.reads)
    check_value("Missing context stays explicitly unavailable", "Contexto local no disponible.", summary)
    registry.keys.watchProgress = "malformed"
    summary = BuildSettingsStoragePresentation(registry,"fixture-scope")
    check_value("Malformed progress is unknown without losing valid counts", "Historial: 2 · Progreso: No determinado · Favoritos: 2", summary)
    registry.keys.favoritesScopedV1 = "[{""scope"":""fixture-scope"",""items"":[]},{""scope"":""fixture-scope"",""items"":[]}]"
    summary = BuildSettingsStoragePresentation(registry,"fixture-scope")
    check_value("Duplicate current groups are not counted twice", "Historial: 2 · Progreso: No determinado · Favoritos: No determinado", summary)
    registry.keys.watchProgress = "[]"
    registry.keys.favoritesScopedV1 = "[{""scope"":""fixture-scope"",""items"":[{}],""vodItems"":[{},{""title"":""Private title""}]},{""scope"":""other"",""items"":[{}],""vodItems"":[{},{},{}]}]"
    summary = BuildSettingsStoragePresentation(registry,"fixture-scope")
    check_value("Typed favorites count channels and VOD only in the current context", "Historial: 2 · Progreso: 0 · Favoritos: 3", summary)
    registry.keys.favoritesScopedV1 = "[{""scope"":""fixture-scope"",""items"":[{}],""vodItems"":{}}]"
    summary = BuildSettingsStoragePresentation(registry,"fixture-scope")
    check_value("Malformed typed collection cannot report a partial count", "Historial: 2 · Progreso: 0 · Favoritos: No determinado", summary)
    registry.keys.favoritesScopedV1 = "[{""scope"":""fixture-scope"",""items"":[{}],""vodItems"":null}]"
    summary = BuildSettingsStoragePresentation(registry,"fixture-scope")
    check_value("Explicit null typed collection stays unknown", "Historial: 2 · Progreso: 0 · Favoritos: No determinado", summary)
    registry.keys = {}
    summary = BuildSettingsStoragePresentation(registry,"fixture-scope")
    check_value("Absent keys report measured zero for the current context", "Historial: 0 · Progreso: 0 · Favoritos: 0", summary)
    print "FAILURES=";m.failures
end sub
