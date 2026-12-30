function CurrentWatchScope() as Dynamic
    return "fixture-scope"
end function
function SampleStorageRegistry() as Object
    return m.registry
end function
sub Main()
    m.failures = 0
    m.registry = {keys:{historyScopedV1:"[{""_historyScope"":""fixture-scope""}]",watchProgress:"[]",favoritesScopedV1:"[]"},reads:0,Exists:SampleExists,Read:SampleRead}
    m.top = {visible:true}
    m.categoryIdx = 4
    m.storageSnapshot = {text:""}
    m.status = {}
    m.settingsStorageRecovery = {scope:"fixture-scope",plans:[]}
    RefreshSettingsStorage()
    check_value("Unconfirmed storage removal does not expose provisional counts", "Datos locales pendientes de confirmación.", m.storageSnapshot.text)
    check_value("Pending rollback does not read provisional collection", 0, m.registry.reads)
    m.settingsStorageRecovery = invalid
    m.storageSnapshot.text = "old"
    ShowTemporaryCacheResult("cleared")
    check_value("Cache clear refreshes counts from durable keys", "Historial: 1 · Progreso: 0 · Favoritos: 0", m.storageSnapshot.text)
    print "FAILURES=";m.failures
end sub
