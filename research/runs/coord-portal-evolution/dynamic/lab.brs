function AsInt(v as Dynamic) as Integer
    if v = invalid then return 0
    if Type(v) = "String" or Type(v) = "roString" then return Int(Val(v))
    return Int(v)
end function

function JsonEsc(s as String) as String
    bs = Chr(92)
    out = s.Replace(bs, bs + bs)
    out = out.Replace(Chr(34), bs + Chr(34))
    out = out.Replace(Chr(13), " ")
    out = out.Replace(Chr(10), " ")
    out = out.Replace(Chr(9), " ")
    return out
end function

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

function Api_OpTask(op as String, args as Object) as Dynamic
    k = v4a21()
    if k = invalid then return invalid
    body = v4a32(op, args)
    if body = "" then return invalid
    urls = Api_BuildPortalUrls(op, k)
    if urls.Count() = 0 then return invalid
    t = MockNode("XuperTask")
    t.url     = urls[0]
    t.urls    = urls
    t.headers = Api_PortalHeaders(k)
    t.body    = body
    return t
end function

function v4a32(op as String, args as Object) as String
    k = v4a21()
    if k = invalid then return q9([],53)
    entry = k.ops[op]
    if entry = invalid then return q9([],70)
    payload = v4a28(entry.tpl, v4a31(args))
    if op = "itemData" and args <> invalid and args.itemType <> invalid
        itType = JsonEsc(SafeStr(args.itemType))
        if itType <> ""
            payload = payload.Replace(Chr(34) + "type" + Chr(34) + ":" + Chr(34) + "0" + Chr(34), Chr(34) + "type" + Chr(34) + ":" + Chr(34) + itType + Chr(34))
        end if
    end if
    return v4a04(payload, k.key)
end function

function v4a26() as Boolean
    s = v4a25()
    if not IsValidStr(SafeStr(s.userId)) then return false
    return SafeStr(s.kv) = v4a21_activeKv()
end function

function v4a21_activeKv() as String
    k = v4a21()
    if k <> invalid and IsValidStr(SafeStr(k.kv)) then return SafeStr(k.kv)
    return "49920"
end function

sub v4a21_resetCache()
    m.kitCache = invalid
    m.kitCacheGen = ""
end sub

function v4a21_readRawActive() as String
    pkgRaw = SafeStr(MockRead(v4a19())).Trim()
    pkgKit = v4a21_parseHex(pkgRaw)
    pkgVer = 0
    if pkgKit <> invalid and pkgKit.kitVersion <> invalid then pkgVer = AsInt(pkgKit.kitVersion)
    p = v4a19_otaPref("ota_path")
    if p <> ""
        otaRaw = SafeStr(MockRead(p)).Trim()
        if otaRaw <> ""
            otaKit = v4a21_parseHex(otaRaw)
            if otaKit <> invalid and AsInt(otaKit.kitVersion) >= pkgVer
                return otaRaw
            end if
        end if
    end if
    return pkgRaw
end function

function v4a21_saveOta(rawHex as String) as Object
    s = SafeStr(rawHex).Trim()
    otaKit = v4a21_parseHex(s)
    if otaKit = invalid then return { ok: false, updated: false, kit: invalid }
    pkgKit = v4a21_parseHex(SafeStr(MockRead(v4a19())))
    pkgVer = 0
    if pkgKit <> invalid and pkgKit.kitVersion <> invalid then pkgVer = AsInt(pkgKit.kitVersion)
    if AsInt(otaKit.kitVersion) < pkgVer
        return { ok: false, updated: false, kit: invalid }
    end if
    curRaw = v4a21_readRawActive()
    isChanged = (curRaw <> s)
    savedPath = ""
    for each p in v4a19_otaPaths()
        if MockWrite(p, s)
            chk = SafeStr(MockRead(p)).Trim()
            if chk = s
                savedPath = p
                exit for
            end if
        end if
    end for
    if savedPath = "" then return { ok: false, updated: false, kit: invalid }
    v4a19_setOtaPref(savedPath, MockSeconds().ToStr())
    m.kitCache = invalid
    m.kitCacheGen = ""
    return { ok: true, updated: isChanged, kit: otaKit }
end function

function ActualKit() as Dynamic
    curGen = v4a19_otaPref("ota_gen")
    if m.kitCache <> invalid and SafeStr(m.kitCacheGen) = curGen then return m.kitCache
    pkgKit = v4a21_parseHex(SafeStr(MockRead(v4a19())))
    pkgVer = 0
    if pkgKit <> invalid and pkgKit.kitVersion <> invalid then pkgVer = AsInt(pkgKit.kitVersion)
    p = v4a19_otaPref("ota_path")
    if p <> ""
        otaRaw = SafeStr(MockRead(p)).Trim()
        if otaRaw <> ""
            otaKit = v4a21_parseHex(otaRaw)
            if otaKit <> invalid and AsInt(otaKit.kitVersion) >= pkgVer
                otaKit._source = "ota"
                m.kitCache = otaKit
                m.kitCacheGen = curGen
                return otaKit
            end if
        end if
        ' Si estaba guardado un cachefs/tmp de una versión vieja menor a pkgVer, limpiarlo
        if pkgKit <> invalid then v4a19_setOtaPref("", "")
    end if
    if pkgKit = invalid then return invalid
    pkgKit._source = "pkg"
    m.kitCache = pkgKit
    m.kitCacheGen = curGen
    return pkgKit
end function

sub OnSessionStale(event as Object)
    if event.GetData() <> true then return
    m.top.sessionStale = false
    CheckOtaKit(true)
    if m.renewing = true then return
    if not v4a26() then return
    RegisterAccount()
end sub

sub RegisterAccount()
    m.renewing = true
    v4a27()
    m.fp = v4a34()
    t = Api_OpTask("snToken", m.fp)
    if t = invalid
        RenewFailed("sin plantilla de alta")
        return
    end if
    if m.regTask <> invalid then m.regTask.control = "STOP"
    m.regTask = t
    m.regTask.ObserveField("rawResp", "OnRenewSnToken")
    m.regTask.ObserveField("error",   "OnRenewError")
    m.regTask.control = "RUN"
end sub

sub OnRenewSnToken(event as Object)
    data = Api_ParseOp(event.GetData())
    if data = invalid or not IsValidStr(data.snToken)
        RenewFailed("snToken sin token")
        return
    end if
    if IsValidStr(data.sn)
        m.newSn = data.sn
    else
        k = v4a21()
        m.newSn = v4a16(data.snToken + SafeStr(k.snSecret))
    end if
    m.newSnToken = data.snToken
    t = Api_OpTask("active", { snToken: m.newSnToken, sn: m.newSn })
    if t = invalid
        RenewFailed("sin plantilla de activacion")
        return
    end if
    if m.actTask <> invalid then m.actTask.control = "STOP"
    m.actTask = t
    m.actTask.ObserveField("rawResp", "OnRenewActive")
    m.actTask.ObserveField("error",   "OnRenewError")
    m.actTask.control = "RUN"
end sub

sub OnRenewActive(event as Object)
    data = Api_ParseOp(event.GetData())
    if data = invalid or not IsValidStr(data.userId)
        RenewFailed("active sin userId")
        return
    end if
    portalCode = "masnew"
    if data.portalCodeList <> invalid and data.portalCodeList.Count() > 0
        portalCode = data.portalCodeList[0].portalCode
    else if IsValidStr(data.portalCode)
        portalCode = data.portalCode
    end if
    id = v4a27()
    v4a23({
        sn:         m.newSn,
        snToken:    m.newSnToken,
        drmId:      id.drmId,
        reserve1:   id.reserve1,
        userId:     data.userId,
        userToken:  SafeStr(data.userToken),
        portalCode: portalCode,
        kv:         v4a21_activeKv()
    })
    m.renewing = false
    if m.retryTimer <> invalid then m.retryTimer.control = "stop"
    m.authDone = true
    m.homeScreen.sessionRenewed = m.enteredHome
    if m.enteredHome
        ShowHome()
    else
        m.setupScreen.busy = false
        TryEnterHome()
    end if
end sub

sub OnRenewError(event as Object)
    RenewFailed(SafeStr(event.GetData()))
end sub

sub OnRetryTick(event as Object)
    if v4a26() then return
    m.setupScreen.status = "Conectando con XuperTV..."
    RegisterAccount()
end sub

sub TryEnterHome()
    if m.introDone and m.authDone and not m.enteredHome
        m.enteredHome = true
        ShowHome()
    end if
end sub

sub RenewFailed(why as String)
    m.renewing = false
    CheckOtaKit(true)
    if v4a26() then return
    if m.retryDelay = invalid or m.retryDelay < 5
        m.retryDelay = 5
    else
        m.retryDelay = m.retryDelay * 2
        if m.retryDelay > 60 then m.retryDelay = 60
    end if
    m.setupScreen.status = "Sin conexion. Reintentando en " + m.retryDelay.ToStr() + " s..."
    if m.retryTimer = invalid
        m.retryTimer = MockNode("Timer")
        m.retryTimer.repeat = false
        m.retryTimer.ObserveField("fire", "OnRetryTick")
    end if
    m.retryTimer.control = "stop"
    m.retryTimer.duration = m.retryDelay
    m.retryTimer.control = "start"
end sub

sub CheckOtaKit(forceRenew as Boolean)
    nowSec = MockSeconds()
    if m.otaChecking = true then return
    if m.lastOtaAt <> invalid and m.lastOtaAt > 0 and (nowSec - m.lastOtaAt) < 60 then return
    m.lastOtaAt = nowSec
    m.otaChecking = true
    t = MockNode("OtaKitTask")
    t.forceRenew = forceRenew
    t.ObserveField("done", "OnOtaDone")
    m.otaTask = t
    t.control = "RUN"
end sub

sub OnOtaDone(event as Object)
    m.otaChecking = false
    t = m.otaTask
    if t = invalid then return
    st = SafeStr(t.status)
    updated = (t.kitUpdated = true)
    needsRenew = (t.needsRenew = true)
    rBuild = AsInt(t.remoteBuild)
    lBuild = AsInt("1")
    print "[XuperOTA] status="; st; " updated="; updated; " needsRenew="; needsRenew; " kitVer="; t.kitVer; " remoteBuild="; rBuild
    v4a21_resetCache()
    msg = "estado OTA desconocido"
    if updated
        Api_ClearPreferredPortalHost()
        msg = "actualizado v" + AsInt(t.kitVer).ToStr()
    else if st = "ok_al_dia"
        msg = "al dia"
    else if st = "kit_invalido"
        msg = "kit rechazado"
    else if st = "error_red"
        msg = "sin red"
    end if
    if rBuild > lBuild
        msg = msg + " · ZIP v" + rBuild.ToStr() + " disponible en GitHub"
    end if
    m.top.otaInfo = msg
    if updated and (needsRenew or not v4a26()) and not m.renewing
        RegisterAccount()
    end if
end sub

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

sub RunOtaCheck()
    defaultOtaUrl = "https://raw.githubusercontent.com/hgarpersonal-ops/XpertvPortRoku/main/XuperTV%20Roku%20vmanguangua%20fixed/rsc/4d91.dat"
    defaultManUrl = "https://raw.githubusercontent.com/hgarpersonal-ops/XpertvPortRoku/main/XuperTV%20Roku%20vmanguangua%20fixed/manifest"

    curKit = v4a21()
    otaUrl = defaultOtaUrl
    manUrl = defaultManUrl
    curKv  = v4a21_activeKv()
    curKitVer = 0
    if curKit <> invalid
        if IsValidStr(SafeStr(curKit.otaUrl)) then otaUrl = SafeStr(curKit.otaUrl).Trim()
        if IsValidStr(SafeStr(curKit.manifestUrl)) then manUrl = SafeStr(curKit.manifestUrl).Trim()
        curKitVer = AsInt(curKit.kitVersion)
    end if

    ts = MockSeconds().ToStr()
    sep = "?"
    if Instr(1, otaUrl, "?") > 0 then sep = "&"
    rawHex = FetchOtaText(otaUrl + sep + "_t=" + ts, 7000)

    kitUpdated = false
    needsRenew = false
    outKitVer  = curKitVer
    statusMsg  = "error_red"

    if rawHex <> ""
        res = v4a21_saveOta(rawHex)
        if res.ok = true
            outKitVer = AsInt(res.kit.kitVersion)
            kitUpdated = (res.updated = true)
            newKv = SafeStr(res.kit.kv)
            if newKv <> "" and newKv <> curKv
                needsRenew = true
            else if kitUpdated and m.top.forceRenew = true
                needsRenew = true
            end if
            if kitUpdated
                statusMsg = "ok_actualizado"
            else
                statusMsg = "ok_al_dia"
            end if
        else
            statusMsg = "kit_invalido"
        end if
    end if

    ' Revisar manifest remoto para saber si hay una compilación ZIP más reciente
    sepM = "?"
    if Instr(1, manUrl, "?") > 0 then sepM = "&"
    manTxt = FetchOtaText(manUrl + sepM + "_t=" + ts, 5000)
    rBuild = ParseManifestBuild(manTxt)

    m.top.kitVer      = outKitVer
    m.top.remoteBuild = rBuild
    m.top.kitUpdated  = kitUpdated
    m.top.needsRenew  = needsRenew
    m.top.status      = statusMsg
    m.top.done        = true
end sub

function ParseManifestBuild(txt as String) as Integer
    if txt = "" then return 0
    lines = txt.Replace(Chr(13), "").Split(Chr(10))
    for each ln in lines
        t = ln.Trim()
        if Left(t, 14) = "build_version="
            return AsInt(Mid(t, 15))
        end if
    end for
    return 0
end function

function IsValidStr(s as Dynamic) as Boolean
    return s <> invalid and Type(s) = "String" and s <> ""
end function

function SafeStr(val as Dynamic) as String
    if val = invalid then return ""
    return val.ToStr()
end function

sub Report(id as String, passed as Boolean)
    print "NETEV|" + id + "|" + passed.ToStr()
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

' Configuración, cifrado e identidad estrictamente sintéticos.
function Kit(label as String, version as Integer, kv as String) as Object
    return {label:label, kitVersion:version, kv:kv, key:label, base:"https://"+label+".invalid/api", hosts:[label+".invalid"], ops:{columns:{path:"/"+label,tpl:label}, snToken:{path:"/sn",tpl:label}, active:{path:"/active",tpl:label}}}
end function
function v4a21() as Dynamic
    if m.actualMode then return ActualKit()
    if m.kitSequence <> invalid and m.kitSequence.Count() > 0
        k = m.kitSequence.Shift()
        m.kitReads.Push(k.label)
        return k
    end if
    m.kitReads.Push(m.kit.label)
    return m.kit
end function
function Api_PreferredPortalHost() as String
    return m.preferred
end function
function Api_PortalHeaders(k as Object) as Object
    return {syntheticRevision:k.label}
end function
function v4a28(tpl as String, vals as Object) as String
    return tpl
end function
function v4a31(args as Object) as Object
    return {}
end function
function v4a04(payload as String, key as String) as String
    return payload + "|" + key
end function
function v4a05(value as String, key as String) as String
    if value = key then return "{}"
    return ""
end function
function v4a37(code as String) as Boolean
    return m.renewAllowed
end function
function v4a25() as Object
    return m.session
end function
sub v4a23(session as Object)
    m.session = session
    m.saves.Push(session)
end sub
function v4a27() as Object
    return {drmId:"synthetic", reserve1:"synthetic"}
end function
function v4a34() as Object
    return {}
end function
function MockScene()
    return m.scene
end function
function v4a16(value as String) as String
    return "synthetic"
end function
function MockNode(kind as String) as Object
    m.nodes = m.nodes + 1
    return {id:m.nodes,kind:kind,control:"",ObserveField:MockObserve}
end function
function MockObserve(field as String, callback as String)
    return invalid
end function
function EventData()
    return m.data
end function
function Ev(value as Dynamic, owner as Integer) as Object
    return {data:value,owner:owner,GetData:EventData}
end function
function Result(value as Object) as String
    return FormatJson({returnCode:"0", data:value})
end function
sub ShowHome()
    m.homeShown = m.homeShown + 1
end sub
function MockSeconds() as Integer
    return m.seconds
end function
function v4a19() as String
    return "pkg"
end function
function v4a19_otaPaths() as Object
    return ["cache", "tmp"]
end function
function v4a19_otaPref(key as String) as String
    return SafeStr(m.prefs[key])
end function
sub v4a19_setOtaPref(path as String, gen as String)
    m.prefs.ota_path = path
    m.prefs.ota_gen = gen
end sub
function v4a21_parseHex(raw as String) as Dynamic
    if m.catalog[raw] = invalid then return invalid
    return ParseJson(FormatJson(m.catalog[raw]))
end function
function MockRead(path as String) as String
    return SafeStr(m.files[path])
end function
function MockWrite(path as String, raw as String) as Boolean
    m.writes.Push(path)
    mode = m.writeMode[path]
    if mode = "fail" then return false
    if mode = "corrupt"
        m.files[path] = "corrupt"
    else
        m.files[path] = raw
    end if
    return true
end function
sub Api_ClearPreferredPortalHost()
    m.preferred = ""
    m.clears = m.clears + 1
end sub
function FetchOtaText(url as String, timeoutMs as Integer) as String
    m.fetches.Push({url:url,timeout:timeoutMs})
    return m.fetchReplies[m.fetches.Count()-1]
end function
sub InitState()
    m.actualMode = false
    m.kit = Kit("a", 10, "kv-a")
    m.kitSequence = []
    m.kitReads = []
    m.preferred = ""
    m.session = {}
    m.saves = []
    m.nodes = 0
    m.seconds = 1000
    m.renewAllowed = false
    m.renewing = false
    m.otaChecking = false
    m.lastOtaAt = 0
    m.regTask = invalid
    m.actTask = invalid
    m.otaTask = invalid
    m.retryTimer = invalid
    m.retryDelay = 0
    m.introDone = true
    m.enteredHome = false
    m.authDone = false
    m.homeShown = 0
    m.homeScreen = {sessionRenewed:false}
    m.setupScreen = {busy:true,status:""}
    m.top = {scene:{sessionStale:false},getScene:MockScene,sessionStale:false,otaInfo:""}
    m.catalog = {p:Kit("p",10,"kv-p"),a:Kit("a",12,"kv-a"),b:Kit("b",11,"kv-b"),eq:Kit("eq",12,"kv-a"),low:Kit("low",9,"kv-low")}
    m.files = {pkg:"p",cache:"a",tmp:""}
    m.prefs = {ota_path:"cache",ota_gen:"1000"}
    m.writeMode = {}
    m.writes = []
    m.clears = 0
    m.fetches = []
    m.fetchReplies = []
    v4a21_resetCache()
end sub


function UrlHost(url as String) as String
    u = LCase(SafeStr(url).Trim())
    if Left(u, 8) = "https://"
        rest = Mid(u, 9)
    else if Left(u, 7) = "http://"
        rest = Mid(u, 8)
    else
        return ""
    end if
    sp = Instr(1, rest, "/")
    if sp > 0 then return Left(rest, sp - 1)
    return rest
end function

function RewriteUrlHost(url as String, newHost as String) as String
    u = SafeStr(url).Trim()
    schemeLen = 0
    if Left(LCase(u), 8) = "https://"
        schemeLen = 8
    else if Left(LCase(u), 7) = "http://"
        schemeLen = 7
    else
        return ""
    end if
    rest = Mid(u, schemeLen + 1)
    sp = Instr(1, rest, "/")
    if sp <= 0 then return ""
    return Left(u, schemeLen) + newHost + Mid(rest, sp)
end function

function ExpandPosterFallbacks(rawUrls as Object) as Object
    out = []
    seen = {}
    if rawUrls = invalid then return out
    for each raw in rawUrls
        u = SafeStr(raw).Trim()
        if u <> ""
            h = UrlHost(u)
            isDead = (h <> "" and m.deadImageHosts <> invalid and m.deadImageHosts[h] <> invalid)
            hasPublicPath = (Instr(1, LCase(u), "/public/") > 0)
            if isDead and hasPublicPath and m.workingImageHosts <> invalid
                for each wh in m.workingImageHosts
                    if wh <> h
                        alt = RewriteUrlHost(u, wh)
                        if alt <> "" and seen[alt] = invalid
                            seen[alt] = true
                            out.Push(alt)
                        end if
                    end if
                end for
            end if
            if seen[u] = invalid
                seen[u] = true
                out.Push(u)
            end if
            if not isDead and hasPublicPath and m.workingImageHosts <> invalid
                for each wh in m.workingImageHosts
                    if wh <> h
                        alt = RewriteUrlHost(u, wh)
                        if alt <> "" and seen[alt] = invalid
                            seen[alt] = true
                            out.Push(alt)
                        end if
                    end if
                end for
            end if
        end if
    end for
    return out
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
        port = MockPort()
        req.SetMessagePort(port)
        if req.AsyncPostFromString(body)
            msg = MockWait(6500, port)
            if msg = invalid
                req.AsyncCancel()
            else if MockEventType(msg) = "roUrlEvent" and msg.GetResponseCode() = 200
                outer = ParseJSON(msg.GetString())
                if outer <> invalid
                    if i > 0 then Api_SavePreferredPortalHost(Api_HostFromUrl(targetUrl))
                    if SafeStr(outer.returnCode) <> "0" then return invalid
                    if Type(outer.data) = "String" or Type(outer.data) = "roString"
                        if outer.data <> ""
                            plain = v4a05(outer.data, k.key)
                            if plain = "" then return invalid
                            return ParseJSON(plain)
                        end if
                    end if
                    return outer.data
                end if
            end if
        end if
    end for
    return invalid
end function

function NewHttpReq(url as String, headers as Object) as Object
    req = MockTransfer()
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

sub Api_SavePreferredPortalHost(host as String)
    m.sim.saved.Push(host)
end sub
sub Main()
    InitState()
    m.kit.hosts = ["a.invalid", "b.invalid"]
    k = m.kit
    StartMock([], [Reply(200,"{broken"),Reply(200,Result({x:1}))])
    data = ProbeOp(k,"columns",{})
    Report("E32", data.x = 1 and m.sim.requests = 2 and m.sim.saved[0] = "b.invalid")
    StartMock([], [Reply(503,""),Reply(200,FormatJson({returnCode:"synthetic-error"}))])
    m.renewAllowed = true
    data = ProbeOp(k,"columns",{})
    Report("E33", data = invalid and m.sim.saved[0] = "b.invalid" and not m.top.scene.sessionStale)
    StartMock([], [Reply(200,FormatJson({returnCode:"0",data:"a"}))])
    m.kit = Kit("b",11,"kv-b")
    data = ProbeOp(k,"columns",{})
    Report("E34", data <> invalid and m.sim.requests = 1)
    m.kit = k
    m.kit.hosts = ["a.invalid","b.invalid","c.invalid","d.invalid","e.invalid"]
    StartMock([], [TimeoutReply(),TimeoutReply(),TimeoutReply(),TimeoutReply(),Reply(200,Result({x:1}))])
    Report("E35", ProbeOp(k,"columns",{}) = invalid and m.sim.requests = 4 and m.sim.cancels = 4 and m.sim.waits[0] = 6500)
    InitState()
    m.workingImageHosts = ["working.invalid"]
    m.deadImageHosts = {"retired.invalid":true}
    u = ExpandPosterFallbacks(["https://retired.invalid/public/synthetic.png"])
    Report("E36", u.Count() = 2 and u[0] = "https://working.invalid/public/synthetic.png" and u[1] = "https://retired.invalid/public/synthetic.png")
    u = ExpandPosterFallbacks(["https://retired.invalid/private/synthetic.png"])
    Report("E37", u.Count() = 1 and u[0] = "https://retired.invalid/private/synthetic.png")
    u = ExpandPosterFallbacks(["http://retired.invalid/public/synthetic.png","http://retired.invalid/public/synthetic.png"])
    Report("E38", u.Count() = 2 and u[0] = "http://working.invalid/public/synthetic.png")
end sub
