sub init()
    m.top.functionName = "RunSrt"
end sub
sub RunSrt()
    url = m.top.url
    if url = invalid or url = "" then
        CompleteSubtitleTask("missing_source", [])
        return
    end if
    tmp = "tmp:/srt_" + Str(Rnd(2147483647)).Trim() + ".srt"
    xfer = CreateObject("roUrlTransfer")
    if xfer = invalid then
        CompleteSubtitleTask("transport_error", [])
        return
    end if
    xfer.SetCertificatesFile("common:/certs/ca-bundle.crt")
    xfer.InitClientCertificates()
    xfer.SetUrl(url)
    port = CreateObject("roMessagePort")
    if port = invalid
        CompleteSubtitleTask("transport_error", [])
        return
    end if
    xfer.SetMessagePort(port)
    if not xfer.AsyncGetToFile(tmp)
        DeleteFile(tmp)
        CompleteSubtitleTask("transport_error", [])
        return
    end if
    ' Un límite total de espera sustituye la descarga síncrona indefinida.
    msg = wait(15000, port)
    transferError = ""
    if msg = invalid
        transferError = "transport_timeout"
    else if Type(msg) <> "roUrlEvent"
        transferError = "transport_error"
    else if msg.GetSourceIdentity() <> xfer.GetIdentity() or msg.GetInt() <> 1
        transferError = "transport_error"
    end if
    if transferError <> ""
        xfer.AsyncCancel()
        xfer = invalid
        DeleteFile(tmp)
        CompleteSubtitleTask(transferError, [])
        return
    end if
    ok = msg.GetResponseCode()
    if ok <> 200
        DeleteFile(tmp)
        ' Sin una primera descarga válida no reinterpretar otra respuesta.
        resultCode = "http_error"
        if ok <= 0 then resultCode = "transport_error"
        if ok = 401 or ok = 403 then resultCode = "access_denied"
        CompleteSubtitleTask(resultCode, [])
        return
    end if
    ' Limitar memoria después de descargar; GetToFile no limita la red.
    fs = CreateObject("roFileSystem")
    size = invalid
    if fs <> invalid then size = SubtitleFileSize(fs.Stat(tmp))
    if size = invalid
        DeleteFile(tmp)
        CompleteSubtitleTask("local_read_error", [])
        return
    end if
    if size > 1048576
        DeleteFile(tmp)
        CompleteSubtitleTask("payload_too_large", [])
        return
    end if
    if size = 0
        DeleteFile(tmp)
        CompleteSubtitleTask("no_cues", [])
        return
    end if
    ba = CreateObject("roByteArray")
    loaded = false
    if ba <> invalid
        loaded = ba.ReadFile(tmp, 0, Int(size))
        if loaded then loaded = ba.Count() = size and SubtitleFileSize(fs.Stat(tmp)) = size
    end if
    DeleteFile(tmp)
    if not loaded
        ' Sólo se admite el cuerpo de la respuesta cuyo estado se verificó.
        ' No realizar una segunda solicitud con posible estado distinto.
        CompleteSubtitleTask("local_read_error", [])
        return
    end if
    text = BytesToUtf8(ba)
    if text = invalid then
        CompleteSubtitleTask("invalid_encoding", [])
        return
    end if
    if text = "" then
        CompleteSubtitleTask("no_cues", [])
        return
    end if
    cues = ParseSrt(text)
    if cues = invalid
        CompleteSubtitleTask("payload_too_large", [])
        return
    end if
    resultCode = "ready"
    if cues.Count() = 0 then resultCode = "no_cues"
    CompleteSubtitleTask(resultCode, cues)
end sub
sub CompleteSubtitleTask(resultCode as String, cues as Object)
    m.top.resultCode = resultCode
    m.top.cues = cues
end sub
function BytesToUtf8(ba as Object) as Dynamic
    n = ba.Count()
    start = 0
    if n >= 3 and ba[0] = 239 and ba[1] = 187 and ba[2] = 191 then start = 3
    if IsValidUtf8(ba, start)
        if start = 0 then return ba.ToAsciiString()
        sub_ = CreateObject("roByteArray")
        for i = start to n - 1
            sub_.Push(ba[i])
        end for
        return sub_.ToAsciiString()
    end if
    ' Una marca UTF-8 declara la codificación; no reinterpretar bytes corruptos.
    if start = 3 then return invalid
    out = CreateObject("roByteArray")
    for i = start to n - 1
        b = ba[i]
        if b < 128
            out.Push(b)
        else
            EncodeUtf8(out, Cp1252(b))
        end if
    end for
    return out.ToAsciiString()
end function
sub EncodeUtf8(out as Object, cp as Integer)
    if cp < 128
        out.Push(cp)
    else if cp < 2048
        out.Push(192 + Int(cp / 64))
        out.Push(128 + (cp mod 64))
    else
        out.Push(224 + Int(cp / 4096))
        out.Push(128 + (Int(cp / 64) mod 64))
        out.Push(128 + (cp mod 64))
    end if
end sub
function IsValidUtf8(ba as Object, start as Integer) as Boolean
    n = ba.Count()
    i = start
    while i < n
        b = ba[i]
        if b < 128
            i = i + 1
        else if b >= 194 and b <= 223
            if i + 1 >= n or ba[i+1] < 128 or ba[i+1] > 191 then return false
            i = i + 2
        else if b >= 224 and b <= 239
            if i + 2 >= n then return false
            if ba[i+1] < 128 or ba[i+1] > 191 then return false
            if ba[i+2] < 128 or ba[i+2] > 191 then return false
            if b = 224 and ba[i+1] < 160 then return false
            if b = 237 and ba[i+1] > 159 then return false
            i = i + 3
        else if b >= 240 and b <= 244
            if i + 3 >= n then return false
            if ba[i+1] < 128 or ba[i+1] > 191 then return false
            if ba[i+2] < 128 or ba[i+2] > 191 then return false
            if ba[i+3] < 128 or ba[i+3] > 191 then return false
            if b = 240 and ba[i+1] < 144 then return false
            if b = 244 and ba[i+1] > 143 then return false
            i = i + 4
        else
            return false
        end if
    end while
    return true
end function
function Cp1252(b as Integer) as Integer
    special = {
      "128": 8364, "130": 8218, "131": 402, "132": 8222, "133": 8230,
      "134": 8224, "135": 8225, "136": 710, "137": 8240, "138": 352,
      "139": 8249, "140": 338, "142": 381, "145": 8216, "146": 8217,
      "147": 8220, "148": 8221, "149": 8226, "150": 8211, "151": 8212,
      "152": 732, "153": 8482, "154": 353, "155": 8250, "156": 339,
      "158": 382, "159": 376 }
    v = special[b.ToStr()]
    if v <> invalid then return v
    return b
end function
function SubtitleFileSize(info as Dynamic) as Dynamic
    if Type(info) <> "roAssociativeArray" then return invalid
    if info.type <> "file" then return invalid
    kind = Type(info.size)
    if kind <> "Integer" and kind <> "roInt" and kind <> "LongInteger" and kind <> "roLongInteger" then return invalid
    if info.size < 0 then return invalid
    return info.size
end function
function ParseSrt(text as String) as Object
    ' Rechazar todo el documento; no aparentar una pista completa truncada.
    if Len(text) > 3145728 then return invalid
    cues = []
    blockRx = CreateObject("roRegex", "\r?\n(?:[ \t]*\r?\n)+", "")
    lineRx  = CreateObject("roRegex", "\r?\n", "")
    tsRx    = CreateObject("roRegex", "^[ \t]*(\d+):(\d+):(\d+)[,.](\d+)\s*-->\s*(\d+):(\d+):(\d+)[,.](\d+)(?:[ \t]|$)", "")
    tagRx   = CreateObject("roRegex", "<[^>]+>|\{[^}]*\}", "")
    ' Normaliza CRLF primero para conservar un solo salto por línea.
    normalizedText = text.Replace(Chr(13) + Chr(10), Chr(10)).Replace(Chr(13), Chr(10))
    ' La lectura directa como texto también puede entregar la marca inicial.
    leadingBomRx = CreateObject("roRegex", "^" + Chr(65279), "")
    normalizedText = leadingBomRx.Replace(normalizedText, "")
    blocks = blockRx.Split(normalizedText)
    if blocks.Count() > 16384 then return invalid
    ' WebVTT permite reloj mm:ss.mmm con horas opcionales. Sólo se
    ' habilita con una cabecera válida, nunca para una línea SRT ambigua.
    vttHeaderRx = CreateObject("roRegex", "^WEBVTT(?:[ \t][^\r\n]*)?(?:\n|$)", "")
    isWebVtt = vttHeaderRx.IsMatch(normalizedText)
    if isWebVtt
        tsRx = CreateObject("roRegex", "^[ \t]*(?:(\d+):)?(\d{2}):(\d{2})\.(\d{3})[ \t]+-->[ \t]+(?:(\d+):)?(\d{2}):(\d{2})\.(\d{3})(?:[ \t]|$)", "")
        ' El mapa MPEGTS requiere el reloj de segmentos HLS y no se
        ' interpreta como un archivo VOD autónomo.
        header = blocks.Shift()
        if Instr(1, header, Chr(10) + "X-TIMESTAMP-MAP=") > 0 then return cues
    end if
    vttMetadataRx = CreateObject("roRegex", "^(?:NOTE(?:[ \t\n]|$)|STYLE(?:\n|$)|REGION(?:\n|$))", "")
    needsSort = false
    for each block in blocks
        cue = invalid
        if not isWebVtt or not vttMetadataRx.IsMatch(block)
            cue = ParseBlock(block, lineRx, tsRx, tagRx)
        end if
        if cue <> invalid
            if cues.Count() >= 8192 or Len(cue.t) > 16384 then return invalid
            if cues.Count() > 0
                if cue.s < cues[cues.Count() - 1].s then needsSort = true
            end if
            cues.Push(cue)
        end if
    end for
    if not needsSort then return cues
    ' Agrupar inicios idénticos conserva el orden original de aparición.
    groups = []
    for index = 0 to cues.Count() - 1
        groups.Push({start: cues[index].s, ordinal: index})
    end for
    groups.SortBy("start")
    sorted = []
    index = 0
    while index < groups.Count()
        sameStart = [groups[index]]
        index += 1
        while index < groups.Count()
            if groups[index].start <> sameStart[0].start then exit while
            sameStart.Push(groups[index])
            index += 1
        end while
        if sameStart.Count() > 1 then sameStart.SortBy("ordinal")
        for each entry in sameStart
            sorted.Push(cues[entry.ordinal])
        end for
    end while
    return sorted
end function
function ParseBlock(block as Dynamic, lineRx as Object, tsRx as Object, tagRx as Object) as Dynamic
    if block = invalid or Len(block) = 0 then return invalid
    lines = lineRx.Split(block)
    tsIdx = -1
    for i = 0 to lines.Count() - 1
        if Instr(1, lines[i], "-->") > 0 then
            tsIdx = i
            exit for
        end if
    end for
    if tsIdx < 0 then return invalid
    mm = tsRx.Match(lines[tsIdx])
    if mm.Count() < 9 then return invalid
    ' Los minutos y segundos no pueden desbordar al campo siguiente.
    if Val(mm[2]) >= 60 or Val(mm[3]) >= 60 then return invalid
    if Val(mm[6]) >= 60 or Val(mm[7]) >= 60 then return invalid
    startS = HmsToSec(mm[1], mm[2], mm[3], mm[4])
    endS   = HmsToSec(mm[5], mm[6], mm[7], mm[8])
    if endS <= startS then return invalid
    txt = ""
    for j = tsIdx + 1 to lines.Count() - 1
        ln = lines[j]
        if ln <> invalid and Len(ln) > 0
            if txt <> "" then txt = txt + Chr(10)
            txt = txt + ln
        end if
    end for
    txt = tagRx.ReplaceAll(txt, "")
    if txt.Trim() = "" then return invalid
    return { s: startS, e: endS, t: txt }
end function
function HmsToSec(h as String, mn as String, s as String, fractionDigits as String) as Float
    if h = "" then h = "0"
    return Val(h) * 3600.0 + Val(mn) * 60.0 + Val(s) + Val("0." + fractionDigits)
end function
