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
        end if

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
        else if eof
            if carry > firstSkip
                resSend = SendBytesNonBlocking(c, workBuf, firstSkip, carry - firstSkip)
                if resSend <> invalid then return resSend
            end if
            exit while
        else if carry > 0
            if m.listener.IsReadable()
                nc = PendingProxyClient()
                if nc <> invalid then return nc
            end if
            ProxyWait(15)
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

sub ScanAndPatchChunk(buf as Object, fullLen as Integer)
    p = 0
    pmtPid = m.pmtPid
    while p <= fullLen - 188
        if buf[p] = &h47
            b1 = buf[p + 1]
            if (b1 and &hC0) = &h40 and (buf[p + 3] and &hC0) = 0
                pid = ((b1 and &h1F) * 256) + buf[p + 2]
                if pid = 0
                    found = ParsePatPmtPid(buf, p)
                    if found > 0
                        m.pmtPid = found
                        pmtPid = found
                    end if
                else if pmtPid > 0 and pid = pmtPid
                    PatchPmtPacket(buf, p)
                end if
            end if
        end if
        p = p + 188
    end while
end sub

function ParsePatPmtPid(buf as Object, pktOff as Integer) as Integer
    afc = (buf[pktOff + 3] \ 16) and 3
    if afc = 0 or afc = 2 then return -1
    payOff = pktOff + 4
    if afc = 3
        afLen = buf[pktOff + 4]
        payOff = pktOff + 5 + afLen
    end if
    if payOff >= pktOff + 187 then return -1
    ptr = buf[payOff]
    secOff = payOff + 1 + ptr
    if secOff + 12 > pktOff + 188 then return -1
    if buf[secOff] <> 0 then return -1
    secLen = ((buf[secOff + 1] and &h0F) * 256) + buf[secOff + 2]
    secEnd = secOff + 3 + secLen - 4
    if secEnd + 4 > pktOff + 188 or secLen < 13 or (secLen - 9) mod 4 <> 0 then return -1
    if (buf[secOff + 1] and &hF0) <> &hB0 or (buf[secOff + 5] and 1) = 0 then return -1
    if ComputeMpeg2Crc32(buf, secOff, 3 + secLen) <> 0& then return -1
    curIdx = secOff + 8
    while curIdx + 4 <= secEnd
        prog = (buf[curIdx] * 256) + buf[curIdx + 1]
        ppid = ((buf[curIdx + 2] and &h1F) * 256) + buf[curIdx + 3]
        if prog <> 0 and ppid >= 16 and ppid < 8191 then return ppid
        curIdx = curIdx + 4
    end while
    return -1
end function

sub PatchPmtPacket(buf as Object, pktOff as Integer)
    afc = (buf[pktOff + 3] \ 16) and 3
    if afc = 0 or afc = 2 then return
    payOff = pktOff + 4
    if afc = 3
        afLen = buf[pktOff + 4]
        payOff = pktOff + 5 + afLen
    end if
    if payOff >= pktOff + 187 then return
    ptr = buf[payOff]
    secOff = payOff + 1 + ptr
    if secOff + 16 > pktOff + 188 then return
    if buf[secOff] <> 2 then return
    secLen = ((buf[secOff + 1] and &h0F) * 256) + buf[secOff + 2]
    secEnd = secOff + 3 + secLen
    if secEnd > pktOff + 188 or secLen < 13 then return
    if (buf[secOff + 1] and &hF0) <> &hB0 or (buf[secOff + 5] and 1) = 0 then return
    if ComputeMpeg2Crc32(buf, secOff, 3 + secLen) <> 0& then return
    for trailing = secEnd to pktOff + 187
        if buf[trailing] <> 255 then return
    end for
    pInfoLen = ((buf[secOff + 10] and &h0F) * 256) + buf[secOff + 11]
    esStart = secOff + 12 + pInfoLen
    esEnd = secEnd - 4
    if esStart >= esEnd then return
    if not ValidDescriptors(buf, secOff + 12, esStart) then return

    keepBytes = []
    audioEntries = []
    curIdx = esStart
    while curIdx + 5 <= esEnd
        stype = buf[curIdx]
        esPid = ((buf[curIdx + 1] and &h1F) * 256) + buf[curIdx + 2]
        esInfoLen = ((buf[curIdx + 3] and &h0F) * 256) + buf[curIdx + 4]
        entryLen = 5 + esInfoLen
        if curIdx + entryLen > esEnd then return
        if not ValidDescriptors(buf, curIdx + 5, curIdx + entryLen) then return

        entryBytes = []
        for i = 0 to entryLen - 1
            entryBytes.Push(buf[curIdx + i])
        end for

        if IsAudioEs(stype, buf, curIdx + 5, esInfoLen)
            lang = ExtractIso639Lang(buf, curIdx + 5, esInfoLen)
            audioEntries.Push({ pid: esPid, stype: stype, lang: lang, bytes: entryBytes })
        else
            for each b in entryBytes
                keepBytes.Push(b)
            end for
        end if
        curIdx = curIdx + entryLen
    end while

    if curIdx <> esEnd then return
    audioCount = audioEntries.Count()
    ' Un contexto nuevo con una sola pista conserva el comportamiento previo.
    if audioCount <= 1 and not m.reportedPmt then return
    pickIdx = -1
    if audioCount = 1 then pickIdx = 0
    if audioCount > 1
        pickIdx = 0
        if m.targetAudioIdx >= 0 and m.targetAudioIdx < audioEntries.Count()
            pickIdx = m.targetAudioIdx
        else
            bestRank = 999
            for i = 0 to audioEntries.Count() - 1
                r = ProxyAudioPenalty(audioEntries[i].lang)
                if r = 1000 and i < m.varTokens.Count()
                    rVar = ProxyAudioPenalty(m.varTokens[i])
                    if rVar < r then r = rVar
                end if
                if r <= 200 and r < bestRank
                    bestRank = r
                    pickIdx = i
                end if
            end for
        end if

        w = esStart
        for each b in keepBytes
            buf[w] = b
            w = w + 1
        end for
        for each b in audioEntries[pickIdx].bytes
            buf[w] = b
            w = w + 1
        end for

        newSecLen = (w - (secOff + 3)) + 4
        buf[secOff + 1] = (buf[secOff + 1] and &hF0) or ((newSecLen \ 256) and &h0F)
        buf[secOff + 2] = newSecLen and &hFF

        crc = ComputeMpeg2Crc32(buf, secOff, w - secOff)
        buf[w]     = LongToInt((crc \ 16777216&) and &hFF&)
        buf[w + 1] = LongToInt((crc \ 65536&) and &hFF&)
        buf[w + 2] = LongToInt((crc \ 256&) and &hFF&)
        buf[w + 3] = LongToInt(crc and &hFF&)
        for fill = w + 4 to pktOff + 187
            buf[fill] = &hFF
        end for
    end if

    ' Publicar el inventario de la PMT realmente procesada, incluso si
    ' disminuye a una pista. No emitir avisos repetidos por la misma lista.
    trackList = []
    for i = 0 to audioEntries.Count() - 1
        ae = audioEntries[i]
        lblCode = ae.lang
        if (lblCode = "" or lblCode = "und") and i < m.varTokens.Count()
            lblCode = LCase(m.varTokens[i])
        end if
        trackList.Push({ idx: i, pid: ae.pid, lang: lblCode })
    end for
    report = FormatJson(trackList)
    changed = (m.top.detectedTracksJson <> report or m.top.selectedAudioIdx <> pickIdx)
    if not m.reportedPmt or changed
        m.reportedPmt = true
        m.top.selectedAudioIdx = pickIdx
        m.top.detectedTracksJson = report
        print "[XuperTsProxy] PMT tracks="; audioCount; " pickedIdx="; pickIdx
    end if
end sub

function ValidDescriptors(buf as Object, cursor as Integer, limit as Integer) as Boolean
    while cursor + 2 <= limit
        size = buf[cursor + 1]
        if buf[cursor] = &h0A and (size < 4 or size mod 4 <> 0) then return false
        cursor = cursor + 2 + size
    end while
    return cursor = limit
end function

function IsAudioEs(stype as Integer, buf as Object, descOff as Integer, descLen as Integer) as Boolean
    if stype = &h03 or stype = &h04 or stype = &h0F or stype = &h11 or stype = &h81 or stype = &h87
        return true
    end if
    if stype = &h06
        p = descOff
        limit = descOff + descLen
        while p + 2 <= limit
            tag = buf[p]
            dlen = buf[p + 1]
            if tag = &h6A or tag = &h7A or tag = &h7B or tag = &h7C then return true
            p = p + 2 + dlen
        end while
    end if
    return false
end function

function ExtractIso639Lang(buf as Object, descOff as Integer, descLen as Integer) as String
    p = descOff
    limit = descOff + descLen
    while p + 2 <= limit
        tag = buf[p]
        dlen = buf[p + 1]
        if p + 2 + dlen > limit then exit while
        if tag = &h0A and dlen >= 3
            s = Chr(buf[p + 2]) + Chr(buf[p + 3]) + Chr(buf[p + 4])
            return LCase(s).Trim()
        end if
        p = p + 2 + dlen
    end while
    return ""
end function

function ProxyAudioPenalty(tok as String) as Integer
    t = LCase(tok).Trim()
    if t = "" or t = "und" then return 1000
    if Instr(1, t, "latino") > 0 or Instr(1, t, "latam") > 0 or Instr(1, t, "419") > 0 or Instr(1, t, "america") > 0 or t = "es-mx" or t = "es-la" or t = "es-419" then return 0
    if Instr(1, t, "castellano") > 0 or Instr(1, t, "espana") > 0 or Instr(1, t, "españa") > 0 or t = "es-es" then return 200
    if t = "es" or t = "spa" or t = "esp" or t = "esl" or Left(t, 3) = "es-" or Left(t, 3) = "spa" or Instr(1, t, "espa") > 0 or Instr(1, t, "spanish") > 0 or Instr(1, t, "espanol") > 0 then return 50
    if t = "en" or t = "eng" or Left(t, 3) = "en-" or Instr(1, t, "english") > 0 or Instr(1, t, "ingles") > 0 or Instr(1, t, "inglés") > 0 then return 800
    if t = "pt" or t = "por" or Left(t, 3) = "pt-" or Instr(1, t, "portug") > 0 or Instr(1, t, "brasil") > 0 or Instr(1, t, "brazil") > 0 then return 3000
    return 1000
end function

function ParseAudioInfoTokens(audioInfo as String) as Object
    out = []
    a = SafeStr(audioInfo).Trim()
    if a = "" then return out
    norm = a.Replace("/", ",").Replace("|", ",").Replace(";", ",")
    for each tk in norm.Split(",")
        tr = tk.Trim()
        if tr <> "" then out.Push(tr)
    end for
    return out
end function

function BuildMpeg2CrcTable() as Object
    tbl = []
    poly = 79764919&        ' 0x04C11DB7
    bit31 = 2147483648&     ' 0x80000000
    mask31 = 2147483647&    ' 0x7FFFFFFF
    mask32 = 4294967295&    ' 0xFFFFFFFF
    for i = 0 to 255
        c = (0& + i) * 16777216&
        for b = 0 to 7
            sh = (c and mask31) * 2&
            if (c and bit31) <> 0&
                c = (sh or poly) - (sh and poly)
            else
                c = sh
            end if
        end for
        tbl.Push(c and mask32)
    end for
    return tbl
end function

function ComputeMpeg2Crc32(buf as Object, off as Integer, length as Integer) as LongInteger
    crc = 4294967295&       ' 0xFFFFFFFF
    mask24 = 16777215&      ' 0x00FFFFFF
    mask32 = 4294967295&    ' 0xFFFFFFFF
    tbl = m.crcTable
    for i = 0 to length - 1
        b = 0& + (buf[off + i] and 255)
        hi = (crc \ 16777216&) and 255&
        tIdx = LongToInt((hi or b) - (hi and b))
        crcSh = (crc and mask24) * 256&
        tv = tbl[tIdx]
        crc = ((crcSh or tv) - (crcSh and tv)) and mask32
    end for
    return crc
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
