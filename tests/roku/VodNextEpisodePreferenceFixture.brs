function FakePreferenceRegistry() as Dynamic
    return m.registry
end function
function PreferenceExists(key as String) as Boolean
    return m.raw <> invalid
end function
function PreferenceRead(key as String) as String
    return m.raw
end function
function PreferenceWrite(key as String, value as String) as Boolean
    if m.reject then return false
    if m.ignoreWrite = true then return true
    m.raw = value
    return true
end function
function PreferenceDelete(key as String) as Boolean
    m.raw = invalid
    return true
end function
function PreferenceFlush() as Boolean
    return m.rejectFlush <> true
end function
sub Main()
    m.failures = 0
    m.registry = invalid
    check_value("Unavailable registry defaults off", false, VodNextEpisodeOfferEnabled())
    m.registry = {raw:invalid,reject:false,Exists:PreferenceExists,Read:PreferenceRead,Write:PreferenceWrite,Flush:PreferenceFlush,Delete:PreferenceDelete}
    check_value("Absent key defaults automatic without a write", true, VodNextEpisodeMode() = "auto" and m.registry.raw = invalid)
    m.registry.raw = "1"
    check_value("Legacy ask migrates in reading without rewriting", true, VodNextEpisodeMode() = "auto" and m.registry.raw = "1")
    m.registry.raw = "true"
    check_value("Unexpected preference value defaults off", false, VodNextEpisodeOfferEnabled())
    m.top = {visible:true}
    m.categoryIdx = 0 : m.idx = 4
    m.labels = [{},{},{},{},{}]
    m.status = {}
    ActivateSetting()
    check_value("First explicit OK enables automatic directly", true, m.registry.raw = "2" and m.labels[4].text = "Siguiente episodio: Automático · OK: Desactivar")
    check_value("Persisted automatic value is enabled", true, VodNextEpisodeOfferEnabled())
    ActivateSetting()
    check_value("Second explicit OK disables automatic", true, m.registry.raw = "0" and not VodNextEpisodeOfferEnabled())
    check_value("Explicitly disabled preference is not migrated", "off", VodNextEpisodeMode())
    m.registry.raw = "1"
    m.registry.rejectFlush = true
    ActivateSetting()
    check_value("Failed flush must not leave automatic enabled", true, m.registry.raw = "1" and m.status.text = "No se pudo guardar la preferencia.")
    m.registry.rejectFlush = false
    m.registry.raw = "0"
    m.registry.reject = true
    ActivateSetting()
    check_value("Rejected write stays disabled and reports failure", true, not VodNextEpisodeOfferEnabled() and m.status.text = "No se pudo guardar la preferencia.")
    m.registry.reject = false
    m.registry.raw = "1"
    m.registry.ignoreWrite = true
    ActivateSetting()
    check_value("Accepted but ineffective write cannot announce automatic playback", true, m.registry.raw = "1" and m.status.text = "No se pudo guardar la preferencia." and m.labels[4].text = "Siguiente episodio: Automático · OK: Desactivar")
    m.registry.ignoreWrite = false
    m.registry.raw = invalid
    m.registry.rejectFlush = true
    ActivateSetting()
    check_value("Failed first save must restore absence of preference", true, m.registry.raw = invalid and m.status.text = "No se pudo guardar la preferencia.")
    m.registry.rejectFlush = false
    m.registry.raw = "0"
    m.categoryIdx = 1
    ActivateSetting()
    check_value("Another category cannot toggle preference", false, VodNextEpisodeOfferEnabled())
    m.categoryIdx = 0 : m.top.visible = false
    ActivateSetting()
    check_value("Hidden Settings cannot toggle preference", false, VodNextEpisodeOfferEnabled())
end sub
