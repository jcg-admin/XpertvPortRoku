sub init()
    m.top.functionName = "Probe"
end sub
sub Probe()
    m.top.selectedIndex = -1
    urls = m.top.urls
    if urls = invalid or urls.Count() = 0
        m.top.okUrl = ""
        return
    end if
    headers = m.top.headers
    headerList = m.top.headerList
    clock = CreateObject("roTimespan")
    for i = 0 to urls.Count() - 1
        if clock.TotalMilliseconds() >= 6000 then exit for
        url = urls[i]
        h = headers
        if headerList <> invalid and i < headerList.Count() and headerList[i] <> invalid
            h = headerList[i]
        end if
        if TryHead(url, h, clock)
            m.top.selectedIndex = i
            m.top.okUrl = url
            return
        end if
    end for
    m.top.selectedIndex = 0
    m.top.okUrl = urls[0]
end sub
function TryHead(url as String, headers as Object, clock as Object) as Boolean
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
    if clock.TotalMilliseconds() >= 6000 then return false
    if not req.AsyncGetToString() then return false
    remaining = 6000 - clock.TotalMilliseconds()
    if remaining <= 0
        req.AsyncCancel()
        return false
    end if
    msg = wait(remaining, port)
    if msg = invalid or type(msg) <> "roUrlEvent"
        req.AsyncCancel()
        return false
    end if
    code = msg.GetResponseCode()
    return code >= 200 and code < 300
end function
