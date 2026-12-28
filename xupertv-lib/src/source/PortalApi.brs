function JsonEsc(s as String) as String
    bs = Chr(92)
    out = s.Replace(bs, bs + bs)
    out = out.Replace(Chr(34), bs + Chr(34))
    out = out.Replace(Chr(13), " ")
    out = out.Replace(Chr(10), " ")
    out = out.Replace(Chr(9), " ")
    return out
end function
function CoerceInteger(v as Dynamic) as Integer
    if v = invalid then return 0
    if Type(v) = "String" or Type(v) = "roString" then return Int(Val(v))
    return Int(v)
end function
function Api_PortalHeaders(k as Object) as Object
    h = {}
    if k <> invalid and k.headers <> invalid
        for each name in k.headers
            h[name] = k.headers[name]
        end for
    end if
    salt = "213f24ac-14b7-4c03-a209-383ead1b014f"
    if k <> invalid and IsValidStr(SafeStr(k.metaSalt))
        salt = SafeStr(k.metaSalt)
    end if
    di = CreateObject("roDeviceInfo")
    traceId = ""
    if di <> invalid then traceId = LCase(di.GetRandomUUID())
    if traceId = "" then traceId = "00000000-0000-4000-8000-000000000000"
    h["X-Request-Trace"] = traceId
    h["X-Client-Meta"]   = v4a16(traceId + salt)
    return h
end function
function Api_OpTask(op as String, args as Object) as Dynamic
    k = v4a21()
    if k = invalid then return invalid
    body = v4a32(op, args)
    if body = "" then return invalid
    urls = Api_BuildPortalUrls(op, k)
    if urls.Count() = 0 then return invalid
    t = createObject("roSGNode", "PortalRequestTask")
    if t = invalid then return invalid
    t.url     = urls[0]
    t.urls    = urls
    t.headers = Api_PortalHeaders(k)
    t.body    = body
    return t
end function
function Api_ParseOp(rawResp as String, status = invalid as Dynamic) as Dynamic
    outer = ParseJSON(rawResp)
    if Type(outer) <> "roAssociativeArray" then return invalid
    resultType = LCase(Type(outer.returnCode))
    ' La recuperación sólo acepta los códigos de aplicación del contrato.
    if resultType <> "string" and resultType <> "rostring" and resultType <> "integer" and resultType <> "roint" and resultType <> "longinteger" and resultType <> "rolonginteger" then return invalid
    rc = SafeStr(outer.returnCode)
    if rc.Trim() = "" then return invalid
    if rc <> "0"
        sc = m.top.getScene()
        ' No consumir el intervalo si no hay escena que reciba la renovación.
        if sc = invalid then return invalid
        if v4a37(rc)
            if status <> invalid then status.renewing = true
            sc.sessionStale = true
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
