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
    if k = invalid
        if op = "search" then print "XPR_SEARCH_TRACE " + FormatJson({stage:"portal",result:"config_unavailable"})
        return invalid
    end if
    body = v4a32(op, args)
    if body = ""
        if op = "search" then print "XPR_SEARCH_TRACE " + FormatJson({stage:"portal",result:"body_unavailable"})
        return invalid
    end if
    urls = Api_BuildPortalUrls(op, k)
    if urls.Count() = 0
        if op = "search" then print "XPR_SEARCH_TRACE " + FormatJson({stage:"portal",result:"route_unavailable"})
        return invalid
    end if
    t = createObject("roSGNode", "PortalRequestTask")
    if t = invalid
        if op = "search" then print "XPR_SEARCH_TRACE " + FormatJson({stage:"portal",result:"task_unavailable"})
        return invalid
    end if
    t.url     = urls[0]
    t.urls    = urls
    t.headers = Api_PortalHeaders(k)
    t.body    = body
    if op = "search" then print "XPR_SEARCH_TRACE " + FormatJson({stage:"portal",result:"task_prepared"})
    return t
end function
function Api_ParseOp(rawResp as String, status = invalid as Dynamic) as Dynamic
    outer = ParseJSON(rawResp)
    rc = Api_ReadReturnCode(outer)
    if rc = invalid then return invalid
    if rc <> "0"
        owner = Api_PortalSignalOwner(m.top.getScene())
        ' No consumir el intervalo si no hay dueño que reciba la renovación.
        if owner = invalid then return invalid
        if v4a37(rc)
            if status <> invalid then status.renewing = true
            owner.sessionStale = true
        end if
        return invalid
    end if
    dataType = LCase(Type(outer.data))
    if dataType = "string" or dataType = "rostring"
        encoded$ = outer.data
        if encoded$ = "" then return encoded$
        k = v4a21()
        if k = invalid then return invalid
        plain = v4a05(encoded$, k.key)
        if plain = "" then return invalid
        return ParseJSON(plain)
    end if
    return outer.data
end function
function Api_PortalSignalOwner(scene as Dynamic) as Dynamic
    if scene = invalid then return invalid
    owner = scene
    if scene.HasField("librarySignalOwner")
        ' Un anfitrión declarado no sustituye a su biblioteca durante la carga.
        owner = scene.librarySignalOwner
        if owner = invalid then return invalid
        if scene.IsSameNode(owner) then return invalid
    end if
    if not owner.HasField("sessionStale") then return invalid
    return owner
end function
function Api_ReadReturnCode(outer as Dynamic) as Dynamic
    if Type(outer) <> "roAssociativeArray" then return invalid
    resultType = LCase(Type(outer.returnCode))
    ' La recuperación sólo acepta los códigos de aplicación del contrato.
    if resultType <> "string" and resultType <> "rostring" and resultType <> "integer" and resultType <> "roint" and resultType <> "rointeger" and resultType <> "longinteger" and resultType <> "rolonginteger" then return invalid
    rc = SafeStr(outer.returnCode)
    if rc.Trim() = "" then return invalid
    return rc
end function
function Api_LicenseGone(err as Dynamic) as Boolean
    return false
end function
