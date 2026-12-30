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
    m.raw = value
    return true
end function
function PreferenceFlush() as Boolean
    return true
end function
sub Main()
    m.failures = 0
    m.registry = invalid
    check_value("Unavailable registry defaults off", false, VodNextEpisodeOfferEnabled())
    m.registry = {raw:invalid,reject:false,Exists:PreferenceExists,Read:PreferenceRead,Write:PreferenceWrite,Flush:PreferenceFlush}
    check_value("Absent key defaults off", false, VodNextEpisodeOfferEnabled())
    m.registry.raw = "true"
    check_value("Unexpected preference value defaults off", false, VodNextEpisodeOfferEnabled())
    m.top = {visible:true}
    m.categoryIdx = 0 : m.idx = 4
    m.labels = [{},{},{},{},{}]
    m.status = {}
    ActivateSetting()
    check_value("Explicit settings OK enables persistent offer", true, VodNextEpisodeOfferEnabled() and m.labels[4].text = "Ofrecer siguiente episodio: Activado")
    ActivateSetting()
    check_value("Second explicit OK disables persistent offer", true, not VodNextEpisodeOfferEnabled() and m.labels[4].text = "Ofrecer siguiente episodio: Desactivado")
    m.registry.reject = true
    ActivateSetting()
    check_value("Rejected write stays disabled and reports failure", true, not VodNextEpisodeOfferEnabled() and m.status.text = "No se pudo guardar la preferencia.")
    m.registry.reject = false
    m.categoryIdx = 1
    ActivateSetting()
    check_value("Another category cannot toggle preference", false, VodNextEpisodeOfferEnabled())
    m.categoryIdx = 0 : m.top.visible = false
    ActivateSetting()
    check_value("Hidden Settings cannot toggle preference", false, VodNextEpisodeOfferEnabled())
end sub
