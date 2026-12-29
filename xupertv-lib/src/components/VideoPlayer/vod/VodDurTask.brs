sub init()
    m.top.functionName = "RunVodDur"
end sub

sub RunVodDur()
    url = SafeStr(m.top.url).Trim()
    if url = "" or m.top.cancelled then return
    headers = m.top.headers
    head = FetchVodRange(url, headers, 0&, 65535&)
    if head = invalid or m.top.cancelled then return
    first = ExtractPtsFromTs(head.data, true, -1)
    if first = invalid then return

    start = head.total - 131072&
    if start < 0& then start = 0&
    tail = FetchVodRange(url, headers, start, head.total - 1&)
    if tail = invalid or m.top.cancelled then return
    if tail.total <> head.total then return
    ' Comparar validadores contradictorios sin inferir continuidad PTS.
    if head.etag <> invalid and tail.etag <> invalid
        if head.etag <> "" and tail.etag <> ""
            if head.etag <> tail.etag then return
        end if
    end if
    last = ExtractPtsFromTs(tail.data, false, first.pid)
    if last = invalid then return
    seconds = VodPtsSeconds(first.pts, last.pts)
    if seconds > 0 and not m.top.cancelled then m.top.duration = seconds
end sub

function FetchVodRange(url as String, headers as Dynamic, lo as LongInteger, hi as LongInteger) as Dynamic
    if m.top.cancelled then return invalid
    ut = CreateObject("roUrlTransfer")
    outPath = "tmp:/vd_" + ut.GetIdentity().ToStr().Trim() + ".ts"
    rangeVal = "bytes=" + lo.ToStr().Trim() + "-" + hi.ToStr().Trim()
    ut.SetUrl(url)
    ut.SetCertificatesFile("common:/certs/ca-bundle.crt")
    ut.InitClientCertificates()
    if headers <> invalid
        for each k in headers
            if LCase(SafeStr(k)) <> "range"
                ut.AddHeader(SafeStr(k), SafeStr(headers[k]))
            end if
        end for
    end if
    ut.AddHeader("Range", rangeVal)
    port = CreateObject("roMessagePort")
    ut.SetMessagePort(port)
    result = ReadVodRange(ut, port, outPath, lo, hi)
    DeleteFile(outPath)
    return result
end function

function ReadVodRange(ut as Object, port as Object, outPath as String, lo as LongInteger, hi as LongInteger) as Dynamic
    if not ut.AsyncGetToFile(outPath) then return invalid
    for attempt = 1 to 60
        msg = wait(100, port)
        if m.top.cancelled then exit for
        if type(msg) = "roUrlEvent"
            if msg.GetResponseCode() <> 206 then return invalid
            hdrs = msg.GetResponseHeadersArray()
            if Type(hdrs) <> "roArray" then return invalid
            etag = ""
            etagSeen = false
            total = 0&
            info = invalid
            for each field in hdrs
                if Type(field) <> "roAssociativeArray" or field.Count() <> 1 then return invalid
                key = field.Keys()[0]
                name = LCase(key)
                value = field[key]
                if name = "etag"
                    if Type(value) <> "String" and Type(value) <> "roString" then return invalid
                    if etagSeen and etag <> value then return invalid
                    etag = value
                    etagSeen = true
                else if name = "content-range"
                    if Type(value) <> "String" and Type(value) <> "roString" then return invalid
                    if info = invalid
                        info = CreateObject("roFileSystem").Stat(outPath)
                        if info = invalid then return invalid
                        if info.size = invalid or info.size > 131072 then return invalid
                    end if
                    rangeTotal = VodRangeTotal(msg.GetResponseCode(), value, lo, hi, info.size)
                    if rangeTotal = 0& then return invalid
                    ' La colección preserva también campos con el mismo nombre.
                    if total <> 0& and total <> rangeTotal then return invalid
                    total = rangeTotal
                end if
            end for
            if total = 0& then return invalid
            data = CreateObject("roByteArray")
            if not data.ReadFile(outPath) then return invalid
            if data.Count() <> info.size then return invalid
            return {total: total, data: data, etag: etag}
        end if
    end for
    ut.AsyncCancel()
    return invalid
end function

function VodRangeTotal(code as Integer, header as String, lo as LongInteger, hi as LongInteger, size as Integer) as LongInteger
    if code <> 206 or size < 564 then return 0&
    prefix = "bytes " + lo.ToStr().Trim() + "-"
    cr = LCase(header.Trim())
    if Left(cr, Len(prefix)) <> prefix then return 0&
    sl = Instr(1, cr, "/")
    if sl <= Len(prefix) or sl = Len(cr) or Len(cr) - sl > 15 then return 0&
    total = 0&
    for i = sl + 1 to Len(cr)
        c = Asc(Mid(cr, i, 1))
        if c < 48 or c > 57 then return 0&
        total = total * 10& + (c - 48)
    end for
    if hi >= total then hi = total - 1&
    if hi - lo + 1& <> size then return 0&
    if Left(cr, sl - 1) <> prefix + hi.ToStr().Trim() then return 0&
    return total
end function

function VodPtsSeconds(first as LongInteger, last as LongInteger) as Integer
    ' Un reinicio y una vuelta de 33 bits son ambiguos sin el tramo intermedio.
    if last <= first then return 0
    seconds = (last - first) \ 90000&
    if seconds <= 60& or seconds >= 43200& then return 0
    return Int(Val(seconds.ToStr()))
end function

function ExtractPtsFromTs(ba as Object, wantFirst as Boolean, selected as Integer) as Dynamic
    n = ba.Count()
    if n < 564 then return invalid
    best = invalid
    for o = 0 to 187
        if ba[o] = &h47 and ba[o + 188] = &h47 and ba[o + 376] = &h47
            for i = o to n - 188 step 188
                if ba[i] <> &h47 then return invalid
                pid = (ba[i + 1] and 31) * 256 + ba[i + 2]
                if selected = -1 or selected = pid
                    afc = (ba[i + 3] \ 16) and 3
                    if (ba[i + 1] and 128) <> 0 or (ba[i + 3] and 192) <> 0 then return invalid
                    if afc >= 2 and ba[i + 4] > 0 and ba[i + 5] >= 128 then return invalid
                    if (ba[i + 1] and 64) <> 0 and (afc = 1 or afc = 3)
                        p = 4
                        if afc = 3 then p = 5 + ba[i + 4]
                        if p + 14 <= 188
                            pts = VodVideoPts(ba, i + p)
                            if pts >= 0&
                                selected = pid
                                if best = invalid or not wantFirst then best = {pid: pid, pts: pts}
                            end if
                        end if
                    end if
                end if
            end for
            return best
        end if
    end for
    return invalid
end function

function VodVideoPts(ba as Object, p as Integer) as LongInteger
    if ba[p] <> 0 or ba[p+1] <> 0 or ba[p+2] <> 1 then return -1&
    if ba[p+3] < 224 or ba[p+3] > 239 then return -1&
    if (ba[p+6] and 192) <> 128 or ba[p+8] < 5 then return -1&
    flags = ba[p+7] and 192
    if flags < 128 or (flags = 192 and ba[p+8] < 10) then return -1&
    b0 = ba[p+9]
    b2 = ba[p+11]
    b4 = ba[p+13]
    if (b0 and 240) <> (flags \ 4) then return -1&
    if (b0 and 1) = 0 or (b2 and 1) = 0 or (b4 and 1) = 0 then return -1&
    pts = (0& + (b0 and 14)) * 536870912&
    pts = pts + (0& + ba[p+10]) * 4194304&
    pts = pts + (0& + (b2 and 254)) * 16384&
    return pts + (0& + ba[p+12]) * 128& + (b4 \ 2)
end function
