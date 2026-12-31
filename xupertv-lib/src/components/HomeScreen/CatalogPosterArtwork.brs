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

function IsSafeArtworkHost(host as String) as Boolean
    if host = "" or Len(host) > 253 then return false
    for each forbidden in ["@","?","#","/"," ",Chr(9),Chr(10),Chr(13)]
        if Instr(1,host,forbidden) > 0 then return false
    end for
    return true
end function

sub RememberWorkingArtworkHost(host as String)
    if not IsSafeArtworkHost(host) then return
    if m.workingImageHosts = invalid or m.workingImageHostSet = invalid then return
    if m.workingImageHostSet[host] <> invalid then return
    m.workingImageHostSet[host] = true
    m.workingImageHosts.Push(host)
    while m.workingImageHosts.Count() > 8
        expired = m.workingImageHosts.Shift()
        m.workingImageHostSet.Delete(expired)
    end while
end sub

sub RememberDeadArtworkHost(host as String)
    if not IsSafeArtworkHost(host) or m.deadImageHosts = invalid then return
    if m.deadImageHosts[host] <> invalid then return
    if m.deadImageHostOrder = invalid then m.deadImageHostOrder = []
    m.deadImageHosts[host] = true
    m.deadImageHostOrder.Push(host)
    while m.deadImageHostOrder.Count() > 8
        expired = m.deadImageHostOrder.Shift()
        m.deadImageHosts.Delete(expired)
    end while
end sub

function ExpandPosterFallbacks(rawUrls as Object) as Object
    ' Presupuesto aplicativo: hasta 32 fuentes declaradas y 16 alternas.
    ' Las rutas firmadas u opacas se conservan en su host original.
    out = []
    seen = {}
    seen.SetModeCaseSensitive()
    originals = []
    originalSet = {}
    originalSet.SetModeCaseSensitive()
    if rawUrls = invalid then return out
    scanned = 0
    for each raw in rawUrls
        scanned++
        u = SafeStr(raw).Trim()
        if u <> "" and originalSet[u] = invalid
            originalSet[u] = true
            originals.Push(u)
        end if
        if scanned >= 64 or originals.Count() >= 32 then exit for
    end for
    alternateCount = 0
    for each u in originals
        h = UrlHost(u)
        isDead = (h <> "" and m.deadImageHosts <> invalid and m.deadImageHosts[h] <> invalid)
        publicPath = IsSafeArtworkHost(h) and Instr(1,LCase(u),"/public/") > 0 and Instr(1,u,"?") = 0 and Instr(1,u,"#") = 0 and Instr(1,u,"@") = 0
        if not isDead and seen[u] = invalid
            seen[u] = true
            out.Push(u)
        end if
        if publicPath and m.workingImageHosts <> invalid
            for each wh in m.workingImageHosts
                if alternateCount >= 16 then exit for
                if wh <> h and IsSafeArtworkHost(wh)
                    alt = RewriteUrlHost(u,wh)
                    if alt <> "" and seen[alt] = invalid and originalSet[alt] = invalid
                        seen[alt] = true
                        out.Push(alt)
                        alternateCount++
                    end if
                end if
            end for
        end if
        if seen[u] = invalid
            seen[u] = true
            out.Push(u)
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
        if w > h then label.text = "Sin imagen panorámica"
        label.color = "0xA4DEFFFF"
        label.width = w
        label.height = 40
        label.translation = [0, Int((h - 40) / 2)]
        label.horizAlign = "center"
        label.vertAlign = "center"
        label.font = "font:SmallSystemFont"
        label.visible = false
    end if
    displayMode = "scaleToFill"
    if w > h then displayMode = "scaleToFit"
    SetupPoster(p, item, w, h, displayMode, detail)
    if p.uri = "" and m.vodDetailPosterState <> "error" then SetVodDetailPosterState("missing")
end sub

sub SetVodDetailPosterState(state as String)
    m.vodDetailPosterState = state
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
    if label <> invalid
        label.visible = state = "missing" or state = "error"
        if state = "error"
            label.text = "Portada no disponible"
            if m.vodDetailPoster <> invalid and m.vodDetailPoster.width > m.vodDetailPoster.height then label.text = "Imagen panorámica no disponible"
        end if
    end if
end sub

sub RetireVodDetailPoster()
    RetireVodDetailArtworkDeadline()
    p = m.vodDetailPoster
    m.vodDetailPoster = invalid
    m.vodDetailPosterKey = invalid
    if p <> invalid
        if p.fallbackUrls <> invalid then p.UnobserveField("loadStatus")
        if m.vodDetailPosterState = "loading" then p.uri = ""
    end if
    SetVodDetailPosterState("retired")
    m.vodDetailPosterSpinner = invalid
    m.vodDetailPosterLabel = invalid
end sub

sub SetupGridPoster(p as Object, item as Object, w as Integer, h as Integer, displayMode as String, container = invalid as Dynamic, retireOnHide = false as Boolean)
    if p = invalid then return
    if container = invalid then container = m.content
    if m.gridArtworkOwners <> invalid
        if m.gridArtworkContent = invalid or container = invalid
            RetireGridPosterArtwork()
        else if not m.gridArtworkContent.IsSameNode(container)
            RetireGridPosterArtwork()
        end if
    end if
    if m.gridArtworkOwners = invalid
        m.gridArtworkOwners = []
        m.gridArtworkContent = container
        m.gridArtworkRetireOnHide = retireOnHide
        m.gridArtworkHome = m.top
        m.gridArtworkContentObserved = false
        m.gridArtworkHomeObserved = false
        if m.gridArtworkContent <> invalid then m.gridArtworkContentObserved = m.gridArtworkContent.ObserveField("visible", "OnGridArtworkVisibility")
        if m.gridArtworkHome <> invalid then m.gridArtworkHomeObserved = m.gridArtworkHome.ObserveField("visible", "OnGridArtworkVisibility")
    end if
    p.AddField("ownedGridArtwork", "boolean", false)
    p.ownedGridArtwork = true
    compact = w < 100 or h < 80
    spinner = invalid
    if not compact then spinner = p.CreateChild("BusySpinner")
    if spinner <> invalid
        spinner.uri = "theme:ActionHudSpinner"
        spinner.translation = [Int((w - 48) / 2), Int((h - 48) / 2)]
        spinner.poster.width = 48
        spinner.poster.height = 48
    end if
    label = invalid
    if not compact then label = p.CreateChild("Label")
    if label <> invalid
        label.width = w
        label.height = 44
        label.translation = [0, Int((h - 44) / 2)]
        label.horizAlign = "center"
        label.vertAlign = "center"
        label.wrap = true
        label.font = "font:SmallSystemFont"
        label.color = "0xA4DEFFFF"
    end if
    owner = {poster:p, spinner:spinner, label:label, compact:compact, observed:false, state:"missing"}
    m.gridArtworkOwners.Push(owner)
    SetGridArtworkState(owner, "missing")
    SetupPoster(p, item, w, h, displayMode)
    if owner.state = "missing" then SetGridArtworkState(owner, "missing")
end sub

function FindGridArtworkOwner(p as Object) as Dynamic
    if p = invalid or m.gridArtworkOwners = invalid then return invalid
    for each owner in m.gridArtworkOwners
        if owner.poster.IsSameNode(p) then return owner
    end for
    return invalid
end function

sub SetGridArtworkState(owner as Object, state as String)
    owner.state = state
    if owner.compact = true and (state = "missing" or state = "error")
        owner.poster.uri = "pkg:/images/ui/poster_placeholder.png"
    end if
    animate = false
    if state = "loading" and m.gridArtworkTimer <> invalid and m.gridArtworkContentObserved = true and m.gridArtworkHomeObserved = true
        animate = m.gridArtworkContent.visible = true and m.gridArtworkHome.visible = true
    end if
    if owner.spinner <> invalid
        owner.spinner.visible = animate
        if animate
            owner.spinner.control = "start"
        else
            owner.spinner.control = "stop"
        end if
    end if
    if owner.label <> invalid
        owner.label.visible = state = "missing" or state = "error" or (state = "loading" and not animate)
        if state = "missing"
            owner.label.text = "Sin portada"
        else if state = "error"
            owner.label.text = "Portada no disponible"
        else if state = "loading"
            owner.label.text = "Cargando…"
        end if
    end if
end sub

sub ArmGridArtworkDeadline()
    if m.gridArtworkTimer <> invalid then return
    if m.gridArtworkDeadlineAttempted = true then return
    m.gridArtworkDeadlineAttempted = true
    timer = CreateObject("roSGNode", "Timer")
    if timer = invalid then return
    timer.duration = 15
    timer.repeat = false
    if timer.ObserveField("fire", "OnGridArtworkDeadline") <> true then return
    m.gridArtworkTimer = timer
    timer.control = "start"
end sub

sub OnGridArtworkVisibility(event as Object)
    source = event.GetRoSGNode()
    if source = invalid or m.gridArtworkOwners = invalid then return
    matches = false
    if m.gridArtworkContent <> invalid then matches = source.IsSameNode(m.gridArtworkContent)
    if not matches and m.gridArtworkHome <> invalid then matches = source.IsSameNode(m.gridArtworkHome)
    if not matches then return
    if m.gridArtworkRetireOnHide = true and m.gridArtworkContent <> invalid
        if m.gridArtworkContent.visible <> true
            RetireGridPosterArtwork()
            return
        end if
    end if
    for each owner in m.gridArtworkOwners
        if owner.state = "loading" then SetGridArtworkState(owner, "loading")
    end for
end sub

sub OnGridPosterLoadStatus(event as Object)
    p = event.GetRoSGNode()
    if p = invalid then return
    owner = FindGridArtworkOwner(p)
    if owner = invalid or owner.state <> "loading" then return
    if m.gridArtworkRetireOnHide = true and m.gridArtworkContent <> invalid
        if m.gridArtworkContent.visible <> true then return
    end if
    state = SafeStr(event.GetData())
    if p.uri = "" or p.loadStatus <> state then return
    if state = "ready"
        OnPosterLoadStatus(event)
        owner.observed = false
        p.UnobserveField("loadStatus")
        SetGridArtworkState(owner, "ready")
    else if state = "failed"
        if p.fallbackIdx + 1 >= p.fallbackUrls.Count() and p.retried = true
            owner.observed = false
            p.UnobserveField("loadStatus")
            p.uri = ""
            SetGridArtworkState(owner, "error")
        else
            OnPosterLoadStatus(event)
        end if
    end if
end sub

sub OnGridArtworkDeadline(event as Object)
    timer = event.GetRoSGNode()
    if timer = invalid or m.gridArtworkTimer = invalid then return
    if not timer.IsSameNode(m.gridArtworkTimer) then return
    m.gridArtworkTimer = invalid
    timer.UnobserveField("fire")
    timer.control = "stop"
    if m.gridArtworkOwners = invalid then return
    for each owner in m.gridArtworkOwners
        if owner.state = "loading"
            if owner.observed then owner.poster.UnobserveField("loadStatus")
            owner.observed = false
            owner.poster.uri = ""
            SetGridArtworkState(owner, "error")
        end if
    end for
end sub

sub RetireGridPosterArtwork()
    owners = m.gridArtworkOwners
    m.gridArtworkOwners = invalid
    timer = m.gridArtworkTimer
    m.gridArtworkTimer = invalid
    m.gridArtworkDeadlineAttempted = false
    m.gridArtworkRetireOnHide = false
    if timer <> invalid
        timer.UnobserveField("fire")
        timer.control = "stop"
    end if
    if m.gridArtworkContentObserved = true and m.gridArtworkContent <> invalid then m.gridArtworkContent.UnobserveField("visible")
    if m.gridArtworkHomeObserved = true and m.gridArtworkHome <> invalid then m.gridArtworkHome.UnobserveField("visible")
    m.gridArtworkContent = invalid
    m.gridArtworkHome = invalid
    m.gridArtworkContentObserved = false
    m.gridArtworkHomeObserved = false
    if owners = invalid then return
    for each owner in owners
        if owner.observed then owner.poster.UnobserveField("loadStatus")
        if owner.state = "loading" then owner.poster.uri = ""
        SetGridArtworkState(owner, "retired")
    end for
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
    if p.ownedEpisodeArtwork = true
        owner = FindEpisodeArtworkOwner(p)
        if owner = invalid then return
        owner.observed = p.ObserveField("loadStatus", "OnEpisodePosterLoadStatus")
        if owner.observed <> true
            FailEpisodeArtwork(owner)
            return
        end if
        if not ArmEpisodeArtworkDeadline()
            FailEpisodeArtwork(owner)
            return
        end if
        SetEpisodeArtworkState(owner,"loading")
        p.uri = urls[0]
        return
    end if
    if p.ownedGridArtwork = true
        owner = FindGridArtworkOwner(p)
        if owner = invalid then return
        owner.observed = p.ObserveField("loadStatus", "OnGridPosterLoadStatus")
        if owner.observed <> true
            SetGridArtworkState(owner, "error")
            return
        end if
        ArmGridArtworkDeadline()
        if m.gridArtworkTimer = invalid
            owner.observed = false
            p.UnobserveField("loadStatus")
            SetGridArtworkState(owner, "error")
            return
        end if
        SetGridArtworkState(owner, "loading")
        p.uri = urls[0]
        return
    end if
    if p.ownedVodDetail <> true then return
    observed = p.ObserveField("loadStatus", "OnPosterLoadStatus")
    if p.ownedVodDetail = true
        if observed <> true
            FailVodDetailArtwork(p)
            return
        end if
        if not ArmVodDetailArtworkDeadline(p)
            FailVodDetailArtwork(p)
            return
        end if
        SetVodDetailPosterState("loading")
    end if
    p.uri = urls[0]
end sub

sub OnPosterLoadStatus(event as Object)
    p = event.GetRoSGNode()
    if p = invalid then return
    if p.ownedEpisodeArtwork <> true and p.ownedVodDetail <> true and p.ownedGridArtwork <> true then return
    if p.ownedGridArtwork = true
        owner = FindGridArtworkOwner(p)
        if owner = invalid or owner.state <> "loading" then return
    end if
    if p.ownedEpisodeArtwork = true
        if not IsCurrentEpisodeArtwork(p) then return
    end if
    if p.ownedVodDetail = true
        if m.vodDetailPoster = invalid or not m.vodDetailPoster.IsSameNode(p) then return
        if m.vodDetailOverlay = invalid or not m.vodDetailOverlay.visible then return
        if m.vodDetailPosterState <> "loading" then return
    end if
    st = SafeStr(event.GetData())
    if p.ownedVodDetail = true
        if p.uri = "" or p.loadStatus <> st then return
        if st = "ready"
            p.UnobserveField("loadStatus")
            RetireVodDetailArtworkDeadline()
            SetVodDetailPosterState("ready")
        end if
    end if
    if st = "ready"
        curHost = UrlHost(p.uri)
        RememberWorkingArtworkHost(curHost)
        if p.ownedVodDetail <> true and p.origHost <> "" and curHost <> "" and curHost <> p.origHost
            RememberDeadArtworkHost(p.origHost)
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
        FailVodDetailArtwork(p)
    end if
end sub

function ImageUrlsForItem(it as Object) as Object
    urls = []
    seen = {}
    seen.SetModeCaseSensitive()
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
        scanLast = posters.Count() - 1
        if scanLast > 63 then scanLast = 63
        for index = 0 to scanLast
            p = posters[index]
            if Type(p) = "roAssociativeArray" and GetInterface(p.fileUrl, "ifString") <> invalid
                u = p.fileUrl.Trim()
                if u <> "" and seen[u] = invalid
                    seen[u] = true
                    icon = false
                    if GetInterface(p.fileType, "ifString") <> invalid then icon = LCase(p.fileType.Trim()) = "icon"
                    if icon
                        icons.Push(u)
                    else
                        others.Push(u)
                    end if
                end if
            end if
        end for
        for each u in icons
            if urls.Count() >= 32 then exit for
            urls.Push(u)
        end for
        for each u in others
            if urls.Count() >= 32 then exit for
            urls.Push(u)
        end for
    end if
    return urls
end function

function FirstImageUrl(it as Object) as String
    urls = ImageUrlsForItem(it)
    if urls.Count() > 0 then return urls[0]
    return ""
end function


function VodArtworkIdentity(value as Dynamic) as Dynamic
    kind = LCase(Type(value))
    if kind <> "string" and kind <> "rostring" and kind <> "integer" and kind <> "roint" and kind <> "longinteger" and kind <> "rolonginteger" then return invalid
    id = SafeStr(value)
    if not WatchContextId(id) then return invalid
    return id
end function

function VodDetailArtworkReuseKey(layout as Object) as Dynamic
    scope = CurrentWatchScope()
    if not IsWatchScope(scope) then return invalid
    item = m.vodDetailItem
    if m.vodDetailMode = "series" then item = m.vodDetailSeries
    if Type(item) <> "roAssociativeArray" then return invalid
    id = VodArtworkIdentity(item.contentId)
    if id = invalid then return invalid
    parent = ""
    if m.vodDetailMode = "episode"
        if m.vodDetailSeasons = invalid or m.vodDetailSeasonIdx < 0 or m.vodDetailSeasonIdx >= m.vodDetailSeasons.Count() then return invalid
        parent = VodArtworkIdentity(m.vodDetailSeasons[m.vodDetailSeasonIdx].seasonId)
        if parent = invalid then return invalid
    else if item._historySeriesMode = true
        parent = VodArtworkIdentity(item._historySeriesContentId)
        if parent = invalid then return invalid
    end if
    version = ""
    for each field in ["contentVersion","mediaVersion","assetVersion","updateTime","modifyTime","version"]
        if item[field] <> invalid
            version = VodArtworkIdentity(item[field])
            if version = invalid then return invalid
            exit for
        end if
    end for
    urls = ImageUrlsForItem(layout.item)
    if layout.detail <> invalid
        for each url in ImageUrlsForItem(layout.detail)
            urls.Push(url)
        end for
    end if
    if urls.Count() = 0 or urls.Count() > 16 then return invalid
    for each url in urls
        ' Una ruta opaca o firmada sigue la carga normal, nunca la reutilización.
        if not VodCacheArtwork(url) then return invalid
    end for
    key = FormatJson([scope,m.vodDetailMode,id,parent,version,layout.width,layout.height,urls])
    if Len(key) > 4096 then return invalid
    return key
end function

function ReattachVodDetailPoster(g as Object,layout as Object) as Dynamic
    p = m.vodDetailPoster
    if p = invalid or m.vodDetailPosterKey = invalid then return invalid
    if m.vodDetailPosterState <> "loading" and m.vodDetailPosterState <> "ready" and m.vodDetailPosterState <> "missing" and m.vodDetailPosterState <> "error" then return invalid
    key = VodDetailArtworkReuseKey(layout)
    if key = invalid or key <> m.vodDetailPosterKey then return invalid
    if m.vodDetailPosterState <> "missing" and m.vodDetailPosterState <> "error" and p.uri = "" then return invalid
    ' Conservar el nodo exacto, su URI y su observador; no afirmar caché HTTP.
    if g.AppendChild(p) = true then return p
    return invalid
end function


function ArmVodDetailArtworkDeadline(p as Object) as Boolean
    if m.vodDetailArtworkTimer <> invalid then return false
    timer = CreateObject("roSGNode", "Timer")
    if timer = invalid then return false
    timer.duration = 15
    timer.repeat = false
    if timer.ObserveField("fire", "OnVodDetailArtworkDeadline") <> true
        timer.UnobserveField("fire")
        timer.control = "stop"
        return false
    end if
    m.vodDetailArtworkTimer = timer
    m.vodDetailArtworkTimerPoster = p
    timer.control = "start"
    return true
end function

sub RetireVodDetailArtworkDeadline()
    timer = m.vodDetailArtworkTimer
    m.vodDetailArtworkTimer = invalid
    m.vodDetailArtworkTimerPoster = invalid
    if timer = invalid then return
    timer.UnobserveField("fire")
    timer.control = "stop"
end sub

sub FailVodDetailArtwork(p as Object)
    if m.vodDetailPoster = invalid or not m.vodDetailPoster.IsSameNode(p) then return
    RetireVodDetailArtworkDeadline()
    p.UnobserveField("loadStatus")
    p.uri = ""
    SetVodDetailPosterState("error")
end sub

sub OnVodDetailArtworkDeadline(event as Object)
    timer = event.GetRoSGNode()
    if timer = invalid or m.vodDetailArtworkTimer = invalid then return
    if not timer.IsSameNode(m.vodDetailArtworkTimer) then return
    p = m.vodDetailArtworkTimerPoster
    if p = invalid or m.vodDetailPoster = invalid or not m.vodDetailPoster.IsSameNode(p)
        RetireVodDetailArtworkDeadline()
        return
    end if
    if m.vodDetailPosterState <> "loading"
        RetireVodDetailArtworkDeadline()
        return
    end if
    FailVodDetailArtwork(p)
end sub

sub SetupEpisodePoster(p as Object,item as Object,w as Integer,h as Integer,displayMode as String, fallback = invalid as Dynamic)
    if p = invalid then return
    if m.episodeArtworkOwners = invalid
        m.episodeArtworkOwners = []
        m.episodeArtworkBatchComplete = false
        m.episodeArtworkOverlay = m.vodDetailOverlay
        m.episodeArtworkOverlayObserved = false
        if m.episodeArtworkOverlay <> invalid
            m.episodeArtworkOverlayObserved = m.episodeArtworkOverlay.ObserveField("visible","OnEpisodeArtworkVisibility")
            if m.episodeArtworkOverlayObserved <> true then m.episodeArtworkOverlay.UnobserveField("visible")
        end if
    end if
    p.AddField("ownedEpisodeArtwork","boolean",false)
    p.ownedEpisodeArtwork = true
    spinner = p.CreateChild("BusySpinner")
    if spinner <> invalid
        spinner.uri = "theme:ActionHudSpinner"
        size = 24
        if w >= 200 then size = 40
        spinner.translation = [Int((w-size)/2),Int((h-size)/2)]
        spinner.poster.width = size
        spinner.poster.height = size
    end if
    label = p.CreateChild("Label")
    if label <> invalid
        label.width = w
        label.height = h
        label.horizAlign = "center"
        label.vertAlign = "center"
        label.wrap = true
        label.font = ThemeFont(14,false)
        label.color = "0xA4DEFFFF"
    end if
    owner = {poster:p,spinner:spinner,label:label,observed:false,state:"missing"}
    m.episodeArtworkOwners.Push(owner)
    SetEpisodeArtworkState(owner,"missing")
    SetupPoster(p,item,w,h,displayMode,fallback)
end sub

function FindEpisodeArtworkOwner(p as Object) as Dynamic
    if p = invalid or m.episodeArtworkOwners = invalid then return invalid
    for each owner in m.episodeArtworkOwners
        if owner.poster.IsSameNode(p) then return owner
    end for
    return invalid
end function

function IsCurrentEpisodeArtwork(p as Object) as Boolean
    owner = FindEpisodeArtworkOwner(p)
    if owner = invalid or owner.state <> "loading" then return false
    if m.vodDetailMode <> "series" or m.episodeArtworkOverlay = invalid or m.vodDetailOverlay = invalid then return false
    return m.episodeArtworkOverlay.IsSameNode(m.vodDetailOverlay)
end function

sub SetEpisodeArtworkState(owner as Object,state as String)
    owner.state = state
    animate = false
    if state = "loading" and owner.spinner <> invalid and m.episodeArtworkTimer <> invalid and m.episodeArtworkOverlayObserved = true
        animate = m.episodeArtworkOverlay.visible = true
        if m.top <> invalid and m.top.visible <> true then animate = false
    end if
    if owner.spinner <> invalid
        owner.spinner.visible = animate
        if animate
            owner.spinner.control = "start"
        else
            owner.spinner.control = "stop"
        end if
    end if
    if owner.label <> invalid
        owner.label.visible = state = "missing" or state = "error" or (state = "loading" and not animate)
        if state = "missing"
            owner.label.text = "Sin imagen"
        else if state = "error"
            owner.label.text = "No disponible"
        else if state = "loading"
            owner.label.text = "Cargando…"
        end if
    end if
end sub

function ArmEpisodeArtworkDeadline() as Boolean
    if m.episodeArtworkTimer <> invalid then return true
    if m.episodeArtworkDeadlineAttempted = true then return false
    m.episodeArtworkDeadlineAttempted = true
    timer = CreateObject("roSGNode", "Timer")
    if timer = invalid then return false
    timer.duration = 15
    timer.repeat = false
    if timer.ObserveField("fire","OnEpisodeArtworkDeadline") <> true
        timer.UnobserveField("fire")
        timer.control = "stop"
        return false
    end if
    m.episodeArtworkTimer = timer
    timer.control = "start"
    return true
end function

sub RetireEpisodeArtworkDeadline()
    timer = m.episodeArtworkTimer
    m.episodeArtworkTimer = invalid
    if timer = invalid then return
    timer.UnobserveField("fire")
    timer.control = "stop"
end sub

sub FailEpisodeArtwork(owner as Object)
    owner.observed = false
    owner.poster.UnobserveField("loadStatus")
    owner.poster.uri = ""
    SetEpisodeArtworkState(owner,"error")
    StopSettledEpisodeArtworkDeadline()
end sub

sub OnEpisodeArtworkVisibility(event as Object)
    source = event.GetRoSGNode()
    if source = invalid or m.episodeArtworkOwners = invalid or m.episodeArtworkOverlay = invalid then return
    if not source.IsSameNode(m.episodeArtworkOverlay) then return
    for each owner in m.episodeArtworkOwners
        if owner.state = "loading" then SetEpisodeArtworkState(owner,"loading")
    end for
end sub

sub OnEpisodePosterLoadStatus(event as Object)
    p = event.GetRoSGNode()
    if p = invalid or not IsCurrentEpisodeArtwork(p) then return
    owner = FindEpisodeArtworkOwner(p)
    state = SafeStr(event.GetData())
    if p.uri = "" or p.loadStatus <> state then return
    if state = "ready"
        OnPosterLoadStatus(event)
        owner.observed = false
        p.UnobserveField("loadStatus")
        SetEpisodeArtworkState(owner,"ready")
        StopSettledEpisodeArtworkDeadline()
    else if state = "failed"
        if p.fallbackIdx + 1 >= p.fallbackUrls.Count() and p.retried = true
            FailEpisodeArtwork(owner)
        else
            OnPosterLoadStatus(event)
        end if
    end if
end sub

sub OnEpisodeArtworkDeadline(event as Object)
    timer = event.GetRoSGNode()
    if timer = invalid or m.episodeArtworkTimer = invalid then return
    if not timer.IsSameNode(m.episodeArtworkTimer) then return
    RetireEpisodeArtworkDeadline()
    if m.episodeArtworkOwners = invalid then return
    for each owner in m.episodeArtworkOwners
        if owner.state = "loading" then FailEpisodeArtwork(owner)
    end for
end sub

sub RetireEpisodePosterArtwork()
    owners = m.episodeArtworkOwners
    m.episodeArtworkOwners = invalid
    RetireEpisodeArtworkDeadline()
    m.episodeArtworkDeadlineAttempted = false
    m.episodeArtworkBatchComplete = false
    if m.episodeArtworkOverlayObserved = true and m.episodeArtworkOverlay <> invalid then m.episodeArtworkOverlay.UnobserveField("visible")
    m.episodeArtworkOverlayObserved = false
    m.episodeArtworkOverlay = invalid
    if owners = invalid then return
    for each owner in owners
        if owner.observed then owner.poster.UnobserveField("loadStatus")
        owner.observed = false
        if owner.state = "loading" then owner.poster.uri = ""
        SetEpisodeArtworkState(owner,"retired")
    end for
end sub

sub FinishEpisodeArtworkBatch()
    m.episodeArtworkBatchComplete = true
    StopSettledEpisodeArtworkDeadline()
end sub

sub StopSettledEpisodeArtworkDeadline()
    if m.episodeArtworkBatchComplete <> true or m.episodeArtworkOwners = invalid or m.episodeArtworkTimer = invalid then return
    for each owner in m.episodeArtworkOwners
        if owner.state = "loading" then return
    end for
    RetireEpisodeArtworkDeadline()
end sub
