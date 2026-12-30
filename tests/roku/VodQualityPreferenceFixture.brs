sub Main()
    m.failures = 0
    m.registry = {values:{}, rejectWrite:false, rejectFlush:false, Read:ScreenRead, Exists:ScreenExists, Write:ScreenWrite, Delete:ScreenDelete, Flush:ScreenFlush}
    m.top = {visible:true}
    m.categoryIdx = 0
    m.idx = 11
    m.labels = [{},{},{},{},{},{},{},{},{},{},{},{}]
    m.status = {}
    check_value("Absent preference remains automatic","automatic",VodQualityPreference())
    m.registry.values.vod_quality = "720p"
    check_value("Malformed registry value remains automatic","automatic",VodQualityPreference())
    ActivateVodQualitySetting()
    check_value("Actual action persists the next quality","480",VodQualityPreference())
    check_value("Actual action shows persisted value",true,InStr(1,m.labels[11].text,"480p") > 0)
    check_value("Status qualifies preference with capabilities",true,InStr(1,m.status.text,"capacidad") > 0)
    ActivateVodQualitySetting()
    check_value("Next setting persists 720p","720",VodQualityPreference())
    m.registry.rejectWrite = true
    ActivateVodQualitySetting()
    check_value("Failed write preserves effective quality","720",VodQualityPreference())
    check_value("Failed write is not reported as saved",true,InStr(1,m.status.text,"No se pudo") > 0)
    m.registry.rejectWrite = false
    m.registry.rejectFlush = true
    ActivateVodQualitySetting()
    check_value("Failed flush restores previous preference","720",VodQualityPreference())
    m.registry.rejectFlush = false
    check_value("Invalid value is rejected",false,SaveVodQualityPreference("999"))
    m.categoryIdx = 1
    ActivateVodQualitySetting()
    check_value("Other page cannot alter preference","720",VodQualityPreference())
    m.categoryIdx = 0
    m.top.visible = false
    ActivateVodQualitySetting()
    check_value("Hidden settings cannot alter preference","720",VodQualityPreference())
    m.top.visible = true
    check_value("Target height outranks nearby known height",true,VodQualityPreferenceRank("720",720) < VodQualityPreferenceRank("720",1080))
    check_value("Automatic retains original score ordering",0,VodQualityPreferenceRank("automatic",2160))
    check_value("Unknown height does not claim target quality",true,VodQualityPreferenceRank("720",invalid) > VodQualityPreferenceRank("720",1080))
    print "FAILURES="; m.failures
end sub
