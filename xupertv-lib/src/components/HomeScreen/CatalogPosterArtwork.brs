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

sub SetupVodDetailPoster(p as Object, item as Object, detail as Dynamic, w as Integer, h as Integer)
    if p = invalid then return
    RetireVodDetailPoster()
    p.AddField("ownedVodDetail", "boolean", false)
    p.ownedVodDetail = true
    m.vodDetailPoster = p
    m.vodDetailPosterSpinner = p.CreateChild("BusySpinner")
    if m.vodDetailPosterSpinner <> invalid
        spinner = m.vodDetailPosterSpinner
        spinner.visible = false
        spinner.control = "stop"
        spinner.uri = "theme:ActionHudSpinner"
        spinner.translation = [Int((w - 52) / 2), Int((h - 52) / 2)]
        spinner.poster.width = 52
        spinner.poster.height = 52
    end if
    m.vodDetailPosterLabel = p.CreateChild("Label")
    if m.vodDetailPosterLabel <> invalid
        label = m.vodDetailPosterLabel
        label.text = "Sin portada"
        label.color = "0xA4DEFFFF"
        label.width = w
        label.height = 40
        label.translation = [0, Int((h - 40) / 2)]
        label.horizAlign = "center"
        label.vertAlign = "center"
        label.font = "font:SmallSystemFont"
        label.visible = false
    end if
    SetupPoster(p, item, w, h, "scaleToFill", detail)
    if p.uri = "" then SetVodDetailPosterState("missing")
end sub

sub SetVodDetailPosterState(state as String)
    spinner = m.vodDetailPosterSpinner
    if spinner <> invalid
        spinner.visible = state = "loading"
        if spinner.visible
            spinner.control = "start"
        else
            spinner.control = "stop"
        end if
    end if
    label = m.vodDetailPosterLabel
    if label <> invalid then label.visible = state = "missing"
end sub

sub RetireVodDetailPoster()
    p = m.vodDetailPoster
    m.vodDetailPoster = invalid
    if p <> invalid
        if p.fallbackUrls <> invalid then p.UnobserveField("loadStatus")
    end if
    SetVodDetailPosterState("retired")
    m.vodDetailPosterSpinner = invalid
    m.vodDetailPosterLabel = invalid
end sub

sub SetupPoster(p as Object, itemOrUri as Dynamic, w as Integer, h as Integer, displayMode as String, detail = invalid as Dynamic)
    if p = invalid then return
    p.width = w
    p.height = h
    p.loadWidth = w
    p.loadHeight = h
    p.loadDisplayMode = displayMode
    rawUrls = []
    if GetInterface(itemOrUri, "ifString") <> invalid
        u = SafeStr(itemOrUri).Trim()
        if u <> "" then rawUrls.Push(u)
    else if itemOrUri <> invalid
        rawUrls = ImageUrlsForItem(itemOrUri)
    end if
    if Type(detail) = "roAssociativeArray"
        for each candidate in ImageUrlsForItem(detail)
            rawUrls.Push(candidate)
        end for
    end if
    urls = ExpandPosterFallbacks(rawUrls)
    if urls.Count() = 0
        p.uri = ""
        return
    end if
    p.AddField("fallbackUrls", "stringarray", false)
    p.AddField("fallbackIdx", "integer", false)
    p.AddField("retried", "boolean", false)
    p.AddField("origHost", "string", false)
    p.fallbackUrls = urls
    p.fallbackIdx = 0
    p.retried = false
    p.origHost = UrlHost(rawUrls[0])
    observed = p.ObserveField("loadStatus", "OnPosterLoadStatus")
    if p.ownedVodDetail = true
        if observed <> true then return
        SetVodDetailPosterState("loading")
    end if
    p.uri = urls[0]
end sub

sub OnPosterLoadStatus(event as Object)
    p = event.GetRoSGNode()
    if p = invalid then return
    if p.ownedVodDetail = true
        if m.vodDetailPoster = invalid or not m.vodDetailPoster.IsSameNode(p) then return
        if m.vodDetailOverlay = invalid or not m.vodDetailOverlay.visible then return
    end if
    st = SafeStr(event.GetData())
    if p.ownedVodDetail = true
        if p.uri = "" or p.loadStatus <> st then return
        if st = "ready" then SetVodDetailPosterState("ready")
    end if
    if st = "ready"
        curHost = UrlHost(p.uri)
        if curHost <> "" and m.workingImageHostSet <> invalid and m.workingImageHostSet[curHost] = invalid
            m.workingImageHostSet[curHost] = true
            m.workingImageHosts.Push(curHost)
        end if
        if p.ownedVodDetail <> true and p.origHost <> "" and curHost <> "" and curHost <> p.origHost
            m.deadImageHosts[p.origHost] = true
        end if
        return
    end if
    if st <> "failed" then return
    urls = p.fallbackUrls
    if urls = invalid or urls.Count() = 0 then return
    nextIdx = p.fallbackIdx + 1
    if nextIdx < urls.Count()
        p.fallbackIdx = nextIdx
        if p.ownedVodDetail = true then SetVodDetailPosterState("loading")
        p.uri = urls[nextIdx]
    else if not p.retried
        p.retried = true
        cur = SafeStr(urls[0])
        if cur <> ""
            if p.ownedVodDetail = true then SetVodDetailPosterState("loading")
            p.uri = ""
            p.uri = cur
        end if
    else if p.ownedVodDetail = true
        p.UnobserveField("loadStatus")
        p.uri = ""
        SetVodDetailPosterState("missing")
    end if
end sub

function ImageUrlsForItem(it as Object) as Object
    urls = []
    seen = {}
    if it = invalid then return urls
    for each field in ["showIconUrl", "posterUrl", "showPosterUrl", "poster", "image", "iconUrl", "icon", "coverUrl", "cover", "imageUrl", "picture", "pic", "backdropUrl", "backdrop", "landscapeUrl", "landscape", "wideImage", "bannerImage", "showBackdropUrl"]
        v = it[field]
        if v <> invalid and GetInterface(v, "ifString") <> invalid
            u = SafeStr(v).Trim()
            if u <> "" and seen[u] = invalid
                seen[u] = true
                urls.Push(u)
            end if
        end if
    end for
    posters = it.posterList
    if Type(posters) = "roArray" and posters.Count() > 0
        icons = []
        others = []
        for each p in posters
            if Type(p) = "roAssociativeArray" and p.fileUrl <> invalid
                u = SafeStr(p.fileUrl).Trim()
                if u <> "" and seen[u] = invalid
                    seen[u] = true
                    if LCase(SafeStr(p.fileType)) = "icon"
                        icons.Push(u)
                    else
                        others.Push(u)
                    end if
                end if
            end if
        end for
        for each u in icons : urls.Push(u) : end for
        for each u in others : urls.Push(u) : end for
    end if
    return urls
end function

function FirstImageUrl(it as Object) as String
    urls = ImageUrlsForItem(it)
    if urls.Count() > 0 then return urls[0]
    return ""
end function
