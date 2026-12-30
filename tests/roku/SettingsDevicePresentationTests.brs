function FixtureVisibility() as Boolean
    return true
end function

function FixtureNetwork() as Object
    return m.device
end function

function FixtureGraphicsMode() as String
    return m.graphicsMode
end function

function Hardware_Detect() as Object
    return m.hardware
end function

sub ShowConnectionSnapshot(device as Dynamic)
end sub

function v4a10() as Boolean
    return false
end function

sub HighlightSettings()
end sub

sub Main()
    m.failures = 0
    m.top = {visible:true}
    m.info = {}
    m.avcMark = {}
    m.hevcMark = {}
    m.codec = {}
    m.codec2 = {}
    m.status = {}
    m.labels = [{},{},{},{}]
    m.device = {graphicsMode:"1080p", GetDisplayMode:FixtureGraphicsMode}
    m.hardware = {modelName:"Roku Express 4K", model:"3940MX", modelNumber:"3940MX",
        os:"16.0.4 build 853", videoMode:"1080p", avc:true, hevc:true, hevcMain4k:true}
    OnSettingsShown({GetData:FixtureVisibility})
    check_value("Output is distinct from model capability", true, Instr(1,m.info.text,"Salida de video actual: 1080p") > 0)
    check_value("Graphics resolution has its own origin", true, Instr(1,m.info.text,"Interfaz Roku: 1080p") > 0)
    check_value("Family 4K reference remains independent of HD output", true, Instr(1,m.info.text,"Familia Express 4K: hasta 4K/60 (ref.)") > 0)
    check_value("HEVC 4K probe preserves partial unknown profile", true, Instr(1,m.info.text,"HEVC 4K (consulta): Main Sí · Main 10 No determinado") > 0)
    check_value("Actual model identifier and OS stay visible", true, Instr(1,m.info.text,"3940MX") > 0 and Instr(1,m.info.text,"16.0.4 build 853") > 0)
    m.hardware.videoMode = "2160p60"
    m.device.graphicsMode = "720p"
    m.hardware.hevcMain4k = false
    m.hardware.hevcMain10 = true
    OnSettingsShown({GetData:FixtureVisibility})
    check_value("4K output does not replace graphics resolution", true, Instr(1,m.info.text,"Salida de video actual: 2160p60") > 0 and Instr(1,m.info.text,"Interfaz Roku: 720p") > 0)
    check_value("Reported decode profiles remain independent", true, Instr(1,m.info.text,"Main No · Main 10 Sí") > 0)
    m.hardware = {modelName:"Otro Roku", model:"unknown", avc:invalid, hevc:invalid}
    m.device = invalid
    OnSettingsShown({GetData:FixtureVisibility})
    check_value("Missing device does not invent a maximum or output", true, Instr(1,m.info.text,"Capacidad máxima: no determinada") > 0 and Instr(1,m.info.text,"Salida de video actual: No determinado") > 0)
    check_value("No graphics measurement remains unknown", true, Instr(1,m.info.text,"Interfaz Roku: No determinado") > 0)
    check_value("Unknown HEVC probes are neither support nor rejection", true, Instr(1,m.info.text,"Main No determinado · Main 10 No determinado") > 0)
    check_value("Codec marks are readable Spanish words", "H.264: No determinado", m.avcMark.text)
    m.hardware.avc = true
    m.hardware.hevc = false
    OnSettingsShown({GetData:FixtureVisibility})
    check_value("Generic AVC and HEVC queries do not claim tested profile", true, Instr(1,m.codec.text,"Consulta general: H.264 Sí · HEVC No") > 0 and Instr(1,m.codec.text,"Perfil") = 0)
    check_value("A compatible alternative is conditional rather than a playback promise", true, Instr(1,m.codec2.text,"Si existe otra variante H.264 compatible") > 0)
    m.hardware.avc = false
    m.hardware.hevc = true
    OnSettingsShown({GetData:FixtureVisibility})
    check_value("HEVC-only generic query stays distinct from source result", true, Instr(1,m.codec.text,"Consulta general: H.264 No · HEVC Sí") > 0 and Instr(1,m.codec.text,"No confirma una fuente concreta") > 0)
    m.hardware.avc = true
    m.hardware.hevc = invalid
    OnSettingsShown({GetData:FixtureVisibility})
    check_value("Known AVC remains visible beside unknown HEVC", true, Instr(1,m.codec.text,"Consulta general: H.264 Sí · HEVC No determinado") > 0 and m.codec.color = "0x94A3B8FF")
    m.hardware.avc = invalid
    m.hardware.hevc = false
    OnSettingsShown({GetData:FixtureVisibility})
    check_value("Known HEVC rejection remains visible beside unknown AVC", true, Instr(1,m.codec.text,"Consulta general: H.264 No determinado · HEVC No") > 0 and m.codec.color = "0x94A3B8FF")
    m.hardware.avc = true
    m.hardware.hevc = true
    OnSettingsShown({GetData:FixtureVisibility})
    check_value("Both general queries do not prove a specific source", true, Instr(1,m.codec.text,"Consulta general: H.264 Sí · HEVC Sí") > 0 and Instr(1,m.codec.text,"No confirma una fuente concreta") > 0)
    print "FAILURES="; m.failures
end sub
