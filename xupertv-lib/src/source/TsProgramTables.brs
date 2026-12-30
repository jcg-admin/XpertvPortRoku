' Procesa PAT y PMT en el búfer de la tarea, sin administrar sockets.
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
    ' Con inventarios de tamaño distinto no hay asociación ordinal fiable.
    useVariantOrder = TsMetadataOrderMatches(audioEntries, m.varTokens)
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
                if r = 1000 and useVariantOrder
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
        buf[w]     = Int((crc \ 16777216&) and &hFF&)
        buf[w + 1] = Int((crc \ 65536&) and &hFF&)
        buf[w + 2] = Int((crc \ 256&) and &hFF&)
        buf[w + 3] = Int(crc and &hFF&)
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
        if (lblCode = "" or lblCode = "und") and useVariantOrder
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

function TsMetadataOrderMatches(entries as Object, tokens as Object) as Boolean
    if entries.Count() <> tokens.Count() then return false
    anchored = false
    aliases = {"es":"spa", "esp":"spa", "en":"eng", "fr":"fra", "fre":"fra", "de":"deu", "ger":"deu", "pt":"por", "ja":"jpn"}
    for i = 0 to entries.Count() - 1
        observed = LCase(SafeStr(entries[i].lang).Trim())
        declared = LCase(SafeStr(tokens[i]).Trim())
        if observed <> "" and observed <> "und"
            ' Sólo coincidencias de identidad, no rangos de preferencia.
            if aliases.DoesExist(observed) then observed = aliases[observed]
            if aliases.DoesExist(declared) then declared = aliases[declared]
            if observed <> declared then return false
            anchored = true
        end if
    end for
    return anchored
end function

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
        tIdx = Int((hi or b) - (hi and b))
        crcSh = (crc and mask24) * 256&
        tv = tbl[tIdx]
        crc = ((crcSh or tv) - (crcSh and tv)) and mask32
    end for
    return crc
end function
