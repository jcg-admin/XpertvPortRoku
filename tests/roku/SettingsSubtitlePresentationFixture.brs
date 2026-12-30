function SubtitleSizePreference() as Integer
    return m.size
end function
function SaveSubtitleSizePreference(size as Integer) as Boolean
    m.writes++
    if not m.saveSucceeds then return false
    if not m.readbackMismatch then m.size = size
    return true
end function
function SubtitleOffsetPreference() as Float
    return m.offset
end function
function SaveSubtitleOffsetPreference(offset as Float) as Boolean
    m.writes++
    if not m.saveSucceeds then return false
    if not m.readbackMismatch then m.offset = offset
    return true
end function
sub Main()
    m.failures = 0
    m.top = {visible:true}
    m.labels = [{},{},{},{},{},{},{},{},{},{}]
    m.status = {}
    m.size = 1
    m.offset = 2.0
    m.saveSucceeds = true
    m.readbackMismatch = false
    m.writes = 0
    m.categoryIdx = 1
    m.idx = 7
    UpdateSubtitlePresentationLabels()
    check_value("Default label reads medium external size", "Tamaño externo: Mediano · OK: Grande", m.labels[7].text)
    check_value("Default offset is visible on both actions", true, m.labels[8].text = "Sincronía externa: +2 s · OK: -0.5 s" and m.labels[9].text = "Sincronía externa: +2 s · OK: +0.5 s")
    ActivateSubtitlePresentationSetting()
    check_value("Size cycles to large", 2, m.size)
    ActivateSubtitlePresentationSetting()
    check_value("Size cycles back to small", 0, m.size)
    m.idx = 8
    ActivateSubtitlePresentationSetting()
    check_value("Minus moves only half second", 1.5, m.offset)
    m.idx = 9
    ActivateSubtitlePresentationSetting()
    check_value("Plus reverses one half second", 2.0, m.offset)
    m.offset = -30.0
    m.idx = 8
    before = m.writes
    ActivateSubtitlePresentationSetting()
    check_value("Lower endpoint does not wrap or write", true, m.offset = -30.0 and before = m.writes)
    m.offset = 30.0
    m.idx = 9
    ActivateSubtitlePresentationSetting()
    check_value("Upper endpoint does not wrap or write", true, m.offset = 30.0 and before = m.writes)
    m.offset = -0.5
    m.idx = 9
    ActivateSubtitlePresentationSetting()
    check_value("Zero is formatted without an incorrect sign", "Sincronía externa: 0 s · OK: +0.5 s", m.labels[9].text)
    m.idx = 8
    ActivateSubtitlePresentationSetting()
    check_value("Negative fractional seconds are rendered accurately", "Sincronía externa: -0.5 s · OK: -0.5 s", m.labels[8].text)
    m.saveSucceeds = false
    ActivateSubtitlePresentationSetting()
    check_value("Failed write keeps old visible offset and failure message", true, m.offset = -0.5 and m.status.text = "No se pudo confirmar la preferencia de subtítulos externos.")
    m.saveSucceeds = true
    m.readbackMismatch = true
    m.idx = 7
    ActivateSubtitlePresentationSetting()
    check_value("Mismatched size readback is failure", true, m.size = 0 and m.status.text = "No se pudo confirmar la preferencia de subtítulos externos.")
    before = m.writes
    m.categoryIdx = 0
    ActivateSubtitlePresentationSetting()
    check_value("Stale category cannot write", before, m.writes)
    m.categoryIdx = 1
    m.top.visible = false
    ActivateSubtitlePresentationSetting()
    check_value("Hidden settings cannot write", before, m.writes)
    m.top.visible = true
    m.idx = 5
    ActivateSubtitlePresentationSetting()
    check_value("Unrelated audio row cannot write", before, m.writes)
    print "FAILURES=";m.failures
end sub
