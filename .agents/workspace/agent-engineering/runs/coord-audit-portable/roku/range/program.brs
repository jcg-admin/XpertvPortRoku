function ReadVodRange(ut as Object, port as Object, outPath as String, lo as LongInteger, hi as LongInteger) as Dynamic
    if not ut.AsyncGetToFile(outPath) then return invalid
    for attempt = 1 to 60
        msg = FakeWait(100, port)
        if m.top.cancelled then exit for
        if type(msg) = "roAssociativeArray"
            if msg.GetResponseCode() <> 206 then return invalid
            hdrs = msg.GetResponseHeaders()
            if hdrs = invalid then return invalid
            ' Rechazar contradicciones visibles; no inferir cabeceras
            ' que el mapa ya haya colapsado ni fuerza del validador.
            etag = ""
            etagSeen = false
            for each hk in hdrs
                if LCase(hk) = "etag"
                    value = SafeStr(hdrs[hk])
                    if etagSeen and etag <> value then return invalid
                    etag = value
                    etagSeen = true
                end if
            end for
            total = 0&
            info = invalid
            for each hk in hdrs
                if LCase(hk) = "content-range"
                    if info = invalid
                        info = m.testInfo
                        if info = invalid then return invalid
                        if info.size = invalid or info.size > 131072 then return invalid
                    end if
                    rangeTotal = VodRangeTotal(msg.GetResponseCode(), hdrs[hk], lo, hi, info.size)
                    if rangeTotal = 0& then return invalid
                    ' Comparar todos los rangos visibles antes de leer el cuerpo.
                    if total <> 0& and total <> rangeTotal then return invalid
                    total = rangeTotal
                end if
            end for
            if total = 0& then return invalid
            data = m.testData
            if not m.testReadOk then return invalid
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

function SafeStr(val as Dynamic) as String
    if val = invalid then return ""
    return val.ToStr()
end function
function FakeWait(ms, port)
    m.ticks = m.ticks + 1
    if m.ticks = port.cancelAt then m.top.cancelled = true
    if m.ticks = 1 then return port.event
    return invalid
end function
function BeginTransfer(path)
    return true
end function
sub CancelTransfer()
    m.calls = m.calls + 1
end sub
function HeaderValues()
    return m.hdrs
end function
function CodeValue()
    return m.code
end function
sub HeaderCase(id, headers, code, size, cancelAt)
    m.top = {cancelled:false}
    m.ticks = 0
    m.testInfo = {size:size}
    m.testReadOk = true
    m.testData = []
    if size <= 131072
        for i = 1 to size
            m.testData.Push(0)
        end for
    end if
    ut = {AsyncGetToFile:BeginTransfer, AsyncCancel:CancelTransfer, calls:0}
    ev = {GetResponseCode:CodeValue, GetResponseHeaders:HeaderValues, code:code, hdrs:headers}
    value = ReadVodRange(ut, {event:ev, cancelAt:cancelAt}, "synthetic", 0&, 65535&)
    etag = invalid
    total = invalid
    if value <> invalid
        etag = value.etag
        total = value.total
    end if
    keys = []
    for each key in headers
        keys.Push(key)
    end for
    etagBytes = invalid
    if etag <> invalid
        etagBytes = []
        for i = 1 to Len(etag)
            etagBytes.Push(Asc(Mid(etag, i, 1)))
        end for
    end if
    print "@" + FormatJson({id:id, accepted:value<>invalid, etagBytes:etagBytes, total:total, headerKeys:keys, cancelCalls:ut.calls, ticks:m.ticks})
end sub
sub Main()
    h = {"Content-Range":"bytes 0-999/1000", "eTaG":Chr(34) + "strong-a" + Chr(34)}
    HeaderCase("H01-mixed-case", h, 206, 1000, -1)
    h = {"content-range":"bytes 0-999/1000"}
    HeaderCase("H02-missing", h, 206, 1000, -1)
    h = {"content-range":"bytes 0-999/1000", "ETag":"W/" + Chr(34) + "weak-a" + Chr(34)}
    HeaderCase("H03-weak", h, 206, 1000, -1)
    h = CreateObject("roAssociativeArray")
    h.SetModeCaseSensitive()
    h["Content-Range"] = "bytes 0-999/1000"
    h["ETag"] = Chr(34) + "strong-a" + Chr(34)
    h["etag"] = Chr(34) + "strong-b" + Chr(34)
    HeaderCase("H04-conflicting-case-variants", h, 206, 1000, -1)
    h["etag"] = Chr(34) + "strong-a" + Chr(34)
    HeaderCase("H05-identical-case-variants", h, 206, 1000, -1)
    h["ETag"] = Chr(34) + "strong-b" + Chr(34)
    HeaderCase("H12-conflict-swapped", h, 206, 1000, -1)
    h["ETag"] = Chr(34) + "Strong-a" + Chr(34)
    HeaderCase("H13-case-sensitive-value", h, 206, 1000, -1)
    h = {"content-range":"bytes 0-999/1000", "ETag":Chr(34) + "strong-a" + Chr(34)}
    HeaderCase("H06-status-200", h, 200, 1000, -1)
    HeaderCase("H07-size-mismatch", h, 206, 999, -1)
    HeaderCase("H08-cancel-before-admission", h, 206, 1000, 1)
    h = {"content-range":"bytes 1-1000/1000", "ETag":Chr(34) + "strong-a" + Chr(34)}
    HeaderCase("H09-wrong-start", h, 206, 1000, -1)
    h = {"content-range":"bytes 0-999/1000", "ETag":Chr(34) + "strong-a" + Chr(34)}
    HeaderCase("H10-oversize", h, 206, 131073, -1)
    h = {"content-range":"bytes 0-999/1000"}
    h["etag"] = Chr(34) + "strong-a" + Chr(34)
    h["etag"] = Chr(34) + "strong-b" + Chr(34)
    HeaderCase("H11-same-key-collapsed", h, 206, 1000, -1)
    h = CreateObject("roAssociativeArray")
    h.SetModeCaseSensitive()
    h["Content-Range"] = "bytes 0-65535/90000"
    h["content-range"] = "bytes 0-65535/90001"
    HeaderCase("range-contradictory-total", h, 206, 65536, -1)
    h = CreateObject("roAssociativeArray")
    h.SetModeCaseSensitive()
    h["Content-Range"] = "bytes 0-65535/90001"
    h["content-range"] = "bytes 0-65535/90000"
    HeaderCase("range-contradictory-total-swapped", h, 206, 65536, -1)
    h = CreateObject("roAssociativeArray")
    h.SetModeCaseSensitive()
    h["Content-Range"] = "bytes 0-999/1000"
    h["content-range"] = "malformed"
    HeaderCase("range-valid-then-malformed", h, 206, 1000, -1)
    h = CreateObject("roAssociativeArray")
    h.SetModeCaseSensitive()
    h["Content-Range"] = "malformed"
    h["content-range"] = "bytes 0-999/1000"
    HeaderCase("range-malformed-then-valid", h, 206, 1000, -1)
    h = CreateObject("roAssociativeArray")
    h.SetModeCaseSensitive()
    h["Content-Range"] = "bytes 0-999/1000"
    h["content-range"] = "BYTES 0-999/1000 "
    HeaderCase("range-duplicate-equivalent", h, 206, 1000, -1)
    h = CreateObject("roAssociativeArray")
    h.SetModeCaseSensitive()
    h["Content-Range"] = "bytes 0-999/1000"
    h["content-range"] = "bytes 0-999/1000"
    HeaderCase("range-duplicate-identical", h, 206, 1000, -1)
    h = CreateObject("roAssociativeArray")
    h["Content-Range"] = "bytes 0-999/999"
    h["content-range"] = "bytes 0-999/1000"
    HeaderCase("range-collapsed-before-reader", h, 206, 1000, -1)
end sub
