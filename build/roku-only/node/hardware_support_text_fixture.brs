sub Main()
    m.failures = 0
    info = {avc:true, hevc:false, avc720:true, avc1080:false, hevcMain1080:invalid, hevcMain4k:true, hevcMain10At1080:true, hevcMain10:false}
    text = Hardware_DetailText(info, "H.264")
    check_value("Supported and unsupported H.264 remain distinct", true, Instr(1, text, "H.264 High 4.1: 720p Sí · 1080p No" + Chr(10)) > 0)
    check_value("Undetermined HEVC is not labeled unsupported", true, Instr(1, text, "HEVC Main: 1080p (4.1) No determinado · 4K (5.1) Sí" + Chr(10)) > 0)
    check_value("Reported video format remains explicit", true, Instr(1, text, "Formato detectado del video actual: H.264") > 0)
    check_value("Absent hardware keeps its fallback", "Información de hardware no determinada.", Hardware_DetailText(invalid, ""))
    check_value("Generic probes are separate from specific HEVC results", true, Instr(1,text,"Consulta general (no prueba una fuente): H.264 Sí · HEVC No") > 0)
    check_value("HEVC Main 10 reports both exact probes independently", true, Instr(1,text,"HEVC Main 10: 1080p (4.1) Sí · 4K (5.1) No") > 0)
    check_value("Missing generic evidence remains explicitly unknown", true, Instr(1,Hardware_DetailText({},""),"Consulta general (no prueba una fuente): H.264 No determinado · HEVC No determinado") > 0)
    print "FAILURES="; m.failures.ToStr()
end sub
