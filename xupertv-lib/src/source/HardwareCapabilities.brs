function Hardware_Decode(di as Object, spec as Object) as Dynamic
    if di = invalid then return invalid
    answer = di.CanDecodeVideo(spec)
    if Type(answer) <> "roAssociativeArray" then return invalid
    decision = answer.result
    decisionType = Type(decision)
    if decisionType <> "Boolean" and decisionType <> "roBoolean" then return invalid
    ' El SDK devuelve result=false y updated cuando propone otro formato.
    ' Un resultado positivo que declara cambios no confirma la consulta exacta.
    if decision = true and answer.DoesExist("updated")
        if Type(answer.updated) <> "String" and Type(answer.updated) <> "roString" then return invalid
        if answer.updated.Trim() <> "" then return invalid
    end if
    return decision
end function
function Hardware_DecodeAudio(di as Object, codec as String) as Dynamic
    if di = invalid or codec = "" then return invalid
    answer = di.CanDecodeAudio({ "codec": codec })
    if Type(answer) <> "roAssociativeArray" then return invalid
    decisionType = Type(answer.result)
    if decisionType <> "Boolean" and decisionType <> "roBoolean" then return invalid
    return answer.result
end function
function HardwareSupportStatusText(value as Dynamic) as String
    if value = invalid then return "No determinado"
    if value = true then return "Sí"
    return "No"
end function
function Hardware_Mark(value as Dynamic) as String
    if value = invalid then return "?"
    if value = true then return "✓"
    return "✕"
end function
function Hardware_CodecLabel(raw as Dynamic) as String
    rawType = LCase(Type(raw))
    if rawType <> "string" and rawType <> "rostring" then return ""
    value = LCase(raw.Trim()).Replace("_", " ").Replace("-", " ")
    if value = "" or value = "unknown" or value = "none" then return ""
    if Instr(1, value, ",") > 0
        family = ""
        for each token in value.Split(",")
            declared = Hardware_CodecLabel(token)
            if declared <> ""
                if family <> "" and family <> declared then return ""
                family = declared
            end if
        end for
        return family
    end if
    ' Los nombres de Video y las etiquetas del proveedor no equivalen
    ' a una búsqueda de subcadenas: "not_hevc" no identifica una familia.
    aliases = {
        hevc: "H.265/HEVC", "hevc b": "H.265/HEVC", h265: "H.265/HEVC",
        "h.265": "H.265/HEVC", "h.265/hevc": "H.265/HEVC", "h265/hevc": "H.265/HEVC",
        hvc1: "H.265/HEVC", hev1: "H.265/HEVC",
        avc: "H.264/AVC", h264: "H.264/AVC", "h.264": "H.264/AVC",
        "h.264/avc": "H.264/AVC", "h264/avc": "H.264/AVC", avc1: "H.264/AVC", avc3: "H.264/AVC",
        "mpeg4 avc": "H.264/AVC", "mpeg4 10": "H.264/AVC", "mpeg4 10b": "H.264/AVC", "mpeg4 15": "H.264/AVC",
        "mpeg4part10": "H.264/AVC", "mpeg4 part 10": "H.264/AVC", "mpeg 4 part 10": "H.264/AVC",
        mpeg2: "MPEG-2", "mpeg 2": "MPEG-2", "mpeg 2 part 2": "MPEG-2",
        av1: "AV1", av01: "AV1", vp9: "VP9", vp09: "VP9",
        "mpeg4 2": "MPEG-4 Part 2", "mpeg4 part 2": "MPEG-4 Part 2", "mpeg 4 part 2": "MPEG-4 Part 2"
    }
    if aliases.DoesExist(value) then return aliases[value]
    entry = Left(value, 5)
    if entry = "avc1." or entry = "avc3."
        entryRx = CreateObject("roRegex", "^avc[13]\.[0-9a-f]{6}$", "")
        if entryRx.IsMatch(value) then return "H.264/AVC"
    else if entry = "hvc1." or entry = "hev1."
        entryRx = CreateObject("roRegex", "^(?:hvc1|hev1)\.[abc]?[0-9]+\.[0-9a-f]+\.[lh][0-9]+(?:\.[0-9a-f]+)*$", "")
        if entryRx.IsMatch(value) then return "H.265/HEVC"
    else if entry = "av01."
        entryRx = CreateObject("roRegex", "^av01\.[0-2]\.[0-9]{2}[mh]\.[0-9]{2}(?:\.[0-9]+)*$", "")
        if entryRx.IsMatch(value) then return "AV1"
    else if entry = "vp09."
        entryRx = CreateObject("roRegex", "^vp09\.[0-9]{2}\.[0-9]{2}\.[0-9]{2}(?:\.[0-9]{2})*$", "")
        if entryRx.IsMatch(value) then return "VP9"
    end if
    return ""
end function
function Hardware_CodecFromMetadata(data as Dynamic) as String
    if data = invalid or GetInterface(data, "ifAssociativeArray") = invalid then return ""
    family = ""
    pending = [data]
    inspected = 0
    while pending.Count() > 0
        ' Acotar estructuras anidadas; no concluir con evidencia parcial.
        if inspected >= 32 then return ""
        current = pending.Shift()
        inspected++
        for each key in ["encodeFormat", "videoCodec", "video_codec", "vCodec", "videoEncoding", "videoCoding", "codec", "videoFormat"]
            value = current[key]
            valueType = LCase(Type(value))
            if valueType = "string" or valueType = "rostring"
                for each token in value.Split(",")
                    compact = LCase(token).Replace("-", "").Replace("_", "").Replace(" ", "")
                    ' MPEG-2 Transport Stream identifica el contenedor, aun en un campo de códec.
                    containerOnly = (compact = "mpeg2ts" or compact = "mpeg2transportstream")
                    if not containerOnly
                        label = Hardware_CodecLabel(token)
                        if label <> ""
                            if family <> "" and family <> label then return ""
                            family = label
                        end if
                    end if
                end for
            end if
        end for
        for each key in ["videoInfo", "videoTrack", "technicalInfo", "mediaInfo", "selectedTrack"]
            nested = current[key]
            if nested <> invalid and GetInterface(nested, "ifAssociativeArray") <> invalid then pending.Push(nested)
        end for
    end while
    return family
end function
function Hardware_CodecSupported(info as Object, codecLabel as String) as Dynamic
    if info = invalid or codecLabel = "" then return invalid
    if codecLabel = "H.264/AVC" then return info.avc
    if codecLabel = "H.265/HEVC" then return info.hevc
    if codecLabel = "MPEG-2" then return info.mpeg2
    if codecLabel = "AV1" then return info.av1
    return invalid
end function
function Hardware_VariantSupported(info as Object, codecLabel as String, height as Dynamic) as Dynamic
    family = Hardware_CodecSupported(info, codecLabel)
    if info = invalid then return family
    if codecLabel = "" then return family
    heightType = Type(height)
    if heightType <> "Integer" and heightType <> "LongInteger" and heightType <> "roInt" and heightType <> "roLongInteger" then return family
    if height > 1080
        ' El límite de reproducción documentado no depende del códec declarado.
        ' La tabla de Roku documenta 1080p como límite del Express 3900 y 3930.
        ' https://developer.roku.com/dev/docs/hardware
        for each value in [info.model, info.modelNumber]
            model = UCase(SafeStr(value).Trim())
            if model = "3900X" or model = "3900RW" then return false
            if model = "3930X" or model = "3930EU" or model = "3930RW" then return false
        end for
    end if
    if codecLabel = "H.264/AVC"
        ' La consulta genérica de familia no acredita una resolución UHD.
        if height > 1080
            if family = false then return false
            return invalid
        end if
        profile = invalid
        if height = 720 then profile = info.avc720
        if height = 1080 then profile = info.avc1080
        ' Las consultas HD son de perfil High. Una contradicción con la
        ' familia sólo acredita incertidumbre, no la capacidad del flujo.
        if profile = false and family = true then return invalid
        if profile = true and family = false then return invalid
        return family
    end if
    if codecLabel <> "H.265/HEVC" then return family
    if height = 1080
        mainProfile = info.hevcMain1080
        mainTenProfile = info.hevcMain10At1080
    else if height = 2160
        mainProfile = info.hevcMain4k
        mainTenProfile = info.hevcMain10
    else
        ' Una consulta de familia no prueba resoluciones UHD sin sondeo específico.
        if height > 1080 and family <> false then return invalid
        return family
    end if
    ' Sin perfil de la fuente, no decidir con respuestas contradictorias.
    if mainProfile = invalid and mainTenProfile = invalid
        if family = false then return false
        return invalid
    end if
    if mainProfile = true and mainTenProfile = true
        if family = false then return invalid
        return true
    end if
    if mainProfile = false and mainTenProfile = false
        ' Los sondeos corresponden a niveles concretos (4.1 y 5.1).
        ' Sin nivel efectivo de la fuente, no descartar toda la resolución
        ' por una consulta específica ni sustituir una respuesta general.
        if family = false then return false
        return invalid
    end if
    return invalid
end function
function Hardware_DescribeDeclaredMedia(data as Dynamic, info as Object) as Object
    container = ""
    protocol = ""
    if data <> invalid and GetInterface(data, "ifAssociativeArray") <> invalid
        format = ""
        formatType = LCase(Type(data.videoFormat))
        if formatType = "string" or formatType = "rostring" then format = LCase(data.videoFormat.Trim())
        compact = format.Replace("-", "").Replace("_", "").Replace(" ", "")
        if compact = "ts" or compact = "mpegts" or compact = "mpeg2ts" or compact = "mpeg2transportstream"
            container = "mpeg-ts"
        else if compact = "mp4" or compact = "fmp4"
            container = compact
        else if format = "hls" or format = "m3u8"
            protocol = "hls"
        end if
    end if
    codec = Hardware_CodecFromMetadata(data)
    ' La capacidad de la familia no acredita el perfil, el transporte ni la reproducción.
    return {container: container, protocol: protocol, codec: codec,
            codecCapability: Hardware_CodecSupported(info, codec)}
end function
function Hardware_Detect() as Object
    di = CreateObject("roDeviceInfo")
    if di = invalid then return { modelName: "Roku no determinado", model: "", videoMode: "No determinado" }
    details = di.GetModelDetails()
    display = di.GetDisplayProperties()
    model = SafeStr(di.GetModel())
    displayName = SafeStr(di.GetModelDisplayName())
    vendor = ""
    modelNumber = ""
    if details <> invalid
        vendor = SafeStr(details.VendorName)
        modelNumber = SafeStr(details.ModelNumber)
    end if
    modelName = displayName
    if vendor <> "" and Instr(1, LCase(modelName), LCase(vendor)) = 0 then modelName = vendor + " " + modelName
    if modelName = ""
        if vendor <> "" then modelName = vendor + " Roku" else modelName = "Roku " + model
    end if
    avc = Hardware_Decode(di, { "codec": "mpeg4 avc" })
    hevc = Hardware_Decode(di, { "codec": "hevc" })
    avc720 = Hardware_Decode(di, { "codec": "mpeg4 avc", "profile": "high", "level": "4.1", "width": 1280, "height": 720 })
    avc1080 = Hardware_Decode(di, { "codec": "mpeg4 avc", "profile": "high", "level": "4.1", "width": 1920, "height": 1080 })
    hevcMain1080 = Hardware_Decode(di, { "codec": "hevc", "profile": "main", "level": "4.1", "width": 1920, "height": 1080 })
    hevcMain10At1080 = Hardware_Decode(di, { "codec": "hevc", "profile": "main 10", "level": "4.1", "width": 1920, "height": 1080 })
    hevcMain4k = Hardware_Decode(di, { "codec": "hevc", "profile": "main", "level": "5.1", "width": 3840, "height": 2160 })
    hevc10 = Hardware_Decode(di, { "codec": "hevc", "profile": "main 10", "level": "5.1", "width": 3840, "height": 2160 })
    mpeg2 = Hardware_Decode(di, { "codec": "mpeg2", "width": 1920, "height": 1080 })
    av1 = Hardware_Decode(di, { "codec": "av1", "profile": "main", "level": "5.1", "width": 3840, "height": 2160 })
    hevcHls = Hardware_Decode(di, { "codec": "hevc", "container": "hls" })
    hevcTs = Hardware_Decode(di, { "codec": "hevc", "container": "ts" })
    hevcMp4 = Hardware_Decode(di, { "codec": "hevc", "container": "mp4" })
    avcHls = Hardware_Decode(di, { "codec": "mpeg4 avc", "container": "hls" })
    avcTs = Hardware_Decode(di, { "codec": "mpeg4 avc", "container": "ts" })
    avcMp4 = Hardware_Decode(di, { "codec": "mpeg4 avc", "container": "mp4" })
    hdr10 = invalid : hlg = invalid : dolbyVision = invalid : hdr10Plus = invalid
    if display <> invalid
        hdr10 = display.Hdr10
        hlg = display.HLG
        dolbyVision = display.DolbyVision
        hdr10Plus = display.Hdr10Plus
    end if
    os = di.GetOSVersion()
    osText = "No determinado"
    if Type(os) = "roAssociativeArray"
        complete = true
        for each key in ["major","minor","revision","build"]
            part = os[key]
            if Type(part) <> "String" and Type(part) <> "roString"
                complete = false
                exit for
            end if
            if Len(part) = 0
                complete = false
                exit for
            end if
            for index = 1 to Len(part)
                if Instr(1,"0123456789",Mid(part,index,1)) = 0 then complete = false
            end for
        end for
        if complete then osText = os.major + "." + os.minor + "." + os.revision + " build " + os.build
    end if
    return {
        model: model, modelName: modelName, modelNumber: modelNumber,
        modelType: SafeStr(di.GetModelType()), os: osText,
        videoMode: SafeStr(di.GetVideoMode()), display: display,
        avc: avc, hevc: hevc, avc720: avc720, avc1080: avc1080,
        hevcMain1080: hevcMain1080, hevcMain10At1080: hevcMain10At1080, hevcMain4k: hevcMain4k, hevcMain10: hevc10,
        mpeg2: mpeg2, av1: av1,
        hevcHls: hevcHls, hevcTs: hevcTs, hevcMp4: hevcMp4,
        avcHls: avcHls, avcTs: avcTs, avcMp4: avcMp4,
        hdr10: hdr10, hdr10Plus: hdr10Plus, hlg: hlg, dolbyVision: dolbyVision
    }
end function
function Hardware_Summary(info as Object) as String
    if info = invalid then return "Hardware no determinado"
    name = SafeStr(info.modelName)
    if name = "" then name = "Roku " + SafeStr(info.model)
    mode = SafeStr(info.videoMode)
    if mode = "" then mode = "No determinado"
    return name + "  ·  H.264 " + Hardware_Mark(info.avc) + "  ·  HEVC " + Hardware_Mark(info.hevc) + "  ·  " + mode
end function
function Hardware_DetailText(info as Object, currentFormat as String) as String
    if info = invalid then return "Información de hardware no determinada."
    t = "Modelo:             " + SafeStr(info.modelName) + " [" + SafeStr(info.model) + "]" + Chr(10)
    t = t + "Modelo específico:  " + SafeStr(info.modelNumber) + "   Tipo: " + SafeStr(info.modelType) + Chr(10)
    t = t + "Roku OS:            " + SafeStr(info.os) + "   Salida: " + SafeStr(info.videoMode) + Chr(10)
    t = t + "Consulta general (no prueba una fuente): H.264 " + HardwareSupportStatusText(info.avc) + " · HEVC " + HardwareSupportStatusText(info.hevc) + Chr(10)
    t = t + "H.264 High 4.1: 720p " + HardwareSupportStatusText(info.avc720) + " · 1080p " + HardwareSupportStatusText(info.avc1080) + Chr(10)
    t = t + "HEVC Main: 1080p (4.1) " + HardwareSupportStatusText(info.hevcMain1080) + " · 4K (5.1) " + HardwareSupportStatusText(info.hevcMain4k) + Chr(10)
    t = t + "HEVC Main 10: 1080p (4.1) " + HardwareSupportStatusText(info.hevcMain10At1080) + " · 4K (5.1) " + HardwareSupportStatusText(info.hevcMain10) + Chr(10)
    t = t + "MPEG-2 1080p: " + HardwareSupportStatusText(info.mpeg2) + " · AV1 Main 4K (5.1): " + HardwareSupportStatusText(info.av1) + Chr(10)
    t = t + "HDR10: " + HardwareSupportStatusText(info.hdr10) + " · HDR10+: " + HardwareSupportStatusText(info.hdr10Plus) + " · HLG: " + HardwareSupportStatusText(info.hlg) + " · Dolby Vision: " + HardwareSupportStatusText(info.dolbyVision) + Chr(10)
    if currentFormat = "" then currentFormat = "No determinado (sin reproducción activa)"
    return t + "Formato detectado del video actual: " + currentFormat
end function
function CodecCache_CodeToLabel(code as String) as String
    if code = "4" then return "H.264/AVC"
    if code = "6" then return "H.265/HEVC"
    if code = "2" then return "MPEG-2"
    if code = "A" then return "AV1"
    if code = "V" then return "VP9"
    return Hardware_CodecLabel(code)
end function
function CodecCache_LabelToCode(label as String) as String
    if label = "H.264/AVC" then return "4"
    if label = "H.265/HEVC" then return "6"
    if label = "MPEG-2" then return "2"
    if label = "AV1" then return "A"
    if label = "VP9" then return "V"
    return ""
end function
function CodecCache_Load(scoped = false as Boolean) as Object
    out = {}
    rawStatic = ""
    if not scoped then rawStatic = ReadAsciiFile(PackagedResourceUri("pkg:/rsc/vod_codecs.json"))
    if rawStatic <> ""
        staticMap = ParseJSON(rawStatic)
        if staticMap <> invalid
            if staticMap["4"] <> invalid
                for each cid in staticMap["4"]
                    idStr = SafeStr(cid)
                    if idStr <> "" then out[idStr] = "H.264/AVC"
                end for
            end if
            if staticMap["6"] <> invalid
                for each cid in staticMap["6"]
                    idStr = SafeStr(cid)
                    if idStr <> "" then out[idStr] = "H.265/HEVC"
                end for
            end if
        end if
    end if
    reg = CreateObject("roRegistrySection", "xuper_vod_codecs")
    mapKey = "map"
    if scoped then mapKey = "scoped_map"
    if reg = invalid or not reg.Exists(mapKey) then return out
    parsed = ParseJSON(reg.Read(mapKey))
    if Type(parsed) <> "roAssociativeArray" then return out
    if Type(parsed.items) <> "roAssociativeArray" then return out
    for each k in parsed.items
        lbl = CodecCache_CodeToLabel(SafeStr(parsed.items[k]))
        if lbl <> "" then out[k] = lbl
    end for
    return out
end function
sub CodecCache_Save(key as String, codecLabel as String, scoped = false as Boolean)
    if key = "" then return
    code = CodecCache_LabelToCode(codecLabel)
    if code = "" then return
    reg = CreateObject("roRegistrySection", "xuper_vod_codecs")
    if reg = invalid then return
    data = invalid
    mapKey = "map"
    if scoped then mapKey = "scoped_map"
    if reg.Exists(mapKey) then data = ParseJSON(reg.Read(mapKey))
    orderRepaired = false
    if Type(data) <> "roAssociativeArray"
        data = { order: [], items: {} }
    else if Type(data.items) <> "roAssociativeArray"
        data = { order: [], items: {} }
    else if Type(data.order) <> "roArray"
        ' La antigüedad original no se puede reconstruir; conservar las entradas.
        data.order = data.items.Keys()
        data.order.Sort()
        orderRepaired = true
    end if
    if data.items[key] = code and not orderRepaired then return
    if data.items[key] = invalid
        data.order.Push(key)
        while data.order.Count() > 200
            oldKey = data.order.Shift()
            if oldKey <> invalid then data.items.Delete(oldKey)
        end while
    end if
    data.items[key] = code
    reg.Write(mapKey, FormatJson(data))
    reg.Flush()
end sub
function VodFilterPref_Load(defaultMode = "all" as String) as String
    reg = CreateObject("roRegistrySection", "xuper_prefs")
    if reg = invalid or not reg.Exists("vod_filter") then return defaultMode
    v = SafeStr(reg.Read("vod_filter"))
    if v = "all" or v = "hide_hevc" or v = "only_h264" then return v
    return defaultMode
end function
sub VodFilterPref_Save(mode as String)
    reg = CreateObject("roRegistrySection", "xuper_prefs")
    if reg = invalid then return
    reg.Write("vod_filter", mode)
    reg.Flush()
end sub
function PcBridge_LoadHost() as String
    reg = CreateObject("roRegistrySection", "xuper_prefs")
    if reg <> invalid and reg.Exists("pc_bridge_host")
        v = SafeStr(reg.Read("pc_bridge_host")).Trim()
        if LCase(v) = "off" then return ""
        if v <> "" then return v
    end if
    return ""
end function
sub PcBridge_SaveHost(host as String)
    reg = CreateObject("roRegistrySection", "xuper_prefs")
    if reg = invalid then return
    v = SafeStr(host).Trim().Replace("http://", "").Replace("https://", "")
    sp = Instr(1, v, "/")
    if sp > 0 then v = Left(v, sp - 1)
    if v = "" or LCase(v) = "off"
        reg.Write("pc_bridge_host", "off")
    else
        if Instr(1, v, ":") = 0 then v = v + ":8787"
        reg.Write("pc_bridge_host", v)
    end if
    reg.Flush()
end sub
