sub init()
    m.top.functionName = "Probe"
end sub
sub Probe()
    m.top.selectedIndex = -1
    m.top.sourceOutcome = ""
    m.top.observedFormat = ""
    urls = m.top.urls
    if urls = invalid or urls.Count() = 0
        m.top.okUrl = ""
        return
    end if
    headers = m.top.headers
    headerList = m.top.headerList
    m.probeBudgetMs = m.top.budgetMs
    if m.probeBudgetMs = invalid or m.probeBudgetMs > 6000 then m.probeBudgetMs = 6000
    clock = CreateObject("roTimespan")
    fallback = -1
    for i = 0 to urls.Count() - 1
        if clock.TotalMilliseconds() >= m.probeBudgetMs
            if fallback < 0 then fallback = i
            exit for
        end if
        url = urls[i]
        h = headers
        if headerList <> invalid and i < headerList.Count() and headerList[i] <> invalid
            h = headerList[i]
        end if
        m.attemptObservedFormat = ""
        outcome = TryHead(url, h, clock)
        if outcome = "accepted"
            m.top.selectedIndex = i
            m.top.observedFormat = m.attemptObservedFormat
            m.top.okUrl = url
            return
        end if
        if outcome = "access_denied"
            m.top.sourceOutcome = outcome
            m.top.okUrl = ""
            return
        end if
        if outcome = "inconclusive" and fallback < 0 then fallback = i
    end for
    if fallback < 0
        m.top.sourceOutcome = "non_media"
        m.top.okUrl = ""
        return
    end if
    m.top.selectedIndex = fallback
    m.top.okUrl = urls[fallback]
end sub
function TryHead(url as String, headers as Object, clock as Object) as String
    budget = m.probeBudgetMs
    if budget = invalid then budget = 6000
    req = CreateObject("roUrlTransfer")
    req.SetUrl(url)
    if headers <> invalid
        for each k in headers
            req.AddHeader(k, headers[k])
        end for
    end if
    req.AddHeader("Range", "bytes=0-0")
    req.SetCertificatesFile("common:/certs/ca-bundle.crt")
    req.InitClientCertificates()
    port = CreateObject("roMessagePort")
    req.SetMessagePort(port)
    if clock.TotalMilliseconds() >= budget then return "inconclusive"
    if not req.AsyncGetToString() then return "inconclusive"
    remaining = budget - clock.TotalMilliseconds()
    if remaining <= 0
        req.AsyncCancel()
        return "inconclusive"
    end if
    msg = wait(remaining, port)
    if msg = invalid or type(msg) <> "roUrlEvent"
        req.AsyncCancel()
        return "inconclusive"
    end if
    code = msg.GetResponseCode()
    if code < 200 or code >= 300
        LogVodCdnResponse(code, "unknown")
        if code = 401 or code = 403 then return "access_denied"
        return "inconclusive"
    end if
    if code = 204 or code = 205
        LogVodCdnResponse(code, "unknown")
        return "non_media"
    end if
    responseHeaders = msg.GetResponseHeadersArray()
    if code = 200 and VodHasExplicitZeroLength(responseHeaders)
        LogVodCdnResponse(code, "unknown")
        return "non_media"
    end if
    mediaType = VodReadConsistentMime(responseHeaders)
    isHtml = mediaType = "text/html" or mediaType = "application/xhtml+xml"
    isJson = mediaType = "application/json" or (Left(mediaType, 12) = "application/" and Right(mediaType, 5) = "+json")
    if isHtml or isJson
        LogVodCdnResponse(code, "non_media")
        return "non_media"
    end if
    ' Una respuesta afirmativa fuera de plazo no aporta evidencia de formato.
    if clock.TotalMilliseconds() >= budget
        LogVodCdnResponse(code, "unknown")
        return "inconclusive"
    end if
    m.attemptObservedFormat = VodFormatForContentType(mediaType)
    mimeClass = "unknown"
    if m.attemptObservedFormat <> "" then mimeClass = m.attemptObservedFormat
    LogVodCdnResponse(code, mimeClass)
    return "accepted"
end function

function VodHasExplicitZeroLength(responseHeaders as Dynamic) as Boolean
    if Type(responseHeaders) <> "roArray" then return false
    empty = false
    for each header in responseHeaders
        if Type(header) <> "roAssociativeArray" or header.Count() <> 1 then return false
        for each key in header
            name = LCase(key)
            ' La codificación de transferencia impide usar Content-Length como prueba.
            if name = "transfer-encoding" then return false
            if name = "content-length"
                value = header[key]
                if Type(value) <> "String" and Type(value) <> "roString" then return false
                text = value.Trim()
                if Len(text) = 0 then return false
                for i = 1 to Len(text)
                    if Mid(text, i, 1) <> "0" then return false
                end for
                empty = true
            end if
        end for
    end for
    return empty
end function

function VodReadConsistentMime(responseHeaders as Dynamic) as String
    if Type(responseHeaders) <> "roArray" then return ""
    agreed = ""
    for each header in responseHeaders
        if Type(header) <> "roAssociativeArray" or header.Count() <> 1 then return ""
        for each key in header
            if LCase(key) = "content-type"
                value = header[key]
                if Type(value) <> "String" and Type(value) <> "roString" then return ""
                ' No se puede distinguir el tipo cuando el campo junta varios valores.
                if Instr(1, value, ",") > 0 then return ""
                semicolon = Instr(1, value, ";")
                if semicolon > 0 then value = Left(value, semicolon - 1)
                mediaType = LCase(value.Trim())
                if mediaType = "" or (agreed <> "" and mediaType <> agreed) then return ""
                agreed = mediaType
            end if
        end for
    end for
    return agreed
end function

sub LogVodCdnResponse(statusCode as Integer, mimeClass as String)
    if statusCode < 100 or statusCode > 599 then return
    print "XPR_VOD_TRACE " + FormatJson({stage:"cdn", http_status:statusCode, mime:mimeClass})
end sub

function VodFormatForContentType(mediaType as String) as String
    if mediaType = "video/mp4" then return "mp4"
    if mediaType = "application/vnd.apple.mpegurl" or mediaType = "application/x-mpegurl" then return "hls"
    if mediaType = "application/dash+xml" then return "dash"
    if mediaType = "video/mp2t" then return "ts"
    if mediaType = "video/x-matroska" then return "mkv"
    return ""
end function
