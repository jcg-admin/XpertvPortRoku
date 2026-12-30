function SeekIntervalPreference() as Integer
    return m.seconds
end function
function SaveSeekIntervalPreference(seconds as Dynamic) as Boolean
    m.writes++
    if not m.saveSucceeds then return false
    if not m.readbackMismatch then m.seconds = seconds
    return true
end function
sub Main()
    m.failures = 0
    m.top = {visible:true}
    m.labels = [{},{},{},{},{},{},{}]
    m.status = {}
    m.seconds = 15
    m.saveSucceeds = true
    m.readbackMismatch = false
    m.writes = 0
    m.categoryIdx = 0
    m.idx = 6
    check_value("Default label shows current 15 and next 30 seconds", "Intervalo de avance/retroceso: 15 s · OK: 30 s", SettingsSeekIntervalLabel(m.seconds))
    ActivateSeekIntervalSetting()
    check_value("Default advances to 30 seconds in registry contract", 30, m.seconds)
    check_value("Successful readback reports saved interval", "Intervalo guardado: 30 s. Se aplica a la reproducción compatible.", m.status.text)
    ActivateSeekIntervalSetting()
    check_value("Cycle advances to 60 seconds", 60, m.seconds)
    ActivateSeekIntervalSetting()
    check_value("Cycle returns to 10 seconds", 10, m.seconds)
    ActivateSeekIntervalSetting()
    check_value("Cycle closes at 15 seconds", 15, m.seconds)
    m.saveSucceeds = false
    ActivateSeekIntervalSetting()
    check_value("Write failure displays the previously applied interval", "Intervalo de avance/retroceso: 15 s · OK: 30 s", m.labels[6].text)
    check_value("Write failure is not reported as saved", "No se pudo confirmar el intervalo de avance y retroceso.", m.status.text)
    m.saveSucceeds = true
    m.readbackMismatch = true
    ActivateSeekIntervalSetting()
    check_value("Mismatched readback is not reported as saved", "No se pudo confirmar el intervalo de avance y retroceso.", m.status.text)
    before = m.writes
    m.categoryIdx = 1
    ActivateSeekIntervalSetting()
    check_value("Audio page cannot save a stale playback option", before, m.writes)
    m.categoryIdx = 0
    m.top.visible = false
    ActivateSeekIntervalSetting()
    check_value("Hidden Settings cannot change the interval", before, m.writes)
    print "FAILURES=";m.failures
end sub
