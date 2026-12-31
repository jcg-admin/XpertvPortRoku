sub SetHardwareIndicator(prefix as String, value as Dynamic)
    m.indicators[prefix] = value
end sub

sub Main()
    m.failures=0
    m.hardwareModel={} : m.hardwareResolution={}
    m.hardwareCompat1={} : m.hardwareCompat2={}
    m.indicators={}
    m.top={hardwareInfo:{modelName:"Roku Express",videoMode:"1080p",avc:true,hevc:false,hevcMain1080:invalid,hevcMain4k:false}}
    RenderHardwareSummary()
    check_value("Output mode is identified as output rather than codec capacity","Salida: 1080p",m.hardwareResolution.text)
    check_value("General query states both families without declaring playback","Consulta general: H.264 Sí · HEVC No. No confirma una fuente.",m.hardwareCompat1.text)
    check_value("Specific Main profiles preserve unknown and unsupported separately","HEVC Main (consulta): 1080p No determinado · 4K No",m.hardwareCompat2.text)
    m.top.hardwareInfo={modelName:"Roku",videoMode:"2160p",avc:false,hevc:true,hevcMain1080:true,hevcMain4k:invalid}
    RenderHardwareSummary()
    check_value("A HEVC-positive result does not require AVC or assert playback","Consulta general: H.264 No · HEVC Sí. No confirma una fuente.",m.hardwareCompat1.text)
    check_value("Output 4K cannot override unknown specific Main 4K","HEVC Main (consulta): 1080p Sí · 4K No determinado",m.hardwareCompat2.text)
    m.top.hardwareInfo={model:"unknown",avc:invalid,hevc:invalid}
    RenderHardwareSummary()
    check_value("Unknown general observations are explicit","Consulta general: H.264 No determinado · HEVC No determinado. No confirma una fuente.",m.hardwareCompat1.text)
    check_value("No specific observation remains unknown, not stale","HEVC Main (consulta): 1080p No determinado · 4K No determinado",m.hardwareCompat2.text)
    check_value("General indicator values remain unmodified",true,m.indicators.avc=invalid and m.indicators.hevc=invalid)
    m.top.hardwareInfo={modelName:"Roku",videoMode:"2160p",avc:true,hevc:true,hevcMain1080:true,hevcMain4k:true}
    RenderHardwareSummary()
    check_value("Positive family queries still do not establish playback","Consulta general: H.264 Sí · HEVC Sí. No confirma una fuente.",m.hardwareCompat1.text)
    m.top.hardwareInfo=invalid
    RenderHardwareSummary()
    check_value("Lost observation clears all earlier specific and general claims",true,m.hardwareResolution.text="Salida: No determinado" and m.hardwareCompat1.text="Consulta general: H.264 No determinado · HEVC No determinado. No confirma una fuente." and m.hardwareCompat2.text="HEVC Main (consulta): 1080p No determinado · 4K No determinado")
    print "FAILURES=";m.failures
end sub
