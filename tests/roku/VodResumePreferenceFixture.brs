sub Main()
    m.failures = 0
    m.registry = {values:{}, rejectWrite:false, rejectFlush:false, Read:ScreenRead, Exists:ScreenExists, Write:ScreenWrite, Delete:ScreenDelete, Flush:ScreenFlush}
    m.top = {visible:true}
    m.categoryIdx = 0
    m.idx = 12
    m.labels = [{},{},{},{},{},{},{},{},{},{},{},{},{}]
    m.status = {}
    check_value("Absent preference retains the existing resume first ordering","resume",VodResumePreference())
    m.registry.values.vod_resume_first = "autostart"
    check_value("Unrecognized preference retains resume confirmation","resume",VodResumePreference())
    ActivateVodResumeSetting()
    check_value("Actual settings action stores start as first option","start",VodResumePreference())
    check_value("Actual settings action reports the saved value",true,InStr(1,m.labels[12].text,"Desde el principio") > 0)
    check_value("Status explains confirmation remains mandatory",true,InStr(1,m.status.text,"confirmar") > 0)
    m.registry.rejectWrite = true
    ActivateVodResumeSetting()
    check_value("Failed write preserves effective action","start",VodResumePreference())
    check_value("Failed write is not reported as saved",true,InStr(1,m.status.text,"No se pudo") > 0)
    m.registry.rejectWrite = false
    m.registry.rejectFlush = true
    ActivateVodResumeSetting()
    check_value("Failed flush restores prior mode","start",VodResumePreference())
    m.registry.rejectFlush = false
    check_value("A speculative automatic action cannot be persisted",false,SaveVodResumePreference("automatic"))
    m.categoryIdx = 1
    ActivateVodResumeSetting()
    check_value("Other page cannot change the setting","start",VodResumePreference())
    m.categoryIdx = 0
    m.top.visible = false
    ActivateVodResumeSetting()
    check_value("Hidden settings cannot change the setting","start",VodResumePreference())
    m.top.visible = true
    ActivateVodResumeSetting()
    check_value("Return to original explicit ordering persists","resume",VodResumePreference())
    check_value("Return status names the saved option",true,InStr(1,m.labels[12].text,"Continuar viendo") > 0)
    print "FAILURES=";m.failures
end sub
