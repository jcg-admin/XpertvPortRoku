sub init()
    m.top.functionName = "RunTsProxy"
end sub

sub RunTsProxy()
    if m.top.stopReq then return
    srcUrl = SafeStr(m.top.srcUrl).Trim()
    if srcUrl = "" or Left(LCase(srcUrl), 7) <> "http://"
        m.top.error = "url_no_http"
        return
    end if

    mp = CreateObject("roMessagePort")
    m.mp = mp
    m.top.ObserveField("stopReq", mp)

    listener = invalid
    boundPort = 0
    for p = 8889 to 8899
        sock = CreateObject("roStreamSocket")
        sock.SetMessagePort(mp)
        addr = CreateObject("roSocketAddress")
        addr.SetHostName("127.0.0.1")
        addr.SetPort(p)
        if not addr.IsAddressValid()
            sock.Close()
            return
        end if
        sock.SetAddress(addr)
        sock.NotifyReadable(true)
        listening = sock.Listen(4)
        if listening and sock.eOK()
            listener = sock
            boundPort = p
            exit for
        end if
        sock.Close()
    end for

    if listener = invalid
        m.top.error = "bind_failed"
        return
    end if

    m.listener = listener
    m.srcUrl = srcUrl
    m.headers = m.top.headers
    m.targetAudioIdx = m.top.targetAudioIdx
    if m.targetAudioIdx = invalid then m.targetAudioIdx = -1
    m.varTokens = ParseAudioInfoTokens(SafeStr(m.top.audioInfo))
    m.pmtPid = -1
    m.reportedPmt = false
    m.stopFlag = false
    m.crcTable = BuildMpeg2CrcTable()

    if m.top.stopReq
        listener.Close()
        return
    end if
    m.pendingRequest = ""
    m.requestPath = "/" + m.top.generation.ToStr() + "/" + CreateObject("roDeviceInfo").GetRandomUUID() + "/vod.ts"
    m.top.proxyUrl = "http://127.0.0.1:" + boundPort.ToStr() + m.requestPath
    m.top.ready = true
    print "[XuperTsProxy] listening port="; boundPort; " targetIdx="; m.targetAudioIdx

    while not m.stopFlag
        ProxyWait(250)
        if m.stopFlag then exit while
        if listener.IsReadable()
            c = listener.Accept()
            while c <> invalid and not m.stopFlag
                c.SetMessagePort(mp)
                c.NotifyReadable(true)
                c.NotifyException(true)
                nextClient = ServeClient(c)
                c.Close()
                if m.stopFlag then exit while
                c = nextClient
            end while
        end if
    end while

    listener.Close()
    m.top.ready = false
    m.top.proxyUrl = ""
    print "[XuperTsProxy] stopped port="; boundPort
end sub

sub ProxyWait(ms as Integer)
    ev = wait(ms, m.mp)
    if m.top.stopReq then m.stopFlag = true
    if ev <> invalid and type(ev) = "roSGNodeEvent"
        if ev.GetField() = "stopReq" and ev.GetData() = true
            m.stopFlag = true
        end if
    end if
end sub

function ValidProxyRequest(req as String) as Boolean
    if req = "" then return false
    parts = req.Split(Chr(10))[0].Trim().Split(" ")
    if parts.Count() <> 3 then return false
    if parts[0] <> "HEAD" and parts[0] <> "GET" then return false
    if parts[2] <> "HTTP/1.1" and parts[2] <> "HTTP/1.0" then return false
    return parts[1] = m.requestPath
end function

' Never discard the active stream for a stale generation or incomplete request.
function PendingProxyClient() as Dynamic
    nc = m.listener.Accept()
    if nc = invalid then return invalid
    nc.SetMessagePort(m.mp)
    nc.NotifyReadable(true)
    nc.NotifyException(true)
    req = ReadClientHeaders(nc)
    if not m.stopFlag and ValidProxyRequest(req)
        m.pendingRequest = req
        return nc
    end if
    nc.Close()
    return invalid
end function

function ServeClient(c as Object) as Dynamic
    reqStr = m.pendingRequest
    m.pendingRequest = ""
    if reqStr = "" then reqStr = ReadClientHeaders(c)
    if not ValidProxyRequest(reqStr) then return invalid
    lines = reqStr.Split(Chr(10))
    method = lines[0].Split(" ")[0]
    reqRange = ""
    for i = 1 to lines.Count() - 1
        ln = lines[i]
        if Right(ln, 1) = Chr(13) then ln = Left(ln, Len(ln) - 1)
        col = Instr(1, ln, ":")
        if col > 0
            k = LCase(Left(ln, col - 1).Trim())
            if k = "range"
                reqRange = Mid(ln, col + 1).Trim()
                exit for
            end if
        end if
    end for

    reqStart = 0&
    skipBytes = 0
    upRange = reqRange
    hasRange = false
    if reqRange <> "" and LCase(Left(reqRange, 6)) = "bytes="
        spec = Mid(reqRange, 7).Trim()
        dash = Instr(1, spec, "-")
        if dash > 1
            startStr = Left(spec, dash - 1).Trim()
            endStr = Mid(spec, dash + 1).Trim()
            if startStr <> "" and IsDigitsOnly(startStr)
                hasRange = true
                reqStart = ParseLong(startStr)
                skipBytes = LongToInt(reqStart mod 188&)
                if skipBytes > 0
                    upStart = reqStart - (0& + skipBytes)
                    upRange = "bytes=" + LongToStr(upStart) + "-" + endStr
                end if
            end if
        end if
    end if

    if reqRange <> ""
        if not hasRange then return invalid
        if Len(startStr) > 18 then return invalid
        if endStr <> ""
            if not IsDigitsOnly(endStr) or Len(endStr) > 18 then return invalid
            if ParseLong(endStr) < reqStart then return invalid
        end if
    end if
    curUrl = m.srcUrl
    upSock = invalid
    hdrRes = invalid
    for redir = 0 to 2
        parsed = ParseHttpUrl(curUrl)
        if parsed = invalid
            print "[XuperTsProxy] bad url"
            return invalid
        end if
        if redir = 0 then origin = LCase(parsed.hostHeader)
        if m.top.stopReq then return invalid
        upSock = ConnectUpstream(parsed.host, parsed.port)
        if upSock = invalid
            print "[XuperTsProxy] upSock invalid host="; parsed.host
            return invalid
        end if

        outReq = method + " " + parsed.path + " HTTP/1.1" + Chr(13) + Chr(10)
        outReq = outReq + "Host: " + parsed.hostHeader + Chr(13) + Chr(10)
        if m.headers <> invalid and LCase(parsed.hostHeader) = origin
            for each hk in m.headers
                hl = LCase(SafeStr(hk))
                if hl <> "host" and hl <> "range" and hl <> "connection"
                    outReq = outReq + SafeStr(hk) + ": " + SafeStr(m.headers[hk]) + Chr(13) + Chr(10)
                end if
            end for
        end if
        if upRange <> ""
            outReq = outReq + "Range: " + upRange + Chr(13) + Chr(10)
        end if
        outReq = outReq + "Connection: close" + Chr(13) + Chr(10) + Chr(13) + Chr(10)

        if not SendStringAll(upSock, outReq)
            print "[XuperTsProxy] SendStringAll upstream failed eOK="; upSock.eOK()
            upSock.Close()
            return invalid
        end if

        hdrRes = ReadUpstreamHeaders(upSock)
        if hdrRes = invalid
            print "[XuperTsProxy] ReadUpstreamHeaders invalid"
            upSock.Close()
            return invalid
        end if

        stCode = hdrRes.statusCode
        if (stCode = 301 or stCode = 302 or stCode = 303 or stCode = 307 or stCode = 308) and hdrRes.location <> ""
            nextU = hdrRes.location
            upSock.Close()
            upSock = invalid
            if Left(LCase(nextU), 7) <> "http://" then return invalid
            curUrl = nextU
        else
            exit for
        end if
    end for

        if upSock = invalid or hdrRes = invalid
            SendStringAll(c, "HTTP/1.1 502 Bad Gateway" + Chr(13) + Chr(10) + "Content-Length: 0" + Chr(13) + Chr(10) + "Connection: close" + Chr(13) + Chr(10) + Chr(13) + Chr(10))
            return invalid
        end if

    if hdrRes.statusCode <> 206
        skipBytes = 0
    else if not hasRange or hdrRes.rangeStart <> reqStart - skipBytes
        upSock.Close()
        return invalid
    end if
    respHdr = BuildClientResponseHeaders(hdrRes.rawHeaders, skipBytes, reqStart, hasRange)
    print "[XuperTsProxy] req "; method; " range="; reqRange; " -> status="; hdrRes.statusCode; " skip="; skipBytes
    if not SendStringAll(c, respHdr)
        upSock.Close()
        return invalid
    end if

    if method = "HEAD"
        upSock.Close()
        return invalid
    end if

    nextClient = StreamAndPatch(c, upSock, hdrRes.bodyBytes, hdrRes.bodyLen, skipBytes)
    upSock.Close()
    return nextClient
end function

function ReadClientHeaders(c as Object) as String
    ba = CreateObject("roByteArray")
    ba[4096] = 0
    s = ""
    t0 = CreateObject("roTimespan")
    t0.Mark()
    while t0.TotalMilliseconds() < 500
        if m.stopFlag or m.top.stopReq then return ""
        if c.IsReadable()
            n = c.Receive(ba, 0, 4096)
            if n > 0
                for i = 0 to n - 1
                    s = s + Chr(ba[i])
                end for
                finish = Instr(1, s, Chr(13) + Chr(10) + Chr(13) + Chr(10))
                if finish > 0 and finish + 3 <= 16384 then return Left(s, finish - 1)
                if Len(s) >= 16384 then return ""
            else if n = 0
                exit while
            else if not c.eWouldBlock()
                exit while
            end if
        else
            if c.IsException() then exit while
            ProxyWait(25)
            if m.stopFlag or m.top.stopReq then return ""
        end if
    end while
    return ""
end function

function ConnectUpstream(host as String, port as Integer) as Dynamic
    addr = CreateObject("roSocketAddress")
    addr.SetHostName(host)
    addr.SetPort(port)
    if not addr.IsAddressValid()
        print "[XuperTsProxy] invalid addr host="; host
        return invalid
    end if
    s = CreateObject("roStreamSocket")
    s.SetSendToAddress(addr)
    if not s.Connect()
        print "[XuperTsProxy] connect failed host="; host; " eOK="; s.eOK()
        s.Close()
        return invalid
    end if
    s.SetMessagePort(m.mp)
    s.NotifyReadable(true)
    s.NotifyWritable(false)
    s.NotifyException(true)
    return s
end function

function ReadUpstreamHeaders(s as Object) as Dynamic
    buf = CreateObject("roByteArray")
    buf[8192] = 0
    total = 0
    endPos = -1
    t0 = CreateObject("roTimespan")
    t0.Mark()
    while t0.TotalMilliseconds() < 8000 and total < 8192
        if m.stopFlag or m.top.stopReq then return invalid
        if s.IsReadable()
            n = s.Receive(buf, total, 8192 - total)
            if n > 0
                oldTotal = total
                total = total + n
                scanFrom = oldTotal - 3
                if scanFrom < 0 then scanFrom = 0
                for i = scanFrom to total - 4
                    if buf[i] = 13 and buf[i + 1] = 10 and buf[i + 2] = 13 and buf[i + 3] = 10
                        endPos = i
                        exit for
                    end if
                end for
                if endPos >= 0 then exit while
            else if n = 0
                print "[XuperTsProxy] upHdr EOF total="; total
                exit while
            else if not s.eWouldBlock()
                print "[XuperTsProxy] upHdr err eOK="; s.eOK()
                return invalid
            end if
        else
            if s.IsException()
                print "[XuperTsProxy] upHdr IsException"
                return invalid
            end if
            ProxyWait(40)
        end if
    end while
    if endPos < 0
        print "[XuperTsProxy] upHdr timeout total="; total
        return invalid
    end if

    hdrText = ""
    for i = 0 to endPos - 1
        hdrText = hdrText + Chr(buf[i])
    end for
    bodyStart = endPos + 4
    bodyLen = total - bodyStart
    bodyBytes = CreateObject("roByteArray")
    if bodyLen > 0
        bodyBytes[bodyLen - 1] = 0
        for i = 0 to bodyLen - 1
            bodyBytes[i] = buf[bodyStart + i]
        end for
    end if

    stCode = 0
    loc = ""
    rangeStart = -1&
    lines = hdrText.Split(Chr(10))
    if lines.Count() > 0
        p = lines[0].Trim().Split(" ")
        if p.Count() >= 2 then stCode = Int(Val(p[1]))
    end if
    for i = 1 to lines.Count() - 1
        ln = lines[i]
        if Right(ln, 1) = Chr(13) then ln = Left(ln, Len(ln) - 1)
        col = Instr(1, ln, ":")
        if col > 0
            key = LCase(Left(ln, col - 1).Trim())
            if key = "transfer-encoding" then return invalid
            if key = "content-range"
                value = Mid(ln, col + 1).Trim()
                dash = Instr(1, value, "-")
                if dash > 7 and dash <= 25 and LCase(Left(value, 6)) = "bytes "
                    digits = Mid(value, 7, dash - 7)
                    if IsDigitsOnly(digits) then rangeStart = ParseLong(digits)
                end if
            else if key = "location"
                loc = Mid(ln, col + 1).Trim()
            end if
        end if
    end for

    return {
        statusCode: stCode,
        rangeStart: rangeStart,
        location: loc,
        rawHeaders: hdrText,
        bodyBytes: bodyBytes,
        bodyLen: bodyLen
    }
end function

function BuildClientResponseHeaders(rawHdr as String, skipBytes as Integer, reqStart as LongInteger, hasRange as Boolean) as String
    CRLF = Chr(13) + Chr(10)
    lines = rawHdr.Split(Chr(10))
    if lines.Count() = 0 then return "HTTP/1.1 502 Bad Gateway" + CRLF + "Connection: close" + CRLF + CRLF
    statusLn = lines[0]
    if Right(statusLn, 1) = Chr(13) then statusLn = Left(statusLn, Len(statusLn) - 1)
    out = statusLn + CRLF
    hasType = false
    hasAccept = false
    for i = 1 to lines.Count() - 1
        ln = lines[i]
        if Right(ln, 1) = Chr(13) then ln = Left(ln, Len(ln) - 1)
        if ln <> ""
            col = Instr(1, ln, ":")
            if col > 0
                k = Left(ln, col - 1).Trim()
                kl = LCase(k)
                v = Mid(ln, col + 1).Trim()
                if kl = "connection" or kl = "transfer-encoding" or kl = "keep-alive"
                    ' skip
                else if kl = "content-length" and skipBytes > 0 and IsDigitsOnly(v)
                    cl = ParseLong(v) - (0& + skipBytes)
                    if cl < 0& then cl = 0&
                    out = out + "Content-Length: " + LongToStr(cl) + CRLF
                else if kl = "content-range" and skipBytes > 0 and hasRange
                    ' Rewrite "bytes upStart-end/total" -> "bytes reqStart-end/total"
                    dash = Instr(1, v, "-")
                    if dash > 0 and LCase(Left(v, 6)) = "bytes "
                        out = out + "Content-Range: bytes " + LongToStr(reqStart) + Mid(v, dash) + CRLF
                    else
                        out = out + ln + CRLF
                    end if
                else
                    if kl = "content-type" then hasType = true
                    if kl = "accept-ranges" then hasAccept = true
                    out = out + k + ": " + v + CRLF
                end if
            end if
        end if
    end for
    if not hasType then out = out + "Content-Type: video/MP2T" + CRLF
    if not hasAccept then out = out + "Accept-Ranges: bytes" + CRLF
    out = out + "Connection: close" + CRLF + CRLF
    return out
end function

function StreamAndPatch(c as Object, upSock as Object, initBytes as Object, initLen as Integer, skipBytes as Integer) as Dynamic
    CHUNK = 65536
    workBuf = CreateObject("roByteArray")
    workBuf[CHUNK + 256] = 0
    carry = 0
    if initLen > 0
        toCopy = initLen
        if toCopy > CHUNK then toCopy = CHUNK
        for i = 0 to toCopy - 1
            workBuf[i] = initBytes[i]
        end for
        carry = toCopy
    end if
    firstSkip = skipBytes
    idle = CreateObject("roTimespan")
    idle.Mark()

    while true
        if m.stopFlag or m.top.stopReq then return invalid
        if m.listener.IsReadable()
            nc = PendingProxyClient()
            if nc <> invalid then return nc
            if m.stopFlag or m.top.stopReq then return invalid
        end if

        if c.IsException() then return invalid
        if idle.TotalMilliseconds() >= 15000 then return invalid
        eof = false
        if carry < CHUNK
            if upSock.IsReadable()
                n = upSock.Receive(workBuf, carry, CHUNK - carry)
                if n > 0
                    carry = carry + n
                    idle.Mark()
                else if n = 0
                    eof = true
                else if not upSock.eWouldBlock()
                    eof = true
                end if
            else if upSock.IsException()
                eof = true
            else if carry = 0
                ProxyWait(25)
            end if
        end if

        if carry >= 188
            remBytes = carry mod 188
            fullLen = carry - remBytes
            ScanAndPatchChunk(workBuf, fullLen)
            sendStart = firstSkip
            firstSkip = 0
            if sendStart < fullLen
                resSend = SendBytesNonBlocking(c, workBuf, sendStart, fullLen - sendStart)
                if resSend <> invalid then return resSend
                if m.sendFailed then return invalid
                idle.Mark()
            else if sendStart >= fullLen
                firstSkip = sendStart - fullLen
            end if
            for j = 0 to remBytes - 1
                workBuf[j] = workBuf[fullLen + j]
            end for
            carry = remBytes
        else if carry > 0 and not eof
            if m.listener.IsReadable()
                nc = PendingProxyClient()
                if nc <> invalid then return nc
            end if
            ProxyWait(15)
        end if

        if eof
            if carry > firstSkip
                resSend = SendBytesNonBlocking(c, workBuf, firstSkip, carry - firstSkip)
                if resSend <> invalid then return resSend
            end if
            exit while
        end if
    end while
    return invalid
end function

function SendBytesNonBlocking(c as Object, buf as Object, offset as Integer, length as Integer) as Dynamic
    curIdx = offset
    remLen = length
    idle = CreateObject("roTimespan")
    idle.Mark()
    m.sendFailed = true
    while remLen > 0
        if m.stopFlag or m.top.stopReq then return invalid
        if m.listener.IsReadable()
            nc = PendingProxyClient()
            if nc <> invalid then return nc
            if m.stopFlag or m.top.stopReq then return invalid
        end if
        if c.IsException() then return invalid
        n = c.Send(buf, curIdx, remLen)
        if n > 0
            curIdx = curIdx + n
            remLen = remLen - n
            idle.Mark()
        else if c.eWouldBlock() or n = 0
            c.NotifyWritable(true)
            ProxyWait(30)
            c.NotifyWritable(false)
            if idle.TotalMilliseconds() >= 15000 then return invalid
        else
            return invalid
        end if
    end while
    m.sendFailed = false
    return invalid
end function

function SendStringAll(s as Object, text as String) as Boolean
    ba = CreateObject("roByteArray")
    ba.FromAsciiString(text)
    total = ba.Count()
    curIdx = 0
    t0 = CreateObject("roTimespan")
    t0.Mark()
    while curIdx < total and t0.TotalMilliseconds() < 4000
        if m.stopFlag or m.top.stopReq then return false
        if s.IsException() then return false
        n = s.Send(ba, curIdx, total - curIdx)
        if n > 0
            curIdx = curIdx + n
        else if s.eWouldBlock() or n = 0
            s.NotifyWritable(true)
            ProxyWait(25)
            s.NotifyWritable(false)
        else
            return false
        end if
    end while
    return (curIdx >= total)
end function

function ParseHttpUrl(u as String) as Dynamic
    if Left(LCase(u), 7) <> "http://" then return invalid
    rest = Mid(u, 8)
    sp = Instr(1, rest, "/")
    if sp > 0
        hostPort = Left(rest, sp - 1)
        path = Mid(rest, sp)
    else
        hostPort = rest
        path = "/"
    end if
    col = Instr(1, hostPort, ":")
    host = hostPort
    port = 80
    if col > 0
        host = Left(hostPort, col - 1)
        p = Int(Val(Mid(hostPort, col + 1)))
        if p > 0 then port = p
    end if
    if host = "" then return invalid
    return { host: host, port: port, hostHeader: hostPort, path: path }
end function

function IsDigitsOnly(s as String) as Boolean
    if s = "" then return false
    for i = 1 to Len(s)
        c = Asc(Mid(s, i, 1))
        if c < 48 or c > 57 then return false
    end for
    return true
end function

function ParseLong(s as String) as LongInteger
    res = 0&
    for i = 1 to Len(s)
        c = Asc(Mid(s, i, 1))
        if c >= 48 and c <= 57
            res = res * 10& + (c - 48)
        end if
    end for
    return res
end function

function LongToInt(x as LongInteger) as Integer
    return Int(Val(x.ToStr()))
end function

function LongToStr(x as LongInteger) as String
    return x.ToStr().Trim()
end function
