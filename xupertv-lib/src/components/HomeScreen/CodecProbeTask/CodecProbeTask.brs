sub init()
    m.top.functionName = "RunCodecProbe"
end sub

sub RunCodecProbe()
    gen = m.top.generation
    items = m.top.items
    if items = invalid or items.Count() = 0
        m.top.done = true
        return
    end if
    k = v4a21()
    if k = invalid
        m.top.done = true
        return
    end if
    slb = ProbeOp(k, "slbInfo", {})
    if slb = invalid or slb.cdn_list = invalid
        m.top.done = true
        return
    end if
    cdns = ProbeCollectVodCdns(slb)
    if cdns.Count() = 0
        m.top.done = true
        return
    end if

    for each item in items
        codec = ProbeSingleItem(k, cdns, item)
        if codec <> ""
            print "[XuperProbe] key="; item.key; " codec="; codec
            m.top.probeResult = { generation: gen, key: item.key, id: item.id, codec: codec }
        end if
        sleep(100)
    end for
    m.top.done = true
end sub

function ProbeCollectVodCdns(slb as Object) as Object
    out = []
    seen = {}
    if slb = invalid or slb.cdn_list = invalid then return out
    for pass = 0 to 1
        for each entry in slb.cdn_list
            if entry <> invalid and SafeStr(entry.tag) = "vod" and entry.url_list <> invalid and entry.url_list.Count() > 0
                authUrl = ""
                for each ul in entry.url_list
                    u = SafeStr(ul.url)
                    if u <> ""
                        isFree = (LCase(SafeStr(ul.tag)) = "free" or Instr(1, u, "tag=free") > 0)
                        isCfl = (LCase(SafeStr(ul.sign_type)) = "cfl" or Instr(1, u, "sign_type=cfl") > 0)
                        if pass = 0 and isFree and isCfl
                            authUrl = u : exit for
                        else if pass = 1 and authUrl = ""
                            authUrl = u
                        end if
                    end if
                end for
                if authUrl <> ""
                    for each rawAddr in [SafeStr(entry.main_addr), SafeStr(entry.spared_addr)]
                        h = ProbeHostOf(rawAddr)
                        if h <> "" and seen[h] = invalid
                            seen[h] = true
                            out.Push({ host: h, auth: authUrl })
                        end if
                    end for
                end if
            end if
        end for
        if out.Count() > 0 and pass = 0 then exit for
    end for
    return out
end function

function ProbeSingleItem(k as Object, cdns as Object, item as Object) as String
    contentId = SafeStr(item.contentId)
    if contentId = "" then return ""
    seriesContentId = SafeStr(item.seriesContentId)
    columnId = CoerceInteger(item.columnId)
    if columnId <= 0 then columnId = 87026

    if item.isSeries = true and seriesContentId = ""
        detail = ProbeOp(k, "itemData", { contentId: contentId })
        if detail = invalid then return ""
        ad = detail.assetData
        if ad = invalid then ad = detail
        if ad.simpleProgramList = invalid or ad.simpleProgramList.Count() = 0 then return ""
        ep0 = ad.simpleProgramList[0]
        epId = SafeStr(ep0.contentId)
        if epId = "" then return ""
        seriesContentId = contentId
        contentId = epId
        columnId = 0
    end if

    op = "playVod"
    args = { contentId: contentId, columnId: columnId }
    if seriesContentId <> ""
        op = "playVodEp"
        args.seriesContentId = seriesContentId
    end if
    licData = ProbeOp(k, op, args)
    if licData = invalid or licData.episodeList = invalid or licData.episodeList.Count() = 0 then return ""
    ep = licData.episodeList[0]
    if ep.totalMovieList = invalid or ep.totalMovieList.Count() = 0 then return ""

    detectedFallback = ""
    seen = {}
    for each tm in ep.totalMovieList
        if Type(tm.movieList) = "roArray"
            for each mv in tm.movieList
                mediaCode = SafeStr(mv.contentId)
                license = ""
                if mv.licenseList <> invalid and mv.licenseList.Count() > 0
                    license = SafeStr(mv.licenseList[0].license)
                end if
                if mediaCode <> "" and license <> ""
                    metaCodec = Hardware_DescribeDeclaredMedia(mv, invalid).codec
                    ' El códec de grupo o episodio no demuestra el de una variante.
                    if metaCodec = "H.264/AVC" then return "H.264/AVC"
                    if metaCodec <> "" and detectedFallback = "" then detectedFallback = metaCodec

                    vfmt = LCase(SafeStr(mv.videoFormat))
                    probeKey = mediaCode + "|" + vfmt
                    if metaCodec = "" and seen[probeKey] = invalid
                        seen[probeKey] = true
                        c = ProbeVariantBytes(k, cdns, mediaCode, license, vfmt)
                        if c = "H.264/AVC" then return "H.264/AVC"
                        if c <> "" and detectedFallback = "" then detectedFallback = c
                    end if
                end if
            end for
        end if
    end for
    return detectedFallback
end function

function ProbeVariantBytes(k as Object, cdns as Object, mediaCode as String, license as String, videoFmt = "" as String) as String
    baseTemplate = SafeStr(k.vodUrl)
    templates = [baseTemplate]
    if videoFmt = "mp4"
        pathEnd = Len(baseTemplate) + 1
        queryAt = Instr(1, baseTemplate, "?")
        fragmentAt = Instr(1, baseTemplate, "#")
        if queryAt > 0 and queryAt < pathEnd then pathEnd = queryAt
        if fragmentAt > 0 and fragmentAt < pathEnd then pathEnd = fragmentAt
        path = Left(baseTemplate, pathEnd - 1)
        if Right(path, 9) = "_media.ts"
            templates = [Left(path, Len(path) - 2) + "mp4" + Mid(baseTemplate, pathEnd), baseTemplate]
        end if
    end if
    for each template in templates
        for each cdn in cdns
            url = v4a28(template, { host: cdn.host, code: mediaCode })
            headers = ProbeStreamHeaders(k, cdn.auth, license)
            pathEnd = Len(url) + 1
            queryAt = Instr(1, url, "?")
            fragmentAt = Instr(1, url, "#")
            if queryAt > 0 and queryAt < pathEnd then pathEnd = queryAt
            if fragmentAt > 0 and fragmentAt < pathEnd then pathEnd = fragmentAt
            path = LCase(Left(url, pathEnd - 1))
            if Right(path, 5) = ".m3u8"
                c = ProbeHlsManifest(url, headers)
                if c <> "" then return c
            else if ProbeSupportsRange(url, headers)
                ba = FetchByteRange(url, headers, 0, 65535)
                if ba <> invalid
                    evidence = BmffRangeEvidence(ba)
                    if m.top <> invalid and m.top.traceEvidence = true
                        print "XPR_VOD_TRACE "; FormatJson({stage:"probe", sample:"range", container:evidence.container, structure:evidence.structure})
                    end if
                    c = ""
                    if ba.Count() >= 376 then c = evidence.codec
                    if c <> "" then return c
                end if
            end if
        end for
    end for
    return ""
end function

function ProbeHlsManifest(url as String, headers as Object) as String
    req = NewHttpReq(url, headers)
    port = CreateObject("roMessagePort")
    req.SetMessagePort(port)
    if not req.AsyncGetToString() then return ""
    msg = wait(4000, port)
    if msg = invalid
        req.AsyncCancel()
        return ""
    end if
    if type(msg) <> "roUrlEvent" or msg.GetResponseCode() < 200 or msg.GetResponseCode() >= 300 then return ""
    body = SafeStr(msg.GetString())
    if m.top <> invalid and m.top.traceEvidence = true
        header = CreateObject("roRegex", "^#EXTM3U(\r?\n|$)", "")
        if header.IsMatch(body)
            mapTag = CreateObject("roRegex", "(^|\n)#EXT-X-MAP:", "")
            mapStatus = "absent"
            if mapTag.IsMatch(body) then mapStatus = "present"
            print "XPR_VOD_TRACE "; FormatJson({stage:"probe", sample:"hls", protocol:"hls", map:mapStatus})
        end if
    end if
    return ClassifyHlsMasterCodec(body)
end function

function ClassifyHlsMasterCodec(body as String) as String
    lines = body.Split(Chr(10))
    if lines.Count() = 0 or lines[0].Trim() <> "#EXTM3U" then return ""
    quote = Chr(34)
    uriPattern = CreateObject("roRegex", "^[^\s<>" + quote + "]+$", "")
    avcPattern = CreateObject("roRegex", "^avc[13](\.[0-9a-f]{6})?$", "")
    hevcPattern = CreateObject("roRegex", "^(hvc1|hev1)(\.|$)", "")
    audioPattern = CreateObject("roRegex", "^(mp4a|ac-3|ec-3|opus|flac|alac)(\.|$)", "i")
    mediaTag = CreateObject("roRegex", "^#(EXTINF|EXT-X-TARGETDURATION|EXT-X-MAP):", "")
    uniform = ""
    pending = false
    descriptor = ""
    for each raw in lines
        line = raw.Trim()
        if mediaTag.IsMatch(line) then return ""
        if pending and line <> ""
            pending = false
            if Left(line, 1) <> "#" and uriPattern.IsMatch(line)
                declaredCodecs = ReadHlsDeclaredCodecs(descriptor)
                if declaredCodecs = "" then return ""
                variantCodec = ""
                for each rawToken in declaredCodecs.Split(",")
                    token = LCase(rawToken.Trim())
                    codec = ""
                    if avcPattern.IsMatch(token)
                        codec = "H.264/AVC"
                    else if hevcPattern.IsMatch(token)
                        codec = "H.265/HEVC"
                    else if not audioPattern.IsMatch(token)
                        return ""
                    end if
                    if codec <> ""
                        if variantCodec <> "" and variantCodec <> codec then return ""
                        variantCodec = codec
                    end if
                end for
                if variantCodec = "" or (uniform <> "" and uniform <> variantCodec) then return ""
                uniform = variantCodec
            end if
        end if
        if Left(line, 18) = "#EXT-X-STREAM-INF:"
            descriptor = Mid(line, 19)
            pending = true
        end if
    end for
    return uniform
end function

function ReadHlsDeclaredCodecs(descriptor as String) as String
    quote = Chr(34)
    quoted = false
    start = 1
    declared = ""
    hasResolution = false
    for cursor = 1 to Len(descriptor) + 1
        character = Mid(descriptor, cursor, 1)
        if character = quote then quoted = not quoted
        if not quoted and (character = "," or character = "")
            field = Mid(descriptor, start, cursor - start).Trim()
            equals = Instr(1, field, "=")
            name = ""
            if equals > 0 then name = Left(field, equals - 1).Trim()
            if name = "CODECS"
                if declared <> "" then return ""
                value = Mid(field, equals + 1)
                if Len(value) < 3 or Left(value, 1) <> quote or Right(value, 1) <> quote then return ""
                declared = Mid(value, 2, Len(value) - 2)
                if Instr(1, declared, quote) > 0 then return ""
            else if name = "RESOLUTION"
                if hasResolution then return ""
                dimensionPattern = CreateObject("roRegex", "^0*[1-9][0-9]*x0*[1-9][0-9]*$", "")
                if not dimensionPattern.IsMatch(Mid(field, equals + 1)) then return ""
                hasResolution = true
            else if field = "RESOLUTION"
                return ""
            end if
            start = cursor + 1
        end if
    end for
    if quoted then return ""
    return declared
end function

function ProbeSupportsRange(url as String, headers as Object) as Boolean
    return FetchByteRange(url, headers, 0, 0, 4000) <> invalid
end function

function FetchByteRange(url as String, headers as Object, startByte as Integer, endByte as Integer, timeoutMs = 5000 as Integer) as Dynamic
    if startByte < 0 or endByte < startByte then return invalid
    tmp = "tmp:/cprobe_" + Str(Rnd(2147483647)).Trim() + ".bin"
    req = NewHttpReq(url, headers)
    req.AddHeader("Range", "bytes=" + startByte.ToStr() + "-" + endByte.ToStr())
    port = CreateObject("roMessagePort")
    req.SetMessagePort(port)
    if not req.AsyncGetToFile(tmp) then return invalid
    msg = wait(timeoutMs, port)
    if msg = invalid or type(msg) <> "roUrlEvent"
        req.AsyncCancel()
        DeleteFile(tmp)
        return invalid
    end if
    if msg.GetResponseCode() <> 206
        DeleteFile(tmp)
        return invalid
    end if
    expectedBytes = ValidateCodecContentRange(msg.GetResponseHeadersArray(), startByte, endByte)
    if expectedBytes < 1
        DeleteFile(tmp)
        return invalid
    end if
    filesystem = CreateObject("roFileSystem")
    metadata = filesystem.Stat(tmp)
    if Type(metadata) <> "roAssociativeArray" or metadata.type <> "file" or metadata.size <> expectedBytes
        DeleteFile(tmp)
        return invalid
    end if
    ba = CreateObject("roByteArray")
    ok = ba.ReadFile(tmp)
    DeleteFile(tmp)
    if not ok or ba.Count() <> expectedBytes then return invalid
    return ba
end function

function ValidateCodecContentRange(headers as Dynamic, startByte as Integer, endByte as Integer) as Integer
    if Type(headers) <> "roArray" or startByte < 0 or endByte < startByte then return -1
    rangeValue = invalid
    encoded = false
    for each field in headers
        if Type(field) <> "roAssociativeArray" or field.Count() <> 1 then return -1
        for each name in field
            lowerName = LCase(name)
            value = field[name]
            if lowerName = "content-range" or lowerName = "content-encoding" or lowerName = "content-type"
                if Type(value) <> "String" and Type(value) <> "roString" then return -1
                if lowerName = "content-range"
                    if rangeValue <> invalid then return -1
                    rangeValue = value.Trim()
                else if lowerName = "content-encoding"
                    if encoded or LCase(value.Trim()) <> "identity" then return -1
                    encoded = true
                else
                    mime = LCase(value.Split(";")[0].Trim())
                    if mime = "text/html" or mime = "application/xhtml+xml" or mime = "application/json" then return -1
                    if Left(mime, 10) = "multipart/" or Right(mime, 5) = "+json" then return -1
                end if
            end if
        end for
    end for
    if rangeValue = invalid then return -1
    if LCase(Left(rangeValue, 6)) <> "bytes " then return -1
    interval = Mid(rangeValue, 7)
    dash = Instr(1, interval, "-")
    slash = Instr(1, interval, "/")
    if dash < 2 or slash <= dash + 1 then return -1
    receivedStart = ParseCodecRangeInteger(Left(interval, dash - 1))
    receivedEnd = ParseCodecRangeInteger(Mid(interval, dash + 1, slash - dash - 1))
    if receivedStart <> startByte or receivedEnd < receivedStart or receivedEnd > endByte then return -1
    totalText = Mid(interval, slash + 1)
    if totalText <> "*"
        total = ParseCodecRangeInteger(totalText)
        if total <= receivedEnd then return -1
        if receivedEnd < endByte and total <> receivedEnd + 1& then return -1
    else if receivedEnd <> endByte
        return -1
    end if
    count = receivedEnd - receivedStart + 1&
    if count > 2147483647& then return -1
    return Int(count)
end function

function ParseCodecRangeInteger(value as String) as LongInteger
    if Len(value) = 0 or Len(value) > 18 then return -1&
    number = 0&
    for i = 1 to Len(value)
        digit = Asc(Mid(value, i, 1)) - 48
        if digit < 0 or digit > 9 then return -1&
        number = number * 10& + digit
    end for
    return number
end function

function DetectCodecFromBytes(ba as Object) as String
    return BmffRangeEvidence(ba).codec
end function

function BmffRangeEvidence(ba as Object) as Object
    n = ba.Count()
    result = {codec:"", container:"unknown", structure:"none", conflict:false, fragmentInit:false}
    legacyTsCodec = invalid
    for i = 0 to 187
        if i + 376 < n and ba[i] = 71 and ba[i + 188] = 71 and ba[i + 376] = 71
            tsCodec = ParseMpegTsCodec(ba, i, result)
            if result.container = "mpegts"
                result.codec = tsCodec
                return result
            end if
            if legacyTsCodec = invalid then legacyTsCodec = tsCodec
        end if
    end for
    if n < 8 then return result
    kind = BmffKind(ba, 4)
    size = BmffSize(ba, 0)
    if kind = "ftyp" and size >= 16 and size <= n and size mod 4 = 0
        for offset = 8 to 11
            if ba[offset] < 32 or ba[offset] > 126 then return result
        end for
        result.container = "iso_bmff"
        result.structure = "file_type"
        BmffWalk(ba, 0, n, "root", result)
        if result.conflict then result.codec = ""
        if result.fragmentInit
            result.container = "fmp4"
            result.structure = "fragment_init"
        end if
    else
        offset = 0
        if kind = "styp" and size >= 16 and size <= n and size mod 4 = 0 then offset = size
        offset += BmffIndexSize(ba, offset, n)
        if BmffHasFragment(ba, offset, n)
            result.container = "fmp4"
            result.structure = "fragment_media"
        end if
    end if
    ' Sin contenedor corroborado, conserva el resultado histórico del códec.
    if result.container = "unknown" and legacyTsCodec <> invalid then result.codec = legacyTsCodec
    return result
end function

function BmffIndexSize(ba as Object, start as Integer, limit as Integer) as LongInteger
    if start + 32 > limit or BmffKind(ba, start + 4) <> "sidx" then return 0&
    size = BmffSize(ba, start)
    if size < 32 or size > limit - start or BmffSize(ba, start + 16) = 0 then return 0&
    fixedSize = 32
    version = ba[start + 8]
    if version = 1
        fixedSize = 40
    else if version <> 0
        return 0&
    end if
    if size < fixedSize then return 0&
    countOffset = start + fixedSize - 2
    references = ba[countOffset] * 256 + ba[countOffset + 1]
    if references = 0 or size <> fixedSize + references * 12 then return 0&
    return size
end function

function BmffHasFragment(ba as Object, start as Integer, limit as Integer) as Boolean
    if start + 16 > limit or BmffKind(ba, start + 4) <> "moof" then return false
    moofSize = BmffSize(ba, start)
    if moofSize < 16 or moofSize > limit - start - 8 then return false
    mediaStart = start + moofSize
    mediaSize = BmffSize(ba, mediaStart)
    if BmffKind(ba, mediaStart + 4) <> "mdat" or mediaSize <= 8 or mediaSize > limit - mediaStart then return false
    sawCompleteTrack = false
    cursor = start + 8
    while cursor + 8 <= mediaStart
        size = BmffSize(ba, cursor)
        if size < 8 or size > mediaStart - cursor then return false
        if BmffKind(ba, cursor + 4) = "traf"
            ending = cursor + size
            child = cursor + 8
            hasTrack = false
            hasSamples = false
            while child + 8 <= ending
                childSize = BmffSize(ba, child)
                if childSize < 8 or childSize > ending - child then return false
                if childSize >= 16 and BmffSize(ba, child + 12) > 0
                    childKind = BmffKind(ba, child + 4)
                    if childKind = "tfhd" then hasTrack = true
                    if childKind = "trun" then hasSamples = true
                end if
                child = child + childSize
            end while
            if child <> ending then return false
            if hasTrack and hasSamples then sawCompleteTrack = true
        end if
        cursor = cursor + size
    end while
    return cursor = mediaStart and sawCompleteTrack
end function

function BmffSize(ba as Object, offset as Integer) as LongInteger
    return ((ba[offset] * 256& + ba[offset + 1]) * 256& + ba[offset + 2]) * 256& + ba[offset + 3]
end function

function BmffKind(ba as Object, offset as Integer) as String
    return Chr(ba[offset]) + Chr(ba[offset + 1]) + Chr(ba[offset + 2]) + Chr(ba[offset + 3])
end function

function BmffWalk(ba as Object, start as Integer, limit as Integer, parent as String, evidence as Object) as Void
    cursor = start
    entries = -1
    if parent = "stsd"
        if cursor + 8 > limit then return
        entries = BmffSize(ba, cursor + 4)
        cursor = cursor + 8
    end if
    while cursor + 8 <= limit and entries <> 0
        size = BmffSize(ba, cursor)
        ' Se omiten tamaños extendidos y cajas incompletas en el prefijo.
        if size < 8 or size > limit - cursor then exit while
        finish = cursor + size
        kind = BmffKind(ba, cursor + 4)
        if (parent = "root" and kind = "moov") or (parent = "moov" and (kind = "trak" or kind = "mvex")) or (parent = "trak" and kind = "mdia") or (parent = "mdia" and kind = "minf") or (parent = "minf" and kind = "stbl") or (parent = "stbl" and kind = "stsd")
            BmffWalk(ba, cursor + 8, finish, kind, evidence)
        else if parent = "mvex" and kind = "trex" and size >= 32
            if BmffSize(ba, cursor + 12) > 0 then evidence.fragmentInit = true
        else if parent = "stsd"
            codec = BmffVideoEntry(ba, cursor, finish, kind)
            if codec <> ""
                if evidence.codec <> "" and evidence.codec <> codec then evidence.conflict = true
                evidence.codec = codec
            end if
            entries = entries - 1
        end if
        cursor = finish
    end while
end function

function BmffVideoEntry(ba as Object, start as Integer, limit as Integer, kind as String) as String
    config = ""
    codec = ""
    if kind = "avc1" or kind = "avc3"
        config = "avcC"
        codec = "H.264/AVC"
        minimumSize = 15
    else if kind = "hvc1" or kind = "hev1"
        config = "hvcC"
        codec = "H.265/HEVC"
        minimumSize = 31
    else
        return ""
    end if
    cursor = start + 86
    while cursor + 8 <= limit
        size = BmffSize(ba, cursor)
        if size < 8 or size > limit - cursor then return ""
        if BmffKind(ba, cursor + 4) = config and size >= minimumSize and ba[cursor + 8] = 1 then return codec
        cursor = cursor + size
    end while
    return ""
end function


function ParseMpegTsCodec(ba as Object, startOff as Integer, evidence = invalid as Dynamic) as String
    n = ba.Count()
    pmtPids = {}
    validPat = {}
    pktOff = startOff
    while pktOff + 188 <= n
        if ba[pktOff] <> 71 then exit while
        b1 = ba[pktOff + 1]
        b2 = ba[pktOff + 2]
        b3 = ba[pktOff + 3]
        pid = ((b1 and 31) * 256) + b2
        pusi = (b1 and 64) <> 0
        afc = Int(b3 / 16) and 3
        if (afc and 1) <> 0 and pusi
            p = pktOff + 4
            if (afc and 2) <> 0 and p < pktOff + 188
                p = p + 1 + ba[p]
            end if
            if p < pktOff + 188
                pointer = ba[p]
                p = p + 1 + pointer
                if p + 8 < pktOff + 188
                    if pid = 0 and ba[p] = 0
                        secLen = ((ba[p + 1] and 15) * 256) + ba[p + 2]
                        endSec = p + 3 + secLen - 4
                        if endSec > pktOff + 188 then endSec = pktOff + 188
                        k = p + 8
                        while k + 4 <= endSec
                            progNum = (ba[k] * 256) + ba[k + 1]
                            pmtPid = ((ba[k + 2] and 31) * 256) + ba[k + 3]
                            if progNum <> 0
                                pmtPids[pmtPid.ToStr()] = true
                                if p + 3 + secLen <= pktOff + 188 then validPat[pmtPid.ToStr()] = true
                            end if
                            k = k + 4
                        end while
                    else if pmtPids[pid.ToStr()] = true and ba[p] = 2 and p + 12 < pktOff + 188
                        secLen = ((ba[p + 1] and 15) * 256) + ba[p + 2]
                        progInfoLen = ((ba[p + 10] and 15) * 256) + ba[p + 11]
                        esPos = p + 12 + progInfoLen
                        endSec = p + 3 + secLen - 4
                        if endSec > pktOff + 188 then endSec = pktOff + 188
                        while esPos + 5 <= endSec
                            esInfoLen = ((ba[esPos + 3] and 15) * 256) + ba[esPos + 4]
                            if evidence <> invalid and validPat[pid.ToStr()] = true
                                if p + 3 + secLen <= pktOff + 188 and esPos + 5 + esInfoLen <= endSec
                                    evidence.container = "mpegts"
                                    evidence.structure = "transport_tables"
                                end if
                            end if
                            st = ba[esPos]
                            if st = 27 then return "H.264/AVC"
                            if st = 36 then return "H.265/HEVC"
                            if st = 2 or st = 1 then return "MPEG-2"
                            esPos = esPos + 5 + esInfoLen
                        end while
                    end if
                end if
            end if
        end if
        pktOff = pktOff + 188
    end while
    return ""
end function

function ProbeOp(k as Object, op as String, args as Object) as Dynamic
    body = v4a32(op, args)
    if body = "" then return invalid
    urls = Api_BuildPortalUrls(op, k)
    if urls.Count() = 0 then return invalid
    maxTry = urls.Count()
    if maxTry > 4 then maxTry = 4
    for i = 0 to maxTry - 1
        targetUrl = urls[i]
        req = NewHttpReq(targetUrl, Api_PortalHeaders(k))
        req.EnableEncodings(true)
        port = CreateObject("roMessagePort")
        req.SetMessagePort(port)
        if req.AsyncPostFromString(body)
            msg = wait(6500, port)
            if msg = invalid
                req.AsyncCancel()
            else if type(msg) = "roUrlEvent"
                status = msg.GetResponseCode()
                if status = 200
                    raw = msg.GetString()
                    if raw = invalid or Left(raw.Trim(), 1) <> "{" then return invalid
                    outer = ParseJSON(raw)
                    if Type(outer) <> "roAssociativeArray" or SafeStr(outer.returnCode) <> "0" then return invalid
                    data = outer.data
                    if Type(data) = "String" or Type(data) = "roString"
                        if data = "" then return data
                        plain = v4a05(data, k.key)
                        if plain = "" then return invalid
                        data = ParseJSON(plain)
                    end if
                    if i > 0 and data <> invalid then Api_SavePreferredPortalHost(Api_HostFromUrl(targetUrl))
                    return data
                end if
                if status > 0 and status <> 408 and status <> 502 and status <> 503 and status <> 504 then return invalid
            else
                req.AsyncCancel()
                return invalid
            end if
        end if
    end for
    return invalid
end function

function NewHttpReq(url as String, headers as Object) as Object
    req = CreateObject("roUrlTransfer")
    req.SetUrl(url)
    if headers <> invalid
        for each h in headers
            req.AddHeader(h, headers[h])
        end for
    end if
    req.SetCertificatesFile("common:/certs/ca-bundle.crt")
    req.InitClientCertificates()
    return req
end function

function ProbeStreamHeaders(k as Object, contentAuth as String, license as String) as Object
    h = {}
    if k.streamHeaders <> invalid
        for each name in k.streamHeaders
            h[name] = k.streamHeaders[name]
        end for
    end if
    h["Content-Auth"] = contentAuth
    h["Content-License"] = license
    return h
end function

function ProbeHostOf(mainAddr as String) as String
    h = mainAddr.Replace("https://", "").Replace("http://", "")
    sp = Instr(1, h, "/")
    if sp > 0 then h = Left(h, sp - 1)
    return h
end function
