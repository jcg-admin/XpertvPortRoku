sub init()
    m.top.functionName = "RunProxy"
end sub
sub RunProxy()
    srcUrl  = m.top.srcUrl
    headers = m.top.headers
    if srcUrl = "" or srcUrl = invalid
        m.top.error = "missing_url"
        return
    end if
    mp = CreateObject("roMessagePort")
    listener = CreateObject("roStreamSocket")
    listener.SetMessagePort(mp)
    addr = CreateObject("roSocketAddress")
    addr.SetPort(PROXY_PORT())
    listener.SetAddress(addr)
    listener.NotifyReadable(true)
    listener.Listen(4)
    if not listener.eOK()
        m.top.error = "socket_bind_failed"
        return
    end if
    m.top.ready = true
    m.buf = CreateObject("roByteArray")
    m.buf[4096] = 0
    m.srcUrl   = srcUrl
    m.headers  = headers
    candidates = BuildManifestProxyCandidates(srcUrl, headers, m.top.fallbackUrls, m.top.fallbackHeaders)
    m.candUrls = candidates.urls
    m.candHeaders = candidates.headers
    m.candIdx  = 0
    m.hits     = 0
    m.hasServedMedia = false
    m.coldNativeHandoffPending = false
    m.segKeys  = []       ' índices locales únicos en orden de aceptación
    m.segBlk   = {}       ' contador -> bloque de texto del segmento (#EXTINF + url, etc.)
    m.idxOf    = {}       ' contador -> indice de secuencia (MEDIA-SEQUENCE monotono)
    m.discBefore = {}  ' transiciones anteriores a cada bloque local
    m.discNext = 0
    m.emitDiscSeq = false
    m.windowEnded = false
    m.segmentOrigin = ""
    m.lastSourceSeq = -1
    m.lastSourceDisc = -1
    m.hiNum    = -1.0     ' contador mas alto visto (Float)
    m.nextIdx  = 0        ' proximo indice a asignar
    m.headerTpl = ""      ' lineas de cabecera del origen (sin MEDIA-SEQUENCE)
    while true
        wait(250, mp)
        if listener.IsReadable()
            c = listener.Accept()
            if c <> invalid
                ServeOne(c)
            end if
        end if
    end while
end sub
function BuildManifestProxyCandidates(srcUrl as String, headers as Dynamic, fbUrls as Dynamic, fbHeaders as Dynamic) as Object
    candidates = {urls:[srcUrl], headers:[headers]}
    if Type(fbUrls) <> "roArray" or Type(fbHeaders) <> "roArray" then return candidates
    for i = 0 to fbUrls.Count() - 1
        if i >= fbHeaders.Count() then exit for
        url = fbUrls[i]
        context = fbHeaders[i]
        ' Cada destino conserva su propio mapa, incluido un mapa vacío explícito.
        if Type(url) = "String" and url <> "" and url <> srcUrl and Type(context) = "roAssociativeArray"
            candidates.urls.Push(url)
            candidates.headers.Push(context)
        end if
    end for
    return candidates
end function

sub ServeOne(c as Object)
    got = false
    for i = 1 to 100
        if c.IsReadable()
            n = c.Receive(m.buf, 0, 4096)
            if n > 0
                got = true
                exit for
            else if n = 0
                exit for
            end if
        end if
        sleep(5)
    end for
    if got and m.coldNativeHandoffPending = true
        ' No sustituir el par publicado mientras su dueño recibe el aviso.
        SendManifest(c, "")
        c.Close()
        return
    end if
    if got
        m.top.coldNativeRequest = {}
        body = AccumulateAndBuild()
        if body = "" and m.hasServedMedia <> true and not m.requiresDirectMaster and m.coldMasterAlternate <> invalid
            m.top.coldNativeRequest = m.coldMasterAlternate
            m.coldNativeHandoffPending = true
            m.directHandoffReason = "master_playlist_requires_native"
            m.requiresDirectMaster = true
        end if
        if body <> "" and m.hasServedMedia <> true
            ' En el arranque, Roku conserva la base efectiva del origen.
            for each raw in body.Split(Chr(10))
                uri = raw.Trim()
                if uri <> "" and Left(uri, 1) <> "#"
                    prefix = LCase(uri)
                    if Left(prefix, 7) <> "http://" and Left(prefix, 8) <> "https://"
                        m.directHandoffReason = "relative_segments_require_native"
                        m.requiresDirectMaster = true
                        if m.candIdx <> invalid and m.candIdx > 0
                            m.top.coldNativeRequest = {url: m.srcUrl, headers: m.headers}
                            m.coldNativeHandoffPending = true
                        end if
                        body = ""
                        exit for
                    end if
                end if
            end for
        end if
        nativeOnlyStructure = m.directHandoffReason = "init_map_requires_native" or m.directHandoffReason = "master_playlist_requires_native"
        warmLayoutChange = m.directHandoffReason = "warm_relative_segments_require_native" or m.directHandoffReason = "warm_target_requires_native"
        m.top.warmPrimaryNeedsNative = m.hasServedMedia = true and m.candIdx <> invalid and m.candIdx = 0 and (nativeOnlyStructure or warmLayoutChange)
        m.hits = m.hits + 1
        complete = SendManifest(c, body)
        ' Una escritura corta no prueba que se envió toda la ventana.
        if complete and body <> "" then m.hasServedMedia = true
    end if
    c.Close()
    ' Permitir que el Video nativo resuelva las variantes del origen actual.
    if not got then return
    recoveryUrl = ""
    if m.candIdx <> invalid and m.candIdx > 0
        if m.directHandoffReason <> "relative_segments_require_native" and m.directHandoffReason <> "" and m.servedN > 0 then recoveryUrl = m.srcUrl
    end if
    if recoveryUrl = "" and m.warmLongAlternateUrl <> invalid then recoveryUrl = m.warmLongAlternateUrl
    if m.top.nativeRecoveryUrl <> recoveryUrl then m.top.nativeRecoveryUrl = recoveryUrl
    if m.requiresDirectMaster
        reason = m.directHandoffReason
        if reason = invalid or reason = "" then reason = "master_playlist_requires_native"
        m.top.error = reason
    end if
end sub
function AccumulateAndBuild() as String
    WINDOW_N = 6
    MAX_KEEP = 24
    MAX_TRIES = 3
    gotAny = false
    m.directHandoffReason = ""
    m.warmLongAlternateUrl = ""
    m.coldMasterAlternate = invalid
    publishedTarget = invalid
    if m.hasServedMedia = true and m.headerTpl <> invalid
        for each headerLine in m.headerTpl.Split(Chr(10))
            if Left(headerLine, 22) = "#EXT-X-TARGETDURATION:"
                publishedTarget = HlsSafeRangeInteger(Mid(headerLine, 23))
                exit for
            end if
        end for
    end if
    durationTag = CreateObject("roRegex", "^#EXTINF:([0-9]+)(\.([0-9]+))?,", "")
    playlistHeader = CreateObject("roRegex", "^#EXTM3U(\r?\n|$)", "")
    initMapTag = CreateObject("roRegex", "(^|\n)[ \t]*#EXT-X-MAP:", "")
    deltaTag = CreateObject("roRegex", "(^|\n)[ \t]*#EXT-X-SKIP:", "")
    m.requiresDirectMaster = false
    candCount = m.candUrls.Count()
    for ci = 0 to candCount - 1
        idx = (m.candIdx + ci) mod candCount
        curUrl = m.candUrls[idx]
        curHeaders = m.candHeaders[idx]
        for attempt = 1 to MAX_TRIES
            body = FetchManifest(curUrl, curHeaders)
            if not playlistHeader.IsMatch(body) then body = ""
            ' Una delta no es una lista autónoma: faltan los segmentos omitidos.
            if deltaTag.IsMatch(body) then body = ""
            if IsHlsMasterPlaylist(body)
                if idx = m.candIdx
                    m.directHandoffReason = "master_playlist_requires_native"
                else if m.hasServedMedia <> true and m.coldMasterAlternate = invalid
                    if Type(curHeaders) = "roAssociativeArray" then m.coldMasterAlternate = {url:curUrl, headers:curHeaders}
                end if
                exit for
            end if
            if initMapTag.IsMatch(body)
                if idx = m.candIdx then m.directHandoffReason = "init_map_requires_native"
                exit for
            end if
            if body <> ""
                needsNative = false
                gapPending = false
                sawGapUri = false
                sawAvailableUri = false
                for each raw in body.Split(Chr(10))
                    uri = LCase(raw.Trim())
                    if uri = "#ext-x-gap"
                        gapPending = true
                    else if uri <> "" and Left(uri, 1) <> "#"
                        if gapPending
                            sawGapUri = true
                        else
                            sawAvailableUri = true
                        end if
                        gapPending = false
                        if m.hasServedMedia = true and Left(uri, 7) <> "http://" and Left(uri, 8) <> "https://"
                            needsNative = true
                            exit for
                        end if
                    end if
                end for
                if needsNative
                    ' No incorporar referencias que cambiarían de base en loopback.
                    if idx = m.candIdx then m.directHandoffReason = "warm_relative_segments_require_native"
                    exit for
                end if
                ' Una lista sin segmentos disponibles no desplaza la ventana servida.
                if sawGapUri and not sawAvailableUri then body = ""
            end if
            if body <> "" and publishedTarget <> invalid
                candidateTarget = invalid
                pendingOverLimit = false
                hasOverLimitSegment = false
                for each raw in body.Split(Chr(10))
                    line = raw.Trim()
                    if Left(line, 22) = "#EXT-X-TARGETDURATION:"
                        candidateTarget = HlsSafeRangeInteger(Mid(line, 23))
                    else if Left(line, 8) = "#EXTINF:"
                        pendingOverLimit = false
                        durationParts = durationTag.Match(line)
                        if durationParts.Count() > 0
                            seconds = HlsSafeRangeInteger(durationParts[1])
                            if seconds <> invalid
                                pendingOverLimit = seconds > publishedTarget
                                if seconds = publishedTarget and Len(durationParts[3]) > 0
                                    pendingOverLimit = Left(durationParts[3], 1) >= "5"
                                end if
                            end if
                        end if
                    else if line <> "" and Left(line, 1) <> "#"
                        if pendingOverLimit then hasOverLimitSegment = true
                        pendingOverLimit = false
                    end if
                end for
                if candidateTarget <> invalid and candidateTarget > publishedTarget and hasOverLimitSegment
                    ' No cambiar el objetivo publicado ni mezclar segmentos fuera de él.
                    if idx = m.candIdx
                        m.directHandoffReason = "warm_target_requires_native"
                    else if m.warmLongAlternateUrl = ""
                        m.warmLongAlternateUrl = curUrl
                    end if
                    exit for
                end if
            end if
            if body <> ""
                nextBefore = m.nextIdx
                IngestManifest(body, curUrl)
                if m.nextIdx > nextBefore
                    m.directHandoffReason = ""
                    m.warmLongAlternateUrl = ""
                    gotAny = true
                    if idx <> m.candIdx
                        m.candIdx = idx
                        m.srcUrl = curUrl
                        m.headers = curHeaders
                    end if
                    exit for
                end if
                ' Una recarga repetida conserva el origen; una lista vacía o atrasada no.
                if idx = m.candIdx and m.segKeys.Count() > 0 and m.lastIngestHasCurrentMedia then gotAny = true
            end if
        end for
        if gotAny then exit for
    end for
    while m.segKeys.Count() > MAX_KEEP
        oldKey = m.segKeys.Shift()
        m.segBlk.Delete(oldKey)
        m.idxOf.Delete(oldKey)
        m.discBefore.Delete(oldKey)
    end while
    window = BuildManifestWindow(m.segKeys, m.idxOf, m.segBlk, m.discBefore, m.headerTpl, m.emitDiscSeq, WINDOW_N)
    m.servedSeq = window.sequence
    m.servedN = window.count
    m.requiresDirectMaster = m.directHandoffReason <> "" and window.count = 0
    if window.count > 0 and m.windowEnded = true then return window.body + "#EXT-X-ENDLIST" + Chr(10)
    return window.body
end function
function IsHlsMasterPlaylist(body as String) as Boolean
    marker = "#EXT-X-STREAM-INF:"
    iframeMarker = "#EXT-X-I-FRAME-STREAM-INF:"
    groupMarker = "#EXT-X-MEDIA:"
    if Instr(1, body, marker) = 0 and Instr(1, body, iframeMarker) = 0 and Instr(1, body, groupMarker) = 0 then return false
    for each raw in body.Split(Chr(10))
        line = raw.Trim()
        if Left(line, Len(marker)) = marker then return true
        if Left(line, Len(iframeMarker)) = iframeMarker then return true
        if Left(line, Len(groupMarker)) = groupMarker then return true
    end for
    return false
end function
sub IngestManifest(body as String, origin as String)
    nextBefore = m.nextIdx
    m.lastIngestHasCurrentMedia = false
    declaredDisc = false
    declaredEnd = false
    declaredVersion = false
    previousVersion = invalid
    previousVersionLine = ""
    if m.hasServedMedia = true and m.headerTpl <> invalid
        for each oldLine in m.headerTpl.Split(Chr(10))
            if Left(oldLine, 15) = "#EXT-X-VERSION:"
                previousVersion = HlsSafeRangeInteger(Mid(oldLine, 16))
                previousVersionLine = oldLine
                exit for
            end if
        end for
    end if
    lines = body.Split(Chr(10))
    header  = ""
    pending = ""      ' tags del segmento en curso (#EXT-SEGMENT, #EXTINF)
    sawSeg  = false
    expectSegment = false
    sourceSeq = -1&
    sourceDisc = 0
    transition = false
    rangeTag = ""
    previousRangeEnd = invalid
    previousRangeUri = ""
    lastListedSegmentIdentity = ""
    for each raw in lines
        ln = raw
        if Right(ln, 1) = Chr(13) then ln = Left(ln, Len(ln) - 1)
        if ln <> ""
            if ln = "#EXT-X-ENDLIST"
                declaredEnd = true
            else if ln = "#EXT-X-DISCONTINUITY"
                transition = true
            else if Left(ln, 30) = "#EXT-X-DISCONTINUITY-SEQUENCE:"
                sourceDisc = Mid(ln, 31).ToInt()
                declaredDisc = true
            else if Left(ln, 22) = "#EXT-X-MEDIA-SEQUENCE:"
                sequenceText = Mid(ln, 23)
                sourceSeq = -1&
                firstDigit = 1
                while firstDigit < Len(sequenceText) and Mid(sequenceText, firstDigit, 1) = "0"
                    firstDigit = firstDigit + 1
                end while
                sequenceText = Mid(sequenceText, firstDigit)
                ' Reservar un incremento por línea evita desbordar el Int64.
                sequenceLimit = 9223372036854775807& - lines.Count()
                limitText = sequenceLimit.ToStr()
                sequenceLength = Len(sequenceText)
                if sequenceLength > 0 and (sequenceLength < Len(limitText) or (sequenceLength = Len(limitText) and sequenceText <= limitText))
                    parsedSequence = 0&
                    for digitIndex = 1 to Len(sequenceText)
                        digit = Asc(Mid(sequenceText, digitIndex, 1)) - 48
                        if digit < 0 or digit > 9
                            parsedSequence = -1&
                            exit for
                        end if
                        parsedSequence = parsedSequence * 10& + digit
                    end for
                    sourceSeq = parsedSequence
                end if
            else if Left(ln, 17) = "#EXT-X-BYTERANGE:"
                rangeTag = ln
                pending = pending + ln + Chr(10)
            else if Left(ln, 8) = "#EXTINF:"
                expectSegment = true
                pending = pending + ln + Chr(10)
            else if ln = "#EXT-X-GAP" or Left(ln, 25) = "#EXT-X-PROGRAM-DATE-TIME:"
                pending = pending + ln + Chr(10)
            else if Left(ln, 22) = "#EXT-X-TARGETDURATION:"
                ' Una alterna más corta no reduce el objetivo de la ventana publicada.
                target = HlsSafeRangeInteger(Mid(ln, 23))
                if target <> invalid and m.headerTpl <> invalid
                    for each previousLine in m.headerTpl.Split(Chr(10))
                        if Left(previousLine, 22) = "#EXT-X-TARGETDURATION:"
                            previousTarget = HlsSafeRangeInteger(Mid(previousLine, 23))
                            if previousTarget <> invalid and previousTarget > target then ln = previousLine
                            exit for
                        end if
                    end for
                end if
                header = header + ln + Chr(10)
            else if Left(ln, 15) = "#EXT-X-VERSION:"
                declaredVersion = true
                incomingVersion = HlsSafeRangeInteger(Mid(ln, 16))
                if previousVersion <> invalid and incomingVersion <> invalid and incomingVersion < previousVersion then ln = previousVersionLine
                header = header + ln + Chr(10)
            else if Left(ln, 7) = "#EXTM3U" or Left(ln, 7) = "#EXT-X-"
                ' La ventana local elimina segmentos; no es una lista EVENT.
                ' La posición inicial del origen no se puede trasladar a esta línea de tiempo.
                ' El servidor local no ofrece recarga bloqueante ni actualizaciones delta.
                ' Las partes del origen no pertenecen a los segmentos completos publicados.
                isPartial = Left(ln, 12) = "#EXT-X-PART:" or Left(ln, 16) = "#EXT-X-PART-INF:"
                ' Una sola fuente no garantiza independencia en una ventana mixta.
                upstreamIndependence = ln = "#EXT-X-INDEPENDENT-SEGMENTS"
                if not sawSeg and not isPartial and not upstreamIndependence and ln <> "#EXT-X-PLAYLIST-TYPE:EVENT" and Left(ln, 13) <> "#EXT-X-START:" and Left(ln, 22) <> "#EXT-X-SERVER-CONTROL:"
                    header = header + ln + Chr(10)
                end if
            else if IsSegmentLine(ln) or (expectSegment and sourceSeq >= 0 and Left(ln, 1) <> "#")
                expectSegment = false
                sawSeg = true
                block = pending + ln + Chr(10)
                pending = ""
                rangeEnd = invalid
                if rangeTag <> ""
                    rangeText = Mid(rangeTag, 18)
                    separator = Instr(1, rangeText, "@")
                    if separator > 0
                        rangeLength = HlsSafeRangeInteger(Left(rangeText, separator - 1))
                        rangeOffset = HlsSafeRangeInteger(Mid(rangeText, separator + 1))
                    else
                        rangeLength = HlsSafeRangeInteger(rangeText)
                        rangeOffset = invalid
                        if ln = previousRangeUri and not transition then rangeOffset = previousRangeEnd
                    end if
                    if rangeLength <> invalid and rangeLength > 0 and rangeOffset <> invalid
                        if rangeOffset <= 2147483647 - rangeLength
                            rangeEnd = rangeOffset + rangeLength
                            if separator = 0
                                explicitTag = rangeTag + "@" + rangeOffset.ToStr()
                                block = block.Replace(rangeTag + Chr(10), explicitTag + Chr(10))
                            end if
                        end if
                    end if
                end if
                lastListedSegmentIdentity = ""
                if rangeTag = "" or rangeEnd <> invalid then lastListedSegmentIdentity = block
                previousRangeEnd = rangeEnd
                previousRangeUri = ln
                rangeTag = ""
                key = SegKey(ln)
                if sourceSeq >= 0 or key <> ""
                    switching = m.segmentOrigin <> origin and m.nextIdx > 0
                    if m.segmentOrigin <> origin
                        m.segmentOrigin = origin
                        m.lastSourceSeq = -1
                        m.lastSourceDisc = -1
                        m.hiNum = -1.0
                    end if
                    previousIndex = m.nextIdx
                    AddSeg(key, block, transition, sourceSeq, sourceDisc, switching)
                    if sourceSeq < 0 or sourceSeq = m.lastSourceSeq then m.lastIngestHasCurrentMedia = true
                    if m.nextIdx > previousIndex then m.lastAcceptedSegmentIdentity = lastListedSegmentIdentity
                end if
                if sourceSeq >= 0 then sourceSeq = sourceSeq + 1&
                if transition then sourceDisc = sourceDisc + 1
                transition = false
            else
                pending = pending + ln + Chr(10)
            end if
        end if
    end for
    ' Un EXTINF sin URI no puede confirmar el fin de una ventana.
    if expectSegment then declaredEnd = false
    ' Una lista atrasada no debe cambiar los metadatos de la ventana vigente.
    if m.nextIdx > nextBefore
        ' La ventana aún puede contener bloques admitidos bajo la versión previa.
        if previousVersion <> invalid and not declaredVersion then header = header + previousVersionLine + Chr(10)
        if header <> "" then m.headerTpl = header
        if declaredDisc then m.emitDiscSeq = true
        m.windowEnded = declaredEnd
    else if declaredEnd and sawSeg and origin = m.segmentOrigin
        ' Una secuencia repetida no demuestra que se conservó el último segmento.
        if lastListedSegmentIdentity <> "" and lastListedSegmentIdentity = m.lastAcceptedSegmentIdentity
            if sourceSeq > 0 and sourceSeq - 1& = m.lastSourceSeq then m.windowEnded = true
            if sourceSeq < 0 and m.lastSourceSeq < 0 then m.windowEnded = true
        end if
    end if
end sub
function HlsSafeRangeInteger(raw as String) as Dynamic
    if Len(raw) = 0 or Len(raw) > 10 then return invalid
    for digitIndex = 1 to Len(raw)
        digit = Asc(Mid(raw, digitIndex, 1))
        if digit < 48 or digit > 57 then return invalid
    end for
    if Len(raw) = 10 and raw > "2147483647" then return invalid
    return raw.ToInt()
end function
function IsSegmentLine(ln as String) as Boolean
    if Left(ln, 1) = "#" then return false
    if ln = "" then return false
    lower = LCase(ln)
    if Instr(1, lower, ".ts") > 0 then return true
    if Instr(1, lower, ".aac") > 0 then return true
    if Instr(1, lower, ".m4s") > 0 then return true
    if Instr(1, lower, ".fmp4") > 0 then return true
    if Instr(1, lower, ".mp4") > 0 then return true
    if Instr(1, lower, "http") > 0 or Instr(1, lower, "/") > 0 then return true
    return false
end function
sub AddSeg(key as String, block as String, transition as Boolean, sourceSeq as LongInteger, sourceDisc as Integer, switching as Boolean)
    ' Una URI puede repetirse o carecer de contador. La secuencia manda.
    if sourceSeq >= 0
        if sourceSeq <= m.lastSourceSeq then return
    else
        num = Val(key)
        if num <= m.hiNum then return
        m.hiNum = num
    end if
    key = m.nextIdx.ToStr()
    ' El origen puede haber descartado segmentos al reconectarse.
    ' Los nombres de archivo por sí solos no demuestran un hueco.
    if m.nextIdx = 0 then m.discNext = sourceDisc
    m.discBefore[key] = m.discNext
    missing = m.lastSourceSeq >= 0 and sourceSeq > m.lastSourceSeq + 1&
    removed = m.lastSourceDisc >= 0 and sourceDisc > m.lastSourceDisc
    if switching or transition or missing or removed
        block = "#EXT-X-DISCONTINUITY" + Chr(10) + block
        m.discNext = m.discNext + 1
        m.emitDiscSeq = true
    end if
    m.lastSourceSeq = sourceSeq
    m.lastSourceDisc = sourceDisc
    if transition then m.lastSourceDisc = m.lastSourceDisc + 1
    m.segBlk[key]  = block
    m.idxOf[key]   = m.nextIdx
    m.segKeys.Push(key)
    m.nextIdx = m.nextIdx + 1
end sub
function SegKey(urlLine as String) as String
    lower = LCase(urlLine)
    for each ext in [".ts", ".m4s", ".fmp4", ".aac", ".mp4"]
        p = Instr(1, lower, ext)
        if p > 0
            base = Left(urlLine, p - 1)
            for j = Len(base) to 1 step -1
                c = Mid(base, j, 1)
                if c = "_" or c = "-" or c = "/" then return Mid(base, j + 1)
            end for
            return base
        end if
    end for
    return ""
end function
function FetchManifest(url as String, headers as Object) as String
    ut = CreateObject("roUrlTransfer")
    ut.SetUrl(url)
    ut.SetCertificatesFile("common:/certs/ca-bundle.crt")
    ut.InitClientCertificates()
    if headers <> invalid
        for each k in headers
            ut.AddHeader(k, headers[k])
        end for
    end if
    ut.AddHeader("Cache-Control", "no-cache")
    ut.SetMinimumTransferRate(100, 8)
    body = ut.GetToString()
    if body = invalid then return ""
    if Instr(1, body, "#EXTM3U") = 0 then return ""
    return body
end function
function SendManifest(c as Object, body as String) as Boolean
    CRLF = Chr(13) + Chr(10)
    if body = ""
        out = "HTTP/1.1 503 Service Unavailable" + CRLF + "Content-Length: 0" + CRLF + "Connection: close" + CRLF + CRLF
    else
        head = "HTTP/1.1 200 OK" + CRLF
        head = head + "Content-Type: application/vnd.apple.mpegurl" + CRLF
        head = head + "Content-Length: " + Len(body).ToStr() + CRLF
        head = head + "Cache-Control: no-cache" + CRLF
        head = head + "Connection: close" + CRLF + CRLF
        out = head + body
    end if
    ba = CreateObject("roByteArray")
    ba.FromAsciiString(out)
    total = ba.Count()
    sent  = 0
    while sent < total
        n = c.Send(ba, sent, total - sent)
        if n <= 0 or n > total - sent then return false
        sent = sent + n
    end while
    return true
end function
