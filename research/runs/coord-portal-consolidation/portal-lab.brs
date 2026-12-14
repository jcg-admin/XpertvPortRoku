function Api_PortalHosts() as Object
    k = v4a21()
    if k <> invalid and k.hosts <> invalid and k.hosts.Count() > 0
        return k.hosts
    end if
    return [
        "edastu.udigkkrc.com",
        "brkhzs.udigkkrc.com",
        "mptec.dhkrxuzcy.com",
        "ftmrmy.jdfey0cd.com",
        "fuxok.nguvmqhpk.com",
        "eajmnp.hcgv1dt8.com",
        "hinumz.a878kkoyc.com",
        "krdwvd.swcaw7qx.com",
        "osuhk.m3x8o50te.com",
        "oogoy.f30c96w8.com"
    ]
end function

function Api_HostFromUrl(u as String) as String
    s = SafeStr(u).Replace("https://", "").Replace("http://", "")
    sp = Instr(1, s, "/")
    if sp > 0 then s = Left(s, sp - 1)
    return s.Trim()
end function

function Api_BasePathOf(baseUrl as String) as String
    s = SafeStr(baseUrl).Replace("https://", "").Replace("http://", "")
    sp = Instr(1, s, "/")
    if sp > 0 then return Mid(s, sp)
    return "/api/portalCore"
end function

function Api_BuildPortalUrls(op as String, k as Object) as Object
    urls = []
    if k = invalid or k.ops = invalid then return urls
    entry = k.ops[op]
    if entry = invalid then return urls
    basePath = Api_BasePathOf(SafeStr(k.base))
    paths = [SafeStr(entry.path)]
    if op = "slbInfo" and SafeStr(entry.path) <> "/v14/getSlbInfo"
        paths.Push("/v14/getSlbInfo")
    else if op = "vodRows" and SafeStr(entry.path) <> "/getNextColumns"
        paths.Push("/getNextColumns")
    end if
    hostPool = Api_PortalHosts()
    validSet = {}
    for each h in hostPool
        validSet[h] = true
    end for
    orderedHosts = []
    seenHost = {}
    pref = Api_PreferredPortalHost()
    if pref <> "" and validSet[pref] = true
        orderedHosts.Push(pref)
        seenHost[pref] = true
    end if
    baseHost = Api_HostFromUrl(SafeStr(k.base))
    if baseHost <> "" and seenHost[baseHost] = invalid
        orderedHosts.Push(baseHost)
        seenHost[baseHost] = true
    end if
    for each h in hostPool
        if seenHost[h] = invalid
            orderedHosts.Push(h)
            seenHost[h] = true
        end if
    end for
    for each opPath in paths
        for each h in orderedHosts
            urls.Push("https://" + h + basePath + opPath)
        end for
    end for
    if orderedHosts.Count() > 0
        urls.Push("http://" + orderedHosts[0] + basePath + paths[0])
    end if
    return urls
end function

function Api_ParseOp(rawResp as String, status = invalid as Dynamic) as Dynamic
    outer = ParseJSON(rawResp)
    if outer = invalid then return invalid
    rc = SafeStr(outer.returnCode)
    if rc <> "0"
        if v4a37(rc)
            sc = m.top.getScene()
            if sc <> invalid
                if status <> invalid then status.renewing = true
                sc.sessionStale = true
            end if
        end if
        return invalid
    end if
    if Type(outer.data) = "String" and outer.data <> ""
        k = v4a21()
        if k = invalid then return invalid
        plain = v4a05(outer.data, k.key)
        if plain = "" then return invalid
        return ParseJSON(plain)
    end if
    return outer.data
end function

function Api_LicenseGone(err as Dynamic) as Boolean
    return false
end function

function IsValidStr(s as Dynamic) as Boolean
    return s <> invalid and Type(s) = "String" and s <> ""
end function

function SafeStr(val as Dynamic) as String
    if val = invalid then return ""
    return val.ToStr()
end function

function v4a26() as Boolean
    s = v4a25()
    if not IsValidStr(SafeStr(s.userId)) then return false
    return SafeStr(s.kv) = v4a21_activeKv()
end function

sub XuperTask()
    cand = []
    if m.top.urls <> invalid and m.top.urls.Count() > 0
        for each u in m.top.urls
            if u <> invalid and Type(u) = "String" and u <> "" then cand.Push(u)
        end for
    end if
    if cand.Count() = 0 and m.top.url <> invalid and m.top.url <> ""
        cand.Push(m.top.url)
    end if
    if cand.Count() = 0
        m.top.error = "sin_url"
        return
    end if

    headers = m.top.headers
    body = m.top.body
    maxTry = cand.Count()
    if maxTry > 6 then maxTry = 6
    timeoutMs = 20000
    if maxTry > 1 then timeoutMs = 11000
    lastErr = "sin_respuesta"

    for i = 0 to maxTry - 1
        targetUrl = cand[i]
        req = MockTransfer()
        req.SetUrl(targetUrl)
        if headers <> invalid
            for each k in headers
                req.AddHeader(k, headers[k])
            end for
        end if
        req.EnableEncodings(true)
        req.SetCertificatesFile("common:/certs/ca-bundle.crt")
        req.InitClientCertificates()
        port = MockPort()
        req.SetMessagePort(port)
        if not req.AsyncPostFromString(body)
            lastErr = "async_fallo"
        else
            msg = MockWait(timeoutMs, port)
            if msg = invalid
                req.AsyncCancel()
                lastErr = "timeout_" + Int(timeoutMs / 1000).ToStr() + "s"
            else if MockEventType(msg) <> "roUrlEvent"
                lastErr = "evento_inesperado"
            else
                code = msg.GetResponseCode()
                if code = 200
                    resp = msg.GetString()
                    if resp <> invalid and Left(resp.Trim(), 1) = "{"
                        if i > 0 then XuperSaveHost(targetUrl)
                        m.top.rawResp = resp
                        return
                    end if
                    lastErr = "respuesta_no_json"
                else
                    lastErr = "http_" + code.ToStr()
                end if
            end if
        end if
    end for

    m.top.error = lastErr
end sub

' Los dobles nunca abren sockets ni envían solicitudes externas.
function v4a21() as Dynamic
    return m.kit
end function
function Api_PreferredPortalHost() as String
    return m.preferred
end function
function v4a05(value as String, key as String) as String
    return m.decoded
end function
function v4a37(code as String) as Boolean
    return m.renewAllowed
end function
function v4a25() as Object
    return m.session
end function
function v4a21_activeKv() as String
    return m.kv
end function
function MockScene()
    return m.scene
end function
sub Report(id as String, passed as Boolean)
    print "NETCASE|" + id + "|" + passed.ToStr()
end sub
function NoOperation(value as Dynamic)
    return invalid
end function
function NoArgument()
    return invalid
end function
function MockHeader(key as Dynamic, value as Dynamic)
    return invalid
end function
function MockSetUrl(value as String)
    m.state.urls.Push(value)
    return true
end function
function MockPost(body as Dynamic)
    return m.state.responses[m.index].post
end function
function MockCancel()
    m.state.cancels = m.state.cancels + 1
    return true
end function
function MockCode()
    return m.code
end function
function MockBody()
    return m.body
end function
function MockTransfer()
    i = m.sim.requests
    m.sim.requests = i + 1
    return {state:m.sim, index:i, SetUrl:MockSetUrl, AddHeader:MockHeader, EnableEncodings:NoOperation, SetCertificatesFile:NoOperation, InitClientCertificates:NoArgument, SetMessagePort:NoOperation, AsyncPostFromString:MockPost, AsyncCancel:MockCancel}
end function
function MockPort()
    return {}
end function
function MockWait(ms, port)
    m.sim.waits.Push(ms)
    row = m.sim.responses[m.sim.requests - 1]
    if row.timeout then return invalid
    return {kind:row.kind, code:row.code, body:row.body, GetResponseCode:MockCode, GetString:MockBody}
end function
function MockEventType(row)
    return row.kind
end function
sub XuperSaveHost(url as String)
    m.sim.saved.Push(Api_HostFromUrl(url))
end sub
function Reply(code as Integer, body as String)
    return {post:true, timeout:false, kind:"roUrlEvent", code:code, body:body}
end function
function TimeoutReply()
    return {post:true, timeout:true, kind:"", code:0, body:""}
end function
sub StartMock(urls as Object, replies as Object)
    m.sim = {requests:0, urls:[], waits:[], cancels:0, saved:[], responses:replies}
    m.top = {urls:urls, url:"", headers:{}, body:"synthetic", rawResp:"", error:"", getScene:MockScene, scene:{sessionStale:false}}
end sub
sub Main()
    m.kit = invalid
    m.preferred = ""
    list = Api_PortalHosts()
    Report("NET08-01", list.Count() = 10 and list[9] = "oogoy.f30c96w8.com")
    m.kit = {base:"https://base.invalid/api", hosts:["a.invalid","b.invalid","a.invalid"], ops:{columns:{path:"/columns"}, slbInfo:{path:"/synthetic"}, vodRows:{path:"/rows"}}, key:"synthetic"}
    Report("NET08-02", Api_PortalHosts().Count() = 3)
    m.preferred = "b.invalid"
    list = Api_BuildPortalUrls("columns",m.kit)
    Report("NET08-03", list.Count() = 4 and list[0] = "https://b.invalid/api/columns" and list[1] = "https://base.invalid/api/columns" and list[2] = "https://a.invalid/api/columns" and list[3] = "http://b.invalid/api/columns")
    m.preferred = "retired.invalid"
    list = Api_BuildPortalUrls("columns",m.kit)
    Report("NET08-04", list[0] = "https://base.invalid/api/columns" and list.Count() = 4)
    list = Api_BuildPortalUrls("slbInfo",m.kit)
    Report("NET08-05", list.Count() = 7 and list[3] = "https://base.invalid/api/v14/getSlbInfo")
    list = Api_BuildPortalUrls("vodRows",m.kit)
    Report("NET08-06", list.Count() = 7 and list[3] = "https://base.invalid/api/getNextColumns")
    Report("NET08-07", Api_BuildPortalUrls("unknown",m.kit).Count() = 0 and Api_BuildPortalUrls("columns",invalid).Count() = 0)
    m.kit = {hosts:["a.invalid"], base:"https://a.invalid", ops:{columns:{path:"/columns"}}, key:"synthetic"}
    list = Api_BuildPortalUrls("columns",m.kit)
    Report("NET08-08", list.Count() = 2 and list[0] = "https://a.invalid/api/portalCore/columns" and list[1] = "http://a.invalid/api/portalCore/columns")
    m.kv = "2"
    m.session = {userId:"synthetic", kv:"2"}
    Report("NET08-09", v4a26())
    m.session.kv = "1"
    Report("NET08-10", not v4a26())
    m.session = {kv:"2"}
    Report("NET08-11", not v4a26())
    m.renewAllowed = false
    m.decoded = ""
    StartMock(["https://a.invalid/1"], [Reply(200, "{broken")])
    XuperTask()
    Report("NET08-12", m.sim.requests = 1 and m.sim.waits[0] = 20000 and m.top.rawResp = "{broken" and Api_ParseOp(m.top.rawResp) = invalid)
    StartMock(["https://a.invalid/1","https://b.invalid/1","https://c.invalid/1"], [Reply(503,""),Reply(200,"{broken"),Reply(200,"{}")])
    XuperTask()
    Report("NET08-13", m.sim.requests = 2 and m.sim.saved.Count() = 1 and m.sim.saved[0] = "b.invalid" and Api_ParseOp(m.top.rawResp) = invalid)
    StartMock(["https://a.invalid/1","https://b.invalid/1","https://c.invalid/1","https://d.invalid/1","https://e.invalid/1","https://f.invalid/1","http://a.invalid/1"], [TimeoutReply(),TimeoutReply(),TimeoutReply(),TimeoutReply(),TimeoutReply(),TimeoutReply(),Reply(200,"{}")])
    XuperTask()
    Report("NET08-14", m.sim.requests = 6 and m.sim.waits.Count() = 6 and m.sim.waits[0] = 11000 and m.sim.waits[5] = 11000 and m.sim.cancels = 6 and m.top.error = "timeout_11s")
    StartMock(["https://a.invalid/1","https://b.invalid/1"], [Reply(200,"not-json"),Reply(200,"{"+Chr(34)+"returnCode"+Chr(34)+":"+Chr(34)+"0"+Chr(34)+","+Chr(34)+"data"+Chr(34)+":{}}")])
    XuperTask()
    Report("NET08-15", m.sim.requests = 2 and m.sim.saved[0] = "b.invalid" and Api_ParseOp(m.top.rawResp) <> invalid)
    StartMock([],[])
    XuperTask()
    Report("NET08-16", m.sim.requests = 0 and m.top.error = "sin_url")
    StartMock(["https://a.invalid/1"], [Reply(403,"{}")])
    XuperTask()
    Report("NET08-17", m.sim.requests = 1 and m.top.error = "http_403")
    raw = "{"+Chr(34)+"returnCode"+Chr(34)+":"+Chr(34)+"synthetic-error"+Chr(34)+"}"
    m.renewAllowed = true
    status = {}
    Report("NET08-18", Api_ParseOp(raw,status) = invalid and status.renewing = true and m.top.scene.sessionStale = true)
    m.top.scene.sessionStale = false
    m.renewAllowed = false
    status = {}
    Report("NET08-19", Api_ParseOp(raw,status) = invalid and status.renewing = invalid and not m.top.scene.sessionStale)
    raw = "{"+Chr(34)+"returnCode"+Chr(34)+":"+Chr(34)+"0"+Chr(34)+","+Chr(34)+"data"+Chr(34)+":"+Chr(34)+"synthetic"+Chr(34)+"}"
    m.decoded = ""
    Report("NET08-20", Api_ParseOp(raw) = invalid)
    m.decoded = "{}"
    Report("NET08-21", Api_ParseOp(raw) <> invalid)
    Report("NET08-22", not Api_LicenseGone("synthetic"))
end sub
