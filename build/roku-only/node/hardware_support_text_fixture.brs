sub Main()
    m.failures = 0
    info = {avc720: true, avc1080: false, hevcMain1080: invalid, hevcMain4k: true}
    text = Hardware_DetailText(info, "H.264")
    check_value("Supported and unsupported H.264 remain distinct", true, Instr(1, text, "H.264: 720p Sí · 1080p No" + Chr(10)) > 0)
    check_value("Undetermined HEVC is not labeled unsupported", true, Instr(1, text, "HEVC Main: 1080p No determinado · 4K Sí" + Chr(10)) > 0)
    check_value("Reported video format remains explicit", true, Instr(1, text, "Formato detectado del video actual: H.264") > 0)
    check_value("Absent hardware keeps its fallback", "Información de hardware no determinada.", Hardware_DetailText(invalid, ""))
    print "FAILURES="; m.failures.ToStr()
end sub
