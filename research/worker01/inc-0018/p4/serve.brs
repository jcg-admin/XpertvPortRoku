function StreamAndPatch(c as Object, upSock as Object, initBytes as Object, initLen as Integer, skipBytes as Integer) as Dynamic
    CHUNK = 65536
    workBuf = []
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

    ' Publicar la PMT procesada, incluso si es la primera y tiene cero
    ' o una pista. El inventario no acredita entrega por el socket.
    ' No emitir avisos repetidos por la misma lista.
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

function LongToInt(x as LongInteger) as Integer
    return Int(Val(x.ToStr()))
end function


function readable() as Boolean
    return true
end function

function noEvent() as Boolean
    return false
end function

function readChunk(buf as Object, offset as Integer, amount as Integer) as Integer
    n = m.sizes.Shift()
    for i = 0 to n - 1
        buf[offset+i] = m.bytes[m.cursor+i]
    end for
    m.cursor = m.cursor + n
    return n
end function

function writeObserved(buf as Object, offset as Integer, amount as Integer) as Integer
    m.calls = m.calls + 1
    tracks = []
    if m.topref.detectedTracksJson <> "" then tracks = ParseJson(m.topref.detectedTracksJson)
    accepted = amount
    if m.calls = m.failAt then accepted = -1
    if accepted > 0 then m.accepted = m.accepted + accepted
    print "@" + FormatJson({id:m.ids.Shift(),tracks:tracks,selected:m.topref.selectedAudioIdx,accepted:accepted,observed:m.topref.detectedTracksJson <> "",amount:amount})
    return accepted
end function


sub StreamCase(blocks as Object, ids as Object, target as Integer, failAt as Integer)
    m.crcTable = BuildMpeg2CrcTable()
    m.pmtPid = -1
    m.targetAudioIdx = target
    m.varTokens = []
    m.reportedPmt = false
    m.stopFlag = false
    m.top = {stopReq:false,selectedAudioIdx:-1,detectedTracksJson:""}
    m.listener = {isReadable:noEvent}
    allBytes = []
    sizes = []
    for each block in blocks
        sizes.Push(block.Count())
        for each value in block
            allBytes.Push(value)
        end for
    end for
    sizes.Push(0)
    c = {topref:m.top,ids:ids,send:writeObserved,isException:noEvent,eWouldBlock:noEvent,failAt:failAt,accepted:0,calls:0}
    up = {sizes:sizes,cursor:0,bytes:allBytes,isReadable:readable,receive:readChunk}
    result = StreamAndPatch(c,up,[],0,0)
    print "@" + FormatJson({id:"end",failAt:failAt,consumed:up.cursor,accepted:c.accepted,calls:c.calls,failed:m.sendFailed,remaining:c.ids.Count()})
end sub

sub Main()
    forward = []
    for each value in [71, 64, 17, 16, 0, 66, 240, 37, 0, 1, 193, 0, 0, 255, 1, 255, 0, 1, 252, 128, 20, 72, 18, 1, 6, 70, 70, 109, 112, 101, 103, 9, 83, 101, 114, 118, 105, 99, 101, 48, 49, 119, 124, 67, 202, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255]
        forward.Push(value)
    end for
    for each value in [71, 64, 0, 16, 0, 0, 176, 13, 0, 1, 193, 0, 0, 0, 1, 240, 0, 42, 177, 4, 178, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255]
        forward.Push(value)
    end for
    for each value in [71, 80, 0, 16, 0, 2, 176, 35, 0, 1, 193, 0, 0, 225, 1, 240, 0, 15, 225, 1, 240, 6, 10, 4, 115, 112, 97, 0, 15, 225, 7, 240, 6, 10, 4, 115, 112, 97, 0, 208, 0, 106, 55, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255]
        forward.Push(value)
    end for
    ServeCase(forward,"P4-successor",true,false)
    ServeCase(forward,"P4-failure",false,true)
    ServeCase(forward,"P4-eof",false,false)
end sub

function ValidProxyRequest(req as String) as Boolean
    if req = "" then return false
    parts = req.Split(Chr(10))[0].Trim().Split(" ")
    if parts.Count() <> 3 then return false
    if parts[0] <> "HEAD" and parts[0] <> "GET" then return false
    if parts[2] <> "HTTP/1.1" and parts[2] <> "HTTP/1.0" then return false
    return parts[1] = m.requestPath
end function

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

function listenerReady() as Boolean
    m.polls = m.polls + 1
    return m.polls = 3
end function
function acceptNext() as Object
    return m.nextClient
end function
function readHeaders(c as Object) as String
    return c.req
end function
function ReadClientHeaders(c as Object) as String
    return readHeaders(c)
end function
sub ignorePort(port as Dynamic)
end sub
sub ignoreFlag(flag as Boolean)
end sub
sub closeNext()
    m.closed = true
end sub
function partialSend(buf as Object, offset as Integer, amount as Integer) as Integer
    m.calls = m.calls + 1
    n = amount
    if m.calls = 1 then n = 188
    m.accepted = m.accepted + n
    return n
end function
sub ReplacementCase(block as Object, req as String, id as String)
    m.crcTable = BuildMpeg2CrcTable()
    m.pmtPid = -1
    m.targetAudioIdx = 0
    m.varTokens = []
    m.reportedPmt = false
    m.stopFlag = false
    m.top = {stopReq:false,selectedAudioIdx:-1,detectedTracksJson:""}
    m.requestPath = "/current"
    m.pendingRequest = ""
    m.mp = invalid
    nc = {req:req,closed:false,SetMessagePort:ignorePort,NotifyReadable:ignoreFlag,NotifyException:ignoreFlag,Close:closeNext}
    m.listener = {polls:0,IsReadable:listenerReady,Accept:acceptNext,nextClient:nc}
    c = {send:partialSend,isException:noEvent,eWouldBlock:noEvent,accepted:0,calls:0}
    up = {sizes:[block.Count(),0],cursor:0,bytes:block,isReadable:readable,receive:readChunk}
    result = StreamAndPatch(c,up,[],0,0)
    returned = result <> invalid
    print "@" + FormatJson({id:id,consumed:up.cursor,accepted:c.accepted,calls:c.calls,successor:returned,closed:nc.closed,sendFailed:m.sendFailed,pending:m.pendingRequest,inventory:m.top.detectedTracksJson <> ""})
end sub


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

function LongToStr(x as LongInteger) as String
    return x.ToStr().Trim()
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

function P4Connect(host as String, port as Integer) as Dynamic
    return m.upstream
end function
function ConnectUpstream(host as String, port as Integer) as Dynamic
    return P4Connect(host,port)
end function
function ReadUpstreamHeaders(s as Object) as Object
    return {statusCode:200,location:"",rawHeaders:"HTTP/1.1 200 OK",bodyBytes:[],bodyLen:0}
end function
function SendStringAll(s as Object, txt as String) as Boolean
    return true
end function
function SafeStr(v as Dynamic) as String
    if v = invalid then return ""
    return v.ToStr()
end function
sub CloseUpstream()
    m.closed = true
end sub
function P4Send(buf as Object, offset as Integer, amount as Integer) as Integer
    m.calls = m.calls + 1
    n = amount
    if m.calls = 1 then n = 188
    if m.calls = 2 and m.failSecond then return -1
    m.accepted = m.accepted + n
    return n
end function
sub ServeCase(block as Object, id as String, replaceClient as Boolean, failSecond as Boolean)
    m.crcTable = BuildMpeg2CrcTable()
    m.pmtPid = -1
    m.targetAudioIdx = 0
    m.varTokens = []
    m.reportedPmt = false
    m.stopFlag = false
    m.top = {stopReq:false,selectedAudioIdx:-1,detectedTracksJson:"",error:""}
    m.requestPath = "/current"
    m.pendingRequest = "GET /current HTTP/1.1"
    m.srcUrl = "http://example.invalid/body"
    m.headers = invalid
    m.mp = invalid
    nc = {req:"GET /current HTTP/1.1",closed:false,SetMessagePort:ignorePort,NotifyReadable:ignoreFlag,NotifyException:ignoreFlag,Close:closeNext}
    m.listener = {polls:0,IsReadable:noEvent,Accept:acceptNext,nextClient:nc}
    if replaceClient then m.listener.IsReadable = listenerReady
    c = {send:P4Send,isException:noEvent,eWouldBlock:noEvent,accepted:0,calls:0,failSecond:failSecond}
    m.upstream = {sizes:[block.Count(),0],cursor:0,bytes:block,isReadable:readable,receive:readChunk,Close:CloseUpstream,closed:false}
    result = ServeClient(c)
    print "@" + FormatJson({id:id,consumed:m.upstream.cursor,accepted:c.accepted,calls:c.calls,successor:result <> invalid,upstreamClosed:m.upstream.closed,sendFailed:m.sendFailed,error:m.top.error,inventory:m.top.detectedTracksJson <> ""})
end sub
