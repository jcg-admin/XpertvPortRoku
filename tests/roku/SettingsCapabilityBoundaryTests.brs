function FixtureDecode(spec as Object) as Object
    m.specs.Push(spec)
    return m.answer
end function

function ProbeDevice() as Object
    return m.probe
end function
function ProbeModel() as String
    return "3940MX"
end function
function ProbeName() as String
    return "Roku Express 4K"
end function
function ProbeType() as String
    return "STB"
end function
function ProbeVideoMode() as String
    return "1080p"
end function
function ProbeDetails() as Object
    return {ModelNumber:"3940MX",VendorName:"Roku"}
end function
function ProbeDisplay() as Object
    return {}
end function
function ProbeOs() as Dynamic
    return m.os
end function
function ProbeDecode(spec as Object) as Object
    m.specs.Push(spec)
    if spec.height = 2160 then return {result:false}
    if spec.height = 1080 then return {result:true}
    return {result:true}
end function
function HasExactProbe(specs as Object, profile as String, level as String, width as Integer, height as Integer) as Boolean
    found = 0
    for each spec in specs
        if spec.codec = "hevc" and spec.profile = profile and spec.level = level and spec.width = width and spec.height = height then found++
    end for
    return found = 1
end function

sub Main()
    m.failures = 0
    device = {CanDecodeVideo:FixtureDecode,specs:[],answer:{result:true,updated:"width,height",width:1920,height:1080}}
    check_value("Contradictory acceptance of changed format remains unknown", invalid, Hardware_Decode(device,{codec:"hevc",profile:"main",level:"5.1",width:3840,height:2160}))
    device.answer = {result:false,updated:"width,height",width:1920,height:1080}
    check_value("An explicit changed-format rejection remains rejection", false, Hardware_Decode(device,{codec:"hevc",profile:"main",level:"5.1",width:3840,height:2160}))
    info = {hevc:true,hevcMain4k:true,hevcMain10:true}
    check_value("General family acceptance does not prove 1440p", invalid, Hardware_VariantSupported(info,"H.265/HEVC",1440))
    check_value("General family acceptance does not prove 8K", invalid, Hardware_VariantSupported(info,"H.265/HEVC",4320))
    check_value("Verified UHD probes retain eligible 2160p", true, Hardware_VariantSupported(info,"H.265/HEVC",2160))
    info.hevc = false
    check_value("Known HEVC denial remains rejected for unprobed UHD", false, Hardware_VariantSupported(info,"H.265/HEVC",4320))
    text = BuildSettingsDevicePresentation({modelNumber:"3941X",videoMode:"1080p",hevcMain4k:false,hevcMain10:false,hevcMain1080:true,hevcMain10At1080:invalid},"720p")
    check_value("Documented Plus family stays distinct", true, Instr(1,text,"Familia Express 4K+:") > 0)
    check_value("HD profile evidence survives negative UHD", true, Instr(1,text,"HEVC 1080p (consulta): Main Sí · Main 10 No determinado") > 0 and Instr(1,text,"HEVC 4K (consulta): Main No · Main 10 No") > 0)
    check_value("Probe labels distinguish levels and source playback", true, Instr(1,text,"nivel 4.1") > 0 and Instr(1,text,"nivel 5.1") > 0 and Instr(1,text,"No prueba una fuente concreta") > 0)
    check_value("Malformed display field is unknown", "No determinado", SettingsReportedText(1080))
    m.probe = {GetModel:ProbeModel,GetModelDisplayName:ProbeName,GetModelType:ProbeType,GetVideoMode:ProbeVideoMode,GetModelDetails:ProbeDetails,GetDisplayProperties:ProbeDisplay,GetOSVersion:ProbeOs,CanDecodeVideo:ProbeDecode,specs:[],os:{major:"16",minor:"0",revision:"4",build:"853"}}
    detected = Hardware_Detect()
    check_value("Hardware queries exact HD Main and Main 10 profiles", true, HasExactProbe(m.probe.specs,"main","4.1",1920,1080) and HasExactProbe(m.probe.specs,"main 10","4.1",1920,1080))
    check_value("Hardware queries exact UHD Main and Main 10 profiles", true, HasExactProbe(m.probe.specs,"main","5.1",3840,2160) and HasExactProbe(m.probe.specs,"main 10","5.1",3840,2160))
    check_value("Actual query results distinguish HD support from UHD rejection", true, detected.hevcMain1080=true and detected.hevcMain10At1080=true and detected.hevcMain4k=false and detected.hevcMain10=false)
    check_value("SDK OS fields retain full version", "16.0.4 build 853", detected.os)
    m.probe.os = {major:"16",minor:"",revision:"4"}
    detected = Hardware_Detect()
    check_value("Incomplete OS response remains unknown", "No determinado", detected.os)
    print "FAILURES="; m.failures
end sub
