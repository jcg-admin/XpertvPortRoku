function AudioLanguagePreference() as String
    return m.mode
end function
function SaveAudioLanguagePreference(mode as String) as Boolean
    m.writes++
    if not m.saveSucceeds then return false
    if not m.readbackMismatch then m.mode = mode
    return true
end function
sub Main()
    m.failures = 0
    m.top = {visible:true}
    m.labels = [{},{},{},{},{},{}]
    m.status = {}
    m.mode = "automatic"
    m.saveSucceeds = true
    m.readbackMismatch = false
    m.writes = 0
    m.categoryIdx = 1
    m.idx = 5
    ActivateAudioLanguageSetting()
    check_value("Automatic advances only to Spanish preference", true, m.mode = "spanish" and m.writes = 1)
    check_value("Status acknowledges the preference rather than active track", "Preferencia guardada. Se aplica si hay una pista identificable.", m.status.text)
    check_value("Spanish label states next action", "Audio preferido: Español si disponible · OK: Inglés", m.labels[5].text)
    ActivateAudioLanguageSetting()
    check_value("English is persisted through the same contract", "english", m.mode)
    ActivateAudioLanguageSetting()
    check_value("Cycle returns to automatic", "automatic", m.mode)
    m.saveSucceeds = false
    ActivateAudioLanguageSetting()
    check_value("Write failure preserves prior label", "Audio preferido: Automático (prioriza español) · OK: Español", m.labels[5].text)
    check_value("Write failure never reports persistence", "No se pudo confirmar la preferencia de audio.", m.status.text)
    m.saveSucceeds = true
    m.readbackMismatch = true
    ActivateAudioLanguageSetting()
    check_value("Successful write with mismatching readback is not confirmed", "No se pudo confirmar la preferencia de audio.", m.status.text)
    before = m.writes
    m.categoryIdx = 2
    ActivateAudioLanguageSetting()
    check_value("A stale category cannot write audio preference", before, m.writes)
    m.categoryIdx = 1
    m.top.visible = false
    ActivateAudioLanguageSetting()
    check_value("Hidden settings cannot write audio preference", before, m.writes)
    print "FAILURES=";m.failures
end sub
