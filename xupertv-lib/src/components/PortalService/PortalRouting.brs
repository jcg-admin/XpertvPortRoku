function Api_DefaultPortalHosts() as Object
    return [
        "edastu.udigkkrc.com"
        "brkhzs.udigkkrc.com"
        "mptec.dhkrxuzcy.com"
        "ftmrmy.jdfey0cd.com"
        "fuxok.nguvmqhpk.com"
        "eajmnp.hcgv1dt8.com"
        "hinumz.a878kkoyc.com"
        "krdwvd.swcaw7qx.com"
        "osuhk.m3x8o50te.com"
        "oogoy.f30c96w8.com"
    ]
end function
function Api_NormalizePortalHost(value as Dynamic) as String
    if value = invalid then return ""
    kind = Type(value)
    if kind <> "String" and kind <> "roString" then return ""
    host = LCase(value.Trim())
    if host = "" or host.Len() > 253 then return ""
    labels = host.Split(".")
    if labels.Count() < 2 then return ""
    allowed = "abcdefghijklmnopqrstuvwxyz0123456789-"
    for each label in labels
        if label = "" or label.Len() > 63 or Left(label, 1) = "-" or Right(label, 1) = "-" then return ""
        for i = 1 to label.Len()
            if Instr(1, allowed, Mid(label, i, 1)) = 0 then return ""
        end for
    end for
    lastLabel = labels[labels.Count() - 1]
    if Instr(1, "abcdefghijklmnopqrstuvwxyz", Left(lastLabel, 1)) = 0 then return ""
    return host
end function
function Api_PortalHosts(config = invalid as Dynamic) as Object
    if config = invalid then config = v4a21()
    active = []
    if config <> invalid and config.DoesExist("hosts")
        if Type(config.hosts) <> "roArray" then return active
        seen = {}
        for each value in config.hosts
            host = Api_NormalizePortalHost(value)
            if host <> "" and seen[host] = invalid
                active.Push(host)
                seen[host] = true
            end if
        end for
        return active
    end if
    return Api_DefaultPortalHosts()
end function
function Api_RemovePortalUrlScheme(url as String) as String
    if LCase(Left(url, 8)) = "https://" then return Mid(url, 9)
    if LCase(Left(url, 7)) = "http://" then return Mid(url, 8)
    return url
end function
function Api_HostFromUrl(u as String) as String
    s = Api_RemovePortalUrlScheme(u)
    sp = Instr(1, s, "/")
    if sp > 0 then s = Left(s, sp - 1)
    return s.Trim()
end function
function Api_BasePathOf(baseUrl as String) as String
    s = Api_RemovePortalUrlScheme(baseUrl)
    sp = Instr(1, s, "/")
    if sp = 0 then return "/api/portalCore"
    basePath = Mid(s, sp)
    while basePath.Len() > 1 and Right(basePath, 1) = "/"
        basePath = Left(basePath, basePath.Len() - 1)
    end while
    if basePath = "/" then return ""
    return basePath
end function
function Api_PreferredPortalHost() as String
    reg = CreateObject("roRegistrySection", "xuper_prefs")
    if reg <> invalid and reg.Exists("portal_host")
        return SafeStr(reg.Read("portal_host")).Trim()
    end if
    return ""
end function
sub Api_SavePreferredPortalHost(host as String)
    h = Api_NormalizePortalHost(host)
    if h = "" then return
    allowed = false
    for each candidate in Api_PortalHosts()
        if candidate = h then allowed = true
    end for
    if not allowed then return
    reg = CreateObject("roRegistrySection", "xuper_prefs")
    if reg = invalid then return
    if reg.Exists("portal_host") and reg.Read("portal_host") = h then return
    reg.Write("portal_host", h)
    reg.Flush()
end sub
sub Api_ClearPreferredPortalHost()
    reg = CreateObject("roRegistrySection", "xuper_prefs")
    if reg <> invalid and reg.Exists("portal_host")
        reg.Delete("portal_host")
        reg.Flush()
    end if
end sub
function Api_BuildPortalUrls(op as String, k as Object) as Object
    if k = invalid or k.ops = invalid or k.ops[op] = invalid then return []
    return Api_PlanPortalUrls(op, k, Api_PreferredPortalHost())
end function
function Api_PlanPortalUrls(op as String, k as Object, preferredHost as Dynamic) as Object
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
    hostPool = Api_PortalHosts(k)
    validSet = {}
    for each h in hostPool
        validSet[h] = true
    end for
    orderedHosts = []
    seenHost = {}
    pref = Api_NormalizePortalHost(preferredHost)
    if pref <> "" and validSet[pref] = true
        orderedHosts.Push(pref)
        seenHost[pref] = true
    end if
    baseHost = Api_NormalizePortalHost(Api_HostFromUrl(SafeStr(k.base)))
    if baseHost <> "" and validSet[baseHost] = true and seenHost[baseHost] = invalid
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
    return urls
end function
