sub init()
    m.rail        = m.top.FindNode("rail")
    m.content     = m.top.FindNode("content")
    m.navRows     = [m.top.FindNode("navRow0"), m.top.FindNode("navRow1"), m.top.FindNode("navRow2"), m.top.FindNode("navRow3"), m.top.FindNode("navRow4"), m.top.FindNode("navRow5"), m.top.FindNode("navRow6"), m.top.FindNode("navRow7"), m.top.FindNode("navRow8"), m.top.FindNode("navRow9")]
    m.navBgs      = [m.top.FindNode("navBg0"),  m.top.FindNode("navBg1"),  m.top.FindNode("navBg2"),  m.top.FindNode("navBg3"),  m.top.FindNode("navBg4"),  m.top.FindNode("navBg5"),  m.top.FindNode("navBg6"),  m.top.FindNode("navBg7"),  m.top.FindNode("navBg8"),  m.top.FindNode("navBg9")]
    m.navFocus    = [m.top.FindNode("navFocus0"), m.top.FindNode("navFocus1"), m.top.FindNode("navFocus2"), m.top.FindNode("navFocus3"), m.top.FindNode("navFocus4"), m.top.FindNode("navFocus5"), m.top.FindNode("navFocus6"), m.top.FindNode("navFocus7"), m.top.FindNode("navFocus8"), m.top.FindNode("navFocus9")]
    m.navIcons    = [m.top.FindNode("navIcon0"),m.top.FindNode("navIcon1"),m.top.FindNode("navIcon2"),m.top.FindNode("navIcon3"),m.top.FindNode("navIcon4"),m.top.FindNode("navIcon5"),m.top.FindNode("navIcon6"),m.top.FindNode("navIcon7"),m.top.FindNode("navIcon8"),m.top.FindNode("navIcon9")]
    m.navLabels   = [m.top.FindNode("navLabel0"),m.top.FindNode("navLabel1"),m.top.FindNode("navLabel2"),m.top.FindNode("navLabel3"),m.top.FindNode("navLabel4"),m.top.FindNode("navLabel5"),m.top.FindNode("navLabel6"),m.top.FindNode("navLabel7"),m.top.FindNode("navLabel8"),m.top.FindNode("navLabel9")]
    m.brandGroup  = m.top.FindNode("brandGroup")
    m.eyebrow      = m.top.FindNode("eyebrow")
    m.sectionTitle = m.top.FindNode("sectionTitle")
    m.sectionSub   = m.top.FindNode("sectionSub")
    m.clockLabel   = m.top.FindNode("clockLabel")
    m.titleAccent  = m.top.FindNode("titleAccent")
    m.hardwareLabel = m.top.FindNode("hardwareLabel")
    m.hardwareSummary = m.top.FindNode("hardwareSummary")
    m.hardwareModel = m.top.FindNode("hardwareModel")
    m.hardwareResolution = m.top.FindNode("hardwareResolution")
    m.hardwareCompat1 = m.top.FindNode("hardwareCompat1")
    m.hardwareCompat2 = m.top.FindNode("hardwareCompat2")
    m.catRow    = m.top.FindNode("catRow")
    m.searchScreen = m.top.FindNode("searchScreen")
    m.liveCatOverlay = m.top.FindNode("liveCatOverlay")
    m.fullPanelSlide = m.top.FindNode("fullPanelSlide")
    m.vodDetailOverlay = m.top.FindNode("vodDetailOverlay")
    m.gridArea  = m.top.FindNode("gridArea")
    m.player    = m.top.FindNode("player")
    m.NAV = [
        { id: "home",    label: "Inicio",     rootCol: 0,     vodCol: 76177 }
        { id: "vivo",    label: "TV en vivo", rootCol: 76175, vodCol: 0 }
        { id: "favs",    label: "Favoritos",  rootCol: 76175, vodCol: 0 }
        { id: "vod",     label: "Películas",  rootCol: 0,     vodCol: 76177 }
        { id: "vod",     label: "Series",     rootCol: 0,     vodCol: 76178 }
        { id: "vod",     label: "Infantil",   rootCol: 0,     vodCol: 76180 }
        { id: "anime",   label: "Anime",      rootCol: 0,     vodCol: 76178 }
        { id: "search",  label: "Buscar",     rootCol: 0,     vodCol: 0 }
        { id: "history", label: "Historial",  rootCol: 0,     vodCol: 0 }
        { id: "settings",label: "Ajustes",    rootCol: 0,     vodCol: 0 }
    ]
    m.VOD_GENRES = [
        { name: "Todas",     tag: "" }
        { name: "Accion", displayName: "Acción",    tag: "Acción" }
        { name: "Drama",     tag: "Drama" }
        { name: "Aventuras", tag: "Aventuras" }
        { name: "Crimen",    tag: "Crimen" }
        { name: "Sci-Fi", displayName: "Ciencia ficción",    tag: "Ciencia ficción" }
        { name: "Comedia",   tag: "Comedia" }
        { name: "Romance",   tag: "Romántico" }
        { name: "Animacion", displayName: "Animación", tag: "Animación" }
        { name: "Familia",   tag: "Familia" }
        { name: "Fantasia", displayName: "Fantasía",  tag: "Fantastico" }
        { name: "Suspenso",  tag: "Suspenso" }
        { name: "Horror",    tag: "Horror" }
        { name: "Misterio",  tag: "Misterio" }
    ]
    m.section     = "vivo"
    m.navIdx      = 1
    m.navCursor   = 1
    m.pendingEnter = false
    m.region      = "nav"
    m.categories  = []
    m.catIdx      = 0
    m.liveCatCursor = 0
    m.savedLiveCatIdx = 1
    m.items       = []
    m.rawItems    = []
    m.gridIdx     = 0
    m.rowOffset   = 0
    m.gridState   = "ready"
    m.previewBtnIdx = 0
    m.fullPanelFavFocus = false
    m.favList     = []
    m.favs        = {}
    m.favs.SetModeCaseSensitive()
    m.favToastTimer = invalid
    m.uiNotice      = ""
    m.uiNoticeTimer = invalid
    m.favoritesPersistenceSuspended = true
    m.favoritesScope = invalid
    m.catCache    = {}
    m.itemCache   = {}
    m.vodCodecCache = CodecCache_Load(true)
    m.codecCacheLoaded = true
    m.vodAudioCache = {}
    m.activeVodCodecKey = ""
    m.codecWarningDlg = invalid
    m.codecPendingIdx = -1
    m.codecPendingSection = -1
    m.codecPendingKey = ""
    m.codecWarningAcceptedKey = ""
    m.errorDetail = ""
    m.catTask     = invalid
    m.itemTask    = invalid
    m.vodPageRequestOwner = invalid
    m.started = false
    m.startupActive = false
    m.startupRecord = invalid
    m.startupTriedCats = {}
    m.startupFallbackUsed = false
    m.startupPlayback = false
    m.pendingLiveSave = invalid
    m.lastSavedSignature = ""
    m.liveSessionChannelId = ""
    m.liveSessionCatId = ""
    m.resumeLiveOnLoad = false
    m.adultPin        = PinLoad()
    m.adultUnlocked   = false
    m.adultPendingIdx = -1
    m.adultPendingCat = -1
    m.pinDlg          = invalid
    m.pinErrorDlg     = invalid
    m.pinMode         = ""
    m.pinEntry1       = ""
    m.pinEntry2       = ""
    m.pinVerifyEntry  = ""
    m.pinResetTimer   = invalid
    m.pinResetDlg     = invalid
    m.pinResetMessage = ""
    m.seriesMode      = false
    m.seriesContentId = ""
    m.seriesPoster    = ""
    m.savedGrid       = invalid
    m.player.ObserveField("state", "OnPlayerState")
    m.player.ObserveField("detectedVideoCodec", "OnDetectedVideoCodec")
    m.player.ObserveField("detectedAudioFormat", "OnDetectedAudioFormat")
    m.player.ObserveField("menuAction", "OnPlayerMenuAction", ["menuActionGeneration", "menuActionOwnerEpoch"])
    m.vodRetainedPauseObserver = m.player.ObserveField("vodRetainedPauseStatus", "OnVodRetainedPauseStatus")
    m.episodeActionObserved = m.player.ObserveField("episodeAction", "OnVodEpisodeAction")
    m.vodNearEndPanel = m.top.FindNode("vodNearEndPanel")
    m.vodNearEndTitle = m.top.FindNode("vodNearEndTitle")
    m.vodNearEndCountdown = m.top.FindNode("vodNearEndCountdown")
    m.vodNearEndPlay = m.top.FindNode("vodNearEndPlay")
    m.vodNearEndCancel = m.top.FindNode("vodNearEndCancel")
    m.vodNearEndHint = m.top.FindNode("vodNearEndHint")
    m.vodNearEndFocus = -1
    if m.vodNearEndPanel <> invalid and m.vodNearEndTitle <> invalid and m.vodNearEndCountdown <> invalid and m.vodNearEndPlay <> invalid and m.vodNearEndCancel <> invalid and m.vodNearEndHint <> invalid
        m.vodNearEndObserver = m.player.ObserveField("vodNextEpisodeNotice", "OnVodNearEndNotice")
        if not m.player.ObserveField("menuOpen", "OnVodNearEndNotice") then m.vodNearEndObserver = false
    end if
    m.closingPlayer = false
    m.liveFullscreen = false
    m.fullPanelMode = ""
    m.fullPanelCursor = 0
    m.fullPanelWaiting = false
    m.fullPanelPositions = {}
    m.fullPanelWidth = 500
    m.fullPanelWidthKey = ""
    m.vodDetailMode = ""
    m.vodDetailItem = invalid
    m.vodDetailData = invalid
    m.vodDetailSeries = invalid
    m.vodDetailSeriesData = invalid
    m.vodDetailEpisodes = []
    m.vodDetailSeasons = []
    m.vodDetailSeasonIdx = 0
    m.vodDetailEpisodeIdx = 0
    m.vodDetailRegion = "play"
    m.vodDetailLoading = false
    m.vodDetailRequestOwner = invalid
    m.vodErrorActive = false
    m.vodErrorFormat = false
    m.vodErrorChoice = 0
    m.vodErrorCode = "VOD-002"
    m.lastVodPlaybackItem = invalid
    m.vodRetrySnapshot = invalid
    m.lastVodPlaybackSeriesMode = false
    m.lastVodPlaybackSeriesId = ""
    m.pinContext = ""
    m.switchingLive = false
    m.recoveryState = "IDLE"
    m.recoveryGeneration = 0
    m.livePreviewOwner = m.top.FindNode("liveScreen")
    m.recoveryTried = {}
    m.recoveryInternal = false
    m.recoveryWasPlaying = false
    m.recoveryRetryUsed = false
    m.recoveryTimer = invalid
    m.watchTimer = invalid
    m.top.hardwareInfo = Hardware_Detect()
    m.vodFilter = VodFilterPref_Load("all")
    m.renderedTiles = []
    m.tileGridSignature = ""
    m.codecProbeTask = invalid
    m.codecResultOwner = invalid
    m.codecProbeTimer = invalid
    m.codecProbeGen = 0
    m.detailProbeTask = invalid
    m.detailProbeGen = 0
    m.workingImageHosts = ["cmscjw.9np35rfp.xyz"]
    m.workingImageHostSet = { "cmscjw.9np35rfp.xyz": true }
    m.deadImageHosts = {}
    m.deadImageHostOrder = []
    RenderHardwareSummary()
    m.top.ObserveField("start", "OnStart")
    m.top.ObserveField("halt",  "OnHalt")
    m.clockTimer = CreateObject("roSGNode", "Timer")
    m.clockTimer.duration = 15
    m.clockTimer.repeat   = true
    m.clockTimer.ObserveField("fire", "OnClockTick")
    m.clockTimer.control  = "start"
    UpdateClock()
    RenderRail()
    RenderHeader()
end sub
function CountStarPress() as Boolean
    now = CreateObject("roDateTime").AsSeconds()
    if m.lastStar = invalid or (now - m.lastStar) > 3
        m.starCount = 1
    else
        m.starCount = m.starCount + 1
    end if
    m.lastStar = now
    if m.starCount < 5 then return false
    m.starCount = 0
    owner = ResolveHomeSignalOwner("showDebug")
    if owner = invalid then return false
    owner.showDebug = true
    return true
end function
sub OnClockTick(event as Object)
    if m.historyArtworkOwner <> invalid and not HistoryArtworkViewCurrent(m.historyArtworkOwner) then RetireHistoryArtwork()
    UpdateClock()
end sub
sub UpdateClock()
    t = CreateObject("roDateTime")
    t.ToLocalTime()
    m.clockLabel.text = FormatClock12h(t)
end sub
sub RefreshHistoryScope(recheckStorage = false as Boolean)
    if m.NAV = invalid then return
    if m.NAV[m.navIdx].id <> "history" then return
    scope = CurrentWatchScope()
    if m.historyArtworkOwner <> invalid and not HistoryArtworkViewCurrent(m.historyArtworkOwner) then RetireHistoryArtwork()
    if scope = m.historyRenderScope
        if not recheckStorage then return
        rows = HistoryItems()
        if scope = CurrentWatchScope()
            snapshot = FormatJson(rows)
            previousSnapshot = m.historyStorageViewSnapshot
            if previousSnapshot = invalid then previousSnapshot = FormatJson(m.rawItems)
            if snapshot = previousSnapshot
                m.historyScopeNeedsReload = false
                return
            end if
            ' Ajustes no debe conservar contenido retirado de la colección.
            if m.historyArtworkOwner <> invalid then RetireHistoryArtwork()
            if m.vodDetailMode <> "" then CloseVodDetail(false)
            if m.player <> invalid and m.player.visible then ClosePlayer(false)
            if scope = CurrentWatchScope()
                m.rawItems = rows
                m.historyStorageViewSnapshot = snapshot
                m.historyScopeNeedsReload = false
                ApplyVodFilter(true)
                if m.items.Count() = 0 and (m.region = "grid" or m.region = "grid_fav" or m.region = "preview")
                    m.region = "nav"
                    m.navCursor = m.navIdx
                    RenderRail()
                end if
                RenderHeader() : RenderGrid()
                return
            end if
        end if
        scope = CurrentWatchScope()
    end if
    m.historyRenderScope = scope
    m.historyScopeNeedsReload = true
    m.historyStorageViewSnapshot = invalid
    m.rawItems = []
    m.items = []
    m.gridIdx = 0
    m.rowOffset = 0
    m.gridState = "empty"
    if m.vodDetailMode <> "" then CloseVodDetail(false)
    if m.player <> invalid and m.player.visible then ClosePlayer(false)
    m.vodDetailItem = invalid
    m.vodDetailData = invalid
    m.vodDetailSeries = invalid
    m.vodDetailSeriesData = invalid
    m.lastVodPlaybackItem = invalid
    m.vodRetrySnapshot = invalid
    m.vodErrorActive = false
    m.vodErrorDetail = invalid
    if recheckStorage
        rows = HistoryItems()
        if scope = CurrentWatchScope()
            m.rawItems = rows
            m.historyStorageViewSnapshot = FormatJson(rows)
            m.historyScopeNeedsReload = false
            ApplyVodFilter(false)
            if m.items.Count() = 0 and (m.region = "grid" or m.region = "grid_fav" or m.region = "preview")
                m.region = "nav"
                m.navCursor = m.navIdx
                RenderRail()
            end if
            RenderHeader() : RenderCategories()
        end if
    end if
    RenderGrid()
end sub
sub OnStart(event as Object)
    if event.GetData() <> true then return
    if m.started
        if m.catalogContextNeedsReload = true
            FavLoad(true)
            m.catalogContextNeedsReload = false
            m.top.sessionRenewed = false
            LoadCategoriesForSection()
            return
        end if
        if m.historyScopeNeedsReload = true and m.NAV[m.navIdx].id = "history"
            m.top.sessionRenewed = false
            LoadCategoriesForSection()
            return
        end if
        if m.top.sessionRenewed
            m.top.sessionRenewed = false
            if m.retryColumns = true and m.NAV[m.navIdx].id = "vivo"
                LoadCategoriesForSection(true)
            end if
        end if
        return
    end if
    m.started = true
    FavLoad(true)
    m.startupRecord = LastLiveLoad()
    m.catalogContextNeedsReload = false
    m.top.SetFocus(true)
    m.region = "grid"
    m.startupActive = true
    m.startupTriedCats = {}
    LoadCategoriesForSection()
end sub
sub OnHalt(event as Object)
    if event.GetData() <> true then return
    if m.historyArtworkOwner <> invalid then RetireHistoryArtwork()
    ClosePlayer(false)
end sub
function IsVodFavoriteShelf() as Boolean
    if m.NAV = invalid or m.navIdx < 0 or m.navIdx >= m.NAV.Count() then return false
    if m.NAV[m.navIdx].id <> "favs" or m.categories = invalid then return false
    if m.catIdx < 0 or m.catIdx >= m.categories.Count() then return false
    kind = m.categories[m.catIdx].favoriteKind
    return kind = "movie" or kind = "series"
end function
function IsVodSection(id as String) as Boolean
    if id = "favs" and m.categories <> invalid and m.catIdx <> invalid
        if m.catIdx >= 0 and m.catIdx < m.categories.Count()
            if m.categories[m.catIdx].favoriteKind <> invalid then return IsVodFavoriteShelf()
        end if
    end if
    return id = "home" or id = "vod" or id = "anime"
end function
function IsLiveSection(id as String) as Boolean
    if id = "favs" and m.categories <> invalid and m.catIdx <> invalid
        if m.catIdx >= 0 and m.catIdx < m.categories.Count()
            if m.categories[m.catIdx].favoriteKind <> invalid then return not IsVodFavoriteShelf()
        end if
    end if
    return id = "vivo" or id = "favs"
end function
function PreviewBtnCount() as Integer
    if m.NAV[m.navIdx].id = "vivo" then return 3
    return 2
end function
sub SetGridError(context as String, detail as Dynamic)
    section = "Catálogo"
    if context = "columns" then section = "Categorías"
    if context = "channelList" then section = "Canales"
    if context = "itemData" then section = "Detalles"
    if context = "search" then section = "Búsqueda"

    code = ""
    if Type(detail) = "String" or Type(detail) = "roString" then code = detail
    ' Mostrar sólo códigos HTTP reconocidos, nunca texto arbitrario del proveedor.
    serverFailure = false
    for each known in ["http_500","http_501","http_502","http_503","http_504","http_505","http_506","http_507","http_508","http_510","http_511"]
        if code = known then serverFailure = true : exit for
    end for
    message = "No se pudo cargar. Vuelve a intentarlo."
    if code = "settings_interrupted"
        message = "Se canceló la carga al abrir Ajustes. Vuelve a intentarlo."
    else if code = "missing_url" or code = "operation_unavailable"
        message = "Servicio no disponible. Vuelve a intentarlo más tarde."
    else if code = "transport_error" or code = "no_response" or code = "timeout_11s" or code = "timeout_20s"
        message = "El servicio no respondió. Revisa tu conexión y vuelve a intentarlo."
    else if code = "async_request_failed"
        message = "No se pudo iniciar la solicitud. Revisa tu conexión y vuelve a intentarlo."
    else if code = "unexpected_event" or code = "non_json_response" or code = "invalid_response" or code = "invalid_list"
        message = "El servicio devolvió datos inválidos. Vuelve a intentarlo más tarde."
    else if context = "filter" and code = "catalog_identity_unavailable"
        message = "No se pudo verificar el contexto del catálogo. Vuelve a intentarlo."
    else if context = "filter" and code = "catalog_owner_unavailable"
        message = "No se pudo preparar la consulta del catálogo. Vuelve a intentarlo."
    else if context = "filter" and code = "catalog_observer_unavailable"
        message = "No se pudo habilitar la respuesta del catálogo. Vuelve a intentarlo."
    else if context = "filter" and code = "catalog_start_unavailable"
        message = "No se pudo iniciar la consulta del catálogo. Vuelve a intentarlo."
    else if code = "context_changed"
        message = "La solicitud ya no corresponde a esta vista. Vuelve a intentarlo."
        if context = "filter"
            stage = ""
            reason = m.vodPageIdentityMismatch
            if reason = "ticket" then stage = "solicitud"
            if reason = "identity" then stage = "vista"
            if reason = "identity_page-type" then stage = "tipo de página"
            if reason = "identity_page-value" then stage = "página no válida"
            if reason = "identity_nav-missing" then stage = "navegación sin inicializar"
            if reason = "identity_categories-missing" then stage = "categorías sin inicializar"
            if reason = "identity_nav-index" then stage = "posición de navegación"
            if reason = "identity_category-index" then stage = "posición de categoría"
            if reason = "identity_section" then stage = "sección no aplicable"
            if reason = "identity_series" then stage = "vista de episodios"
            if reason = "identity_local" then stage = "vista local"
            if reason = "identity_technical" then stage = "contexto técnico no disponible"
            if reason = "identity_tag" then stage = "categoría no válida"
            if reason = "nav-index" then stage = "selección de navegación"
            if reason = "category-index" then stage = "selección de categoría"
            if reason = "section" then stage = "sección"
            if reason = "column" then stage = "catálogo"
            if reason = "category" then stage = "categoría"
            if reason = "page" then stage = "página"
            if reason = "scope" then stage = "ámbito local"
            if reason = "provider" then stage = "contexto técnico"
            if reason = "cache" then stage = "caché"
            if stage <> "" then message = "La solicitud ya no corresponde a esta vista (" + stage + "). Vuelve a intentarlo."
            m.vodPageIdentityMismatch = invalid
        end if
    else if serverFailure
        message = "El servicio devolvió un error HTTP " + Right(code,3) + ". Vuelve a intentarlo más tarde."
    else if code = "http_401" or code = "http_403"
        message = "El servicio no permitió el acceso. Verifica tu sesión."
    end if
    m.errorDetail = section + ": " + message
    if context = "filter" and m.vodPageProbeFailure <> invalid
        if m.vodPageProbeFailure <> ""
            m.errorDetail += Chr(10)+"Diag "+m.vodPageProbeFailure
        end if
        m.vodPageProbeFailure = invalid
    end if
    m.gridErrorScope = context
    m.gridState = "error"
    RenderGrid()
end sub
sub LoadCategoriesForSection(retrying = false as Boolean)
    m.liveColumnsPartial = false
    m.liveItemsPartial = false
    m.retryColumns = false
    m.columnsRetried = retrying
    if m.catTask <> invalid then m.catTask.control = "STOP"
    m.catTask = invalid
    m.activeColumnCatalogContext = invalid
    m.seriesMode      = false
    m.seriesContentId = ""
    m.savedGrid       = invalid
    nav = m.NAV[m.navIdx]
    if nav.id = "favs"
        m.categories = [{name:"Canales",favoriteKind:"live"},{name:"Películas",favoriteKind:"movie"},{name:"Series",favoriteKind:"series"}]
        m.catIdx = 0
        if m.favoriteShelfScope <> invalid and m.favoriteShelfScope = CurrentWatchScope() and m.favoriteShelfIndex <> invalid
            if m.favoriteShelfIndex >= 0 and m.favoriteShelfIndex < m.categories.Count() then m.catIdx = m.favoriteShelfIndex
        end if
        m.liveCatCursor = 0
        LoadFavoriteShelf()
        return
    end if
    if nav.id = "history"
        if m.historyArtworkOwner <> invalid then RetireHistoryArtwork()
        m.historyRenderScope = CurrentWatchScope()
        m.historyScopeNeedsReload = false
        m.categories = []
        m.rawItems   = HistoryItems()
        m.historyStorageViewSnapshot = FormatJson(m.rawItems)
        ApplyVodFilter(false)
        RenderHeader() : RenderCategories() : RenderGrid()
        MaybeEnterPending()
        StartHistoryArtworkHydration()
        return
    end if
    if nav.id = "search"
        m.categories = []
        if not RestoreSearchNavigation()
            if m.searchViewScopeBound = true and SearchViewContextChanged()
                m.searchQuery = ""
                m.lastSearch = invalid
                m.searchViewScopeBound = false
                m.searchViewCatalogContext = invalid
            end if
            m.rawItems = [] : m.items = []
            m.gridIdx = 0 : m.rowOffset = 0
            m.gridState = "empty"
            m.searchQuery = ""
            m.region = "search_entry"
            m.pendingEnter = false
        end if
        RenderHeader() : RenderCategories() : RenderGrid()
        return
    end if
    if nav.id = "settings"
        m.categories = []
        m.items = []
        m.gridState = "empty"
        RenderHeader() : RenderCategories() : RenderGrid()
        return
    end if
    if nav.id = "home"
        m.categories = [{name:"Continuar viendo",homeShelf:"continue",tag:""},{name:"Explorar catálogo",homeShelf:"explore",tag:""},{name:"Vistos recientemente",homeShelf:"recent",tag:""}]
        overview = BuildHomeOverviewRows()
        for each row in overview
            if row.kind = "favorite-movie" or row.kind = "favorite-series" or row.kind = "recent-live"
                m.categories.Push({name:row.label,homeShelf:row.kind,tag:""})
            end if
        end for
        if overview.Count() > 0
            m.categories.Push({name:"Inicio",homeShelf:"overview",tag:""})
            m.catIdx = m.categories.Count()-1
            LoadHomeOverviewShelf(overview)
            return
        end if
        m.homeOverview = invalid
        m.homeOverviewReturn = invalid
        m.catIdx = 1
        RenderHeader() : RenderCategories()
        LoadItemsForCurrentCategory()
        return
    end if
    if IsVodSection(nav.id)
        m.categories = m.VOD_GENRES
        m.catIdx = Tern(nav.id = "anime", 8, 0)
        RenderHeader() : RenderCategories()
        LoadItemsForCurrentCategory()
        return
    end if
    cachedCategories = invalid
    if not retrying then cachedCategories = ReadLiveCatalogCacheEntry(m.catCache, nav.id, "categories", CreateObject("roDateTime").AsSeconds())
    canReuseCategories = cachedCategories <> invalid
    if canReuseCategories and nav.id = "vivo"
        ' Favoritos es local; no sustituye un catálogo remoto vacío al regresar.
        canReuseCategories = cachedCategories.Count() > 0 and (cachedCategories.Count() > 1 or not IsFavCat(cachedCategories[0]))
    end if
    if canReuseCategories
        m.categories = cachedCategories
        RefreshFavCategoryLabel()
        if nav.id = "vivo" and m.startupActive
            BeginLiveStartup()
            return
        end if
        if nav.id = "vivo"
            m.catIdx = m.savedLiveCatIdx
            if m.catIdx < 0 or m.catIdx >= m.categories.Count() then m.catIdx = Tern(m.categories.Count() > 1, 1, 0)
            if IsFavCat(m.categories[m.catIdx]) and m.favList.Count() = 0 and m.categories.Count() > 1 then m.catIdx = 1
        else
            m.catIdx = 0
        end if
        m.liveCatCursor = m.catIdx
        RenderHeader() : RenderCategories()
        LoadItemsForCurrentCategory()
        return
    end if
    m.gridState = "loading"
    RenderHeader() : RenderCategories() : RenderGrid()
    m.catTask = Api_OpTask("columns", { columnId: nav.rootCol })
    if m.catTask = invalid
        SetGridError("columns", "operation_unavailable") : return
    end if
    columnsTask = m.catTask
    responseObserved = columnsTask.ObserveField("rawResp", "OnCategoriesResp")
    errorObserved = columnsTask.ObserveField("error", "OnCategoriesError")
    catalogContext = invalid
    if nav.id = "vivo" then catalogContext = CurrentPortalCatalogContext()
    if nav.id = "vivo" and (responseObserved <> true or errorObserved <> true or catalogContext = invalid)
        m.catTask = invalid
        columnsTask.UnobserveField("rawResp")
        columnsTask.UnobserveField("error")
        columnsTask.control = "STOP"
        SetGridError("columns", "operation_unavailable")
        return
    end if
    m.activeColumnCatalogContext = catalogContext
    columnsTask.control = "RUN"
end sub
function LiveCategoryArray(value as Dynamic) as Boolean
    if Type(value) <> "roArray" then return false
    for each category in value
        if Type(category) <> "roAssociativeArray" then return false
    end for
    return true
end function
function ResolveLiveCatalogAdmission(data as Dynamic, listFields as Object) as Object
    ' Categorías y canales comparten la admisión de sus aliases. El resultado
    ' no decide foco, inicio, caché, mensajes ni estado del renderer.
    if Type(data) <> "roAssociativeArray" then return {state:"invalid", detail:"invalid_response"}
    explicitEmpty = false
    partial = invalid
    for each key in listFields
        candidate = data[key]
        if Type(candidate) = "roArray"
            if candidate.Count() = 0
                explicitEmpty = true
            else
                rows = []
                for each row in candidate
                    if Type(row) = "roAssociativeArray"
                        if CatalogRowLocalScopeAllowed(row) then rows.Push(row)
                    end if
                end for
                ' Filtrar ámbitos ajenos no es un error de transporte. Una
                ' lista sólo contradictoria/malformada nunca prueba vacío.
                if rows.Count() > 0
                    if LiveCategoryArray(candidate)
                        return {state:"complete", detail:"", rows:rows}
                    else if partial = invalid
                        partial = {state:"partial", detail:"invalid_list", rows:rows}
                    end if
                end if
            end if
        end if
    end for
    ' Conservar la prioridad histórica de cualquier alias completo no vacío.
    if partial <> invalid then return partial
    if explicitEmpty then return {state:"complete", detail:"", rows:[]}
    return {state:"invalid", detail:"invalid_list"}
end function
function TakeLiveColumnsTask(event as Object) as Boolean
    if m.catTask = invalid or not m.catTask.IsSameNode(event.GetRoSGNode()) then return false
    if m.NAV[m.navIdx].id <> "vivo" then return false
    owner = m.catTask
    context = m.activeColumnCatalogContext
    m.catTask = invalid
    m.activeColumnCatalogContext = invalid
    owner.UnobserveField("rawResp")
    owner.UnobserveField("error")
    if context = invalid or context <> CurrentPortalCatalogContext()
        ' El proveedor retirado no puede publicar categorías ni renovar sesión.
        m.categories = [] : m.items = []
        m.catCache = {} : m.itemCache = {}
        m.catCacheOrder = [] : m.itemCacheOrder = []
        m.liveCatalogCacheStamps = invalid
        m.gridIdx = 0 : m.rowOffset = 0 : m.catIdx = 0
        m.liveColumnsPartial = false : m.liveItemsPartial = false
        SetGridError("columns", "context_changed")
        return false
    end if
    return true
end function
sub OnCategoriesResp(event as Object)
    if not TakeLiveColumnsTask(event) then return
    raw = event.GetData()
    status = {renewing: false}
    data = Api_ParseOp(raw, status)
    if data = invalid
        m.retryColumns = status.renewing and not m.columnsRetried
        SetGridError("columns", "invalid_response")
        return
    end if
    admission = ResolveLiveCatalogAdmission(data, ["childColumnList", "list"])
    if admission.state = "invalid"
        SetGridError("columns", admission.detail)
        return
    end if
    cats = admission.rows
    m.liveColumnsPartial = admission.state = "partial"
    nav = m.NAV[m.navIdx]
    if nav.id = "vivo" then cats = InjectFavCategory(cats)
    if not m.liveColumnsPartial
        m.catCacheOrder = RememberLiveCatalogCacheEntry(m.catCache, m.catCacheOrder, nav.id, cats, 4, "categories", CreateObject("roDateTime").AsSeconds())
    end if
    m.categories = cats
    RefreshFavCategoryLabel()
    if nav.id = "vivo" and m.startupActive
        BeginLiveStartup()
        return
    end if
    m.catIdx = Tern(nav.id = "vivo", m.savedLiveCatIdx, 0)
    if m.catIdx < 0 or m.catIdx >= cats.Count() then m.catIdx = Tern(nav.id = "vivo" and cats.Count() > 1, 1, 0)
    if nav.id = "vivo" and cats.Count() > 1 and IsFavCat(cats[m.catIdx]) and m.favList.Count() = 0 then m.catIdx = 1
    m.liveCatCursor = m.catIdx
    RenderHeader() : RenderCategories()
    LoadItemsForCurrentCategory()
end sub
sub OnCategoriesError(event as Object)
    if not TakeLiveColumnsTask(event) then return
    if Api_LicenseGone(event.GetData()) then return
    SetGridError("columns", event.GetData())
end sub
sub LoadFavoriteShelf()
    if m.favoritesScope <> CurrentWatchScope() then FavLoad(true)
    RetireCatalogItemTask()
    m.vodCacheActiveKey = invalid
    m.vodLoadingMore = false
    m.vodTotal = invalid
    m.vodPage = 0
    m.pendingVodPage = invalid
    m.gridIdx = 0 : m.rowOffset = 0
    kind = m.categories[m.catIdx].favoriteKind
    m.favoriteShelfScope = CurrentWatchScope()
    m.favoriteShelfIndex = m.catIdx
    if m.pendingEnter = true
        m.pendingEnter = false
        m.region = "cats"
    end if
    RenderRail()
    if kind = "live"
        m.rawItems = []
        m.items = FavItems()
        m.gridState = Tern(m.items.Count() > 0, "ready", "empty")
        if m.player.visible and m.items.Count() = 0 and not m.liveFullscreen then ClosePlayer()
        if m.player.visible and SafeStr(m.player.channelCode) <> ""
            for i = 0 to m.items.Count() - 1
                if SafeStr(m.items[i].channelCode) = SafeStr(m.player.channelCode) then m.gridIdx = i : exit for
            end for
        end if
        EnsureLiveChannelVisible()
    else
        if m.player.visible then ClosePlayer(false)
        m.rawItems = FavoriteVodRows(kind)
        m.items = []
        ApplyVodFilter(false)
    end if
    m.tileGridSignature = ""
    RenderHeader() : RenderCategories() : RenderGrid()
    MaybeEnterPending()
end sub

function IsHomeShelf(shelf = "continue" as String) as Boolean
    if m.NAV = invalid or m.navIdx < 0 or m.navIdx >= m.NAV.Count() then return false
    if m.NAV[m.navIdx].id <> "home" or m.categories = invalid then return false
    if m.catIdx < 0 or m.catIdx >= m.categories.Count() then return false
    marker = m.categories[m.catIdx].homeShelf
    if shelf = "favorites" then return marker = "favorite-movie" or marker = "favorite-series"
    if shelf = "history" then return marker = "continue" or marker = "recent"
    if shelf = "local" then return marker = "continue" or marker = "recent" or marker = "favorite-movie" or marker = "favorite-series" or marker = "recent-live" or marker = "overview"
    return marker = shelf
end function

function HomeFavoriteKind() as String
    if IsHomeShelf("favorite-movie") then return "movie"
    if IsHomeShelf("favorite-series") then return "series"
    return ""
end function

sub LoadHomeFavoriteShelf()
    RetireCatalogItemTask()
    m.vodCacheActiveKey = invalid
    m.vodLoadingMore = false
    m.vodTotal = invalid
    m.vodPage = 0
    m.pendingVodPage = invalid
    scope = CurrentWatchScope()
    kind = HomeFavoriteKind()
    rows = []
    if IsWatchScope(scope) and kind <> ""
        if m.favoritesScope <> scope then FavLoad(true)
        rows = FavoriteVodRows(kind)
    end if
    if scope <> CurrentWatchScope() then rows = []
    keepSelection = IsWatchScope(scope) and m.homeFavoriteScope = scope and m.homeFavoriteKind = kind
    m.homeFavoriteScope = scope
    m.homeFavoriteKind = kind
    m.rawItems = rows
    ApplyVodFilter(keepSelection)
    m.tileGridSignature = ""
    RenderHeader() : RenderCategories() : RenderGrid()
    MaybeEnterPending()
end sub

function IsCurrentHomeFavoriteItem(item as Object) as Boolean
    scope = CurrentWatchScope()
    if not IsWatchScope(scope) or m.homeFavoriteScope <> scope then return false
    kind = HomeFavoriteKind()
    if kind = "" or m.homeFavoriteKind <> kind or VodFavoriteKind(item) <> kind then return false
    key = VodFavoriteKey(item)
    if key = "" then return false
    matches = 0
    for each row in FavoriteVodRows(kind)
        if VodFavoriteKey(row) = key then matches++
    end for
    return matches = 1 and CurrentWatchScope() = scope
end function

function HomeContinueWatchingRows() as Object
    scope = CurrentWatchScope()
    if not IsWatchScope(scope) then return []
    rows = ProjectHomeContinueWatching(HistoryItems(), ReadVodWatchSnapshot(), scope, IsAvailableVodSeasonRow)
    if CurrentWatchScope() <> scope then return []
    return rows
end function

sub LoadHomeContinueShelf(rows = invalid as Dynamic)
    RetireCatalogItemTask()
    m.vodCacheActiveKey = invalid
    m.vodLoadingMore = false
    m.vodTotal = invalid
    m.vodPage = 0
    m.pendingVodPage = invalid
    scope = CurrentWatchScope()
    if rows = invalid then rows = HomeContinueWatchingRows()
    if scope <> CurrentWatchScope() then rows = []
    for each row in rows
        if row._homeContinueScope <> scope
            rows = []
            exit for
        end if
    end for
    ' No conservar la selección de un catálogo remoto ni de otro contexto.
    keepSelection = m.homeContinueScope <> invalid and m.homeContinueScope = scope
    m.homeContinueScope = scope
    m.rawItems = rows
    ApplyVodFilter(keepSelection)
    m.tileGridSignature = ""
    RenderHeader() : RenderCategories() : RenderGrid()
    MaybeEnterPending()
end sub

function IsCurrentHomeContinueItem(item as Object) as Boolean
    if item._homeContinueScope = invalid or item._homeContinueScope <> CurrentWatchScope() then return false
    parent = HomeHistoryVodParent(item)
    if parent = invalid then return false
    for each row in HomeContinueWatchingRows()
        if HomeHistoryVodContentId(row) = HomeHistoryVodContentId(item) and HomeHistoryVodParent(row) = parent then return true
    end for
    return false
end function

sub OpenHomeContinueItem(item as Object)
    if IsCurrentHomeContinueItem(item)
        OpenVodDetail(item)
    else
        LoadHomeContinueShelf()
    end if
end sub

function HomeRecentWatchingRows() as Object
    scope = CurrentWatchScope()
    if not IsWatchScope(scope) then return []
    rows = ProjectHomeRecentWatching(HistoryItems(), scope, IsAvailableVodSeasonRow)
    if CurrentWatchScope() <> scope then return []
    return rows
end function

sub LoadHomeRecentShelf()
    RetireCatalogItemTask()
    m.vodCacheActiveKey = invalid
    m.vodLoadingMore = false
    m.vodTotal = invalid
    m.vodPage = 0
    m.pendingVodPage = invalid
    scope = CurrentWatchScope()
    rows = HomeRecentWatchingRows()
    if scope <> CurrentWatchScope() then rows = []
    keepSelection = m.homeRecentScope <> invalid and m.homeRecentScope = scope
    m.homeRecentScope = scope
    m.rawItems = rows
    ApplyVodFilter(keepSelection)
    m.tileGridSignature = ""
    RenderHeader() : RenderCategories() : RenderGrid()
    MaybeEnterPending()
end sub

function IsCurrentHomeRecentItem(item as Object) as Boolean
    if item._historyScope = invalid or item._historyScope <> CurrentWatchScope() then return false
    parent = HomeHistoryVodParent(item)
    if parent = invalid then return false
    for each row in HomeRecentWatchingRows()
        if HomeHistoryVodContentId(row) = HomeHistoryVodContentId(item) and HomeHistoryVodParent(row) = parent then return true
    end for
    return false
end function

sub OpenHomeRecentItem(item as Object)
    if IsCurrentHomeRecentItem(item)
        OpenVodDetail(item)
    else
        LoadHomeRecentShelf()
    end if
end sub

sub LoadHomeRecentLiveShelf()
    RetireCatalogItemTask()
    m.vodCacheActiveKey = invalid
    m.vodLoadingMore = false
    m.vodTotal = invalid
    m.vodPage = 0
    m.pendingVodPage = invalid
    scope = CurrentWatchScope()
    rows = HomeRecentLiveRows()
    if scope <> CurrentWatchScope() then rows = []
    previous = invalid
    keep = IsWatchScope(scope) and scope = m.homeRecentLiveScope
    if keep and m.gridIdx >= 0 and m.gridIdx < m.items.Count()
        previous = m.items[m.gridIdx]
        if previous._historyLiveConfirmed <> true then previous = invalid
    end if
    m.homeRecentLiveScope = scope
    m.rawItems = rows
    m.items = rows
    m.gridIdx = ResolveCatalogSelection(rows,previous,m.gridIdx,keep and previous <> invalid,true,ItemCode)
    m.rowOffset = 0
    m.gridState = Tern(rows.Count() > 0,"ready","empty")
    m.tileGridSignature = ""
    RenderHeader() : RenderCategories() : RenderGrid()
    MaybeEnterPending()
end sub

sub OpenHomeRecentLiveItem(idx as Integer)
    scope = CurrentWatchScope()
    if idx < 0 or idx >= m.items.Count() then return
    selected = m.items[idx]
    if not IsWatchScope(scope) or m.homeRecentLiveScope <> scope or selected._historyScope <> scope
        LoadHomeRecentLiveShelf()
        return
    end if
    for each candidate in HomeRecentLiveRows()
        if candidate.channelCode = selected.channelCode and candidate._historyColumnId = selected._historyColumnId and candidate.id = selected.id and scope = CurrentWatchScope()
            m.items[idx] = candidate
            PlayLiveItem(idx,true)
            return
        end if
    end for
    LoadHomeRecentLiveShelf()
end sub

function CurrentVodPageCacheKey(identity = invalid as Dynamic) as Dynamic
    ' La persistencia local no identifica la configuración técnica.
    if identity = invalid
        scope = CurrentWatchScope()
        if not IsWatchScope(scope) then return invalid
        catalogContext = CurrentPortalCatalogContext()
        if catalogContext = invalid then return invalid
        if m.NAV = invalid or m.categories = invalid then return invalid
        if m.navIdx < 0 or m.navIdx >= m.NAV.Count() or m.catIdx < 0 or m.catIdx >= m.categories.Count() then return invalid
        nav = m.NAV[m.navIdx]
        if nav.id = "favs" then return invalid
        if not IsVodSection(nav.id) or m.seriesMode = true then return invalid
        if nav.id = "home" and IsHomeShelf("local") then return invalid
        identity = {scope:scope,catalogContext:catalogContext,sectionId:nav.id,columnId:nav.vodCol,tag:m.categories[m.catIdx].tag}
    end if
    ' Una identidad ya capturada no consulta de nuevo el registro ni el Portal.
    if not IsWatchScope(identity.scope) or identity.catalogContext = invalid then return invalid
    tag = identity.tag
    if Type(tag) <> "String" and Type(tag) <> "roString" then return invalid
    if Len(tag) > 128 or identity.columnId = invalid then return invalid
    return FormatJson([identity.scope,identity.catalogContext,identity.sectionId,identity.columnId,tag])
end function

function VodCacheFocusId(row as Dynamic) as String
    if Type(row) <> "roAssociativeArray" then return ""
    kind = LCase(Type(row.contentId))
    if kind <> "string" and kind <> "rostring" and kind <> "integer" and kind <> "roint" and kind <> "longinteger" and kind <> "rolonginteger" then return ""
    id = SafeStr(row.contentId)
    if not WatchContextId(id) then return ""
    return id
end function

function UniqueVodCacheFocusIndex(rows as Dynamic, contentId as String) as Integer
    if Type(rows) <> "roArray" or contentId = "" then return -1
    found = -1
    for i = 0 to rows.Count() - 1
        if VodCacheFocusId(rows[i]) = contentId
            if found >= 0 then return -1
            found = i
        end if
    end for
    return found
end function

sub RememberVodCacheFocus()
    if m.vodCacheActiveKey = invalid or m.vodPageCache = invalid or m.vodCacheFocusRestoring = true then return
    key = CurrentVodPageCacheKey()
    if key = invalid or key <> m.vodCacheActiveKey then return
    entry = m.vodPageCache[key]
    if entry = invalid or entry.key <> key then return
    if m.items = invalid or m.gridIdx < 0 or m.gridIdx >= m.items.Count() then return
    id = VodCacheFocusId(m.items[m.gridIdx])
    if UniqueVodCacheFocusIndex(m.items,id) <> m.gridIdx or UniqueVodCacheFocusIndex(m.rawItems,id) < 0
        entry.focusId = invalid
        entry.focusOffset = 0
        return
    end if
    entry.focusId = id
    entry.focusOffset = m.rowOffset
end sub

function HasCurrentVodCacheFocus() as Boolean
    if m.vodCacheActiveKey = invalid or m.vodPageCache = invalid then return false
    key = CurrentVodPageCacheKey()
    if key = invalid or key <> m.vodCacheActiveKey then return false
    entry = m.vodPageCache[key]
    if entry = invalid or entry.key <> key or entry.focusId = invalid then return false
    if m.items = invalid or m.gridIdx < 0 or m.gridIdx >= m.items.Count() then return false
    return UniqueVodCacheFocusIndex(m.items,entry.focusId) = m.gridIdx and UniqueVodCacheFocusIndex(m.rawItems,entry.focusId) >= 0
end function

sub RememberVodPageCache(key as Dynamic, now as Integer)
    if key = invalid or key <> CurrentVodPageCacheKey() then return
    cachedPage% = PositiveVodCatalogInteger(m.vodPage)
    if cachedPage% < 1 or m.rawItems = invalid then return
    if m.rawItems.Count() = 0 or m.rawItems.Count() > 128 then return
    cacheTotal = invalid
    if m.vodTotal <> invalid
        total% = PositiveVodCatalogInteger(m.vodTotal)
        if total% < 1 or m.rawItems.Count() > total% then return
        cacheTotal = total%
    end if
    ' Instantánea independiente y limitada al contrato de presentación.
    ' Una fila no proyectable deja intacta la última respuesta válida.
    projected = []
    for each row in m.rawItems
        item = VodCacheMetadataRow(row, false)
        if item = invalid or item.Count() = 0 then return
        projected.Push(item)
    end for
    encoded = FormatJson(projected)
    if Type(encoded) <> "String" and Type(encoded) <> "roString" then return
    if Len(encoded) > 131072 then return
    if m.vodPageCache = invalid
        m.vodPageCache = {}
        m.vodPageCache.SetModeCaseSensitive()
    end if
    previous = m.vodPageCache[key]
    entry = {key:key, storedAt:now, page:cachedPage%, total:cacheTotal, rowsJson:encoded}
    if previous <> invalid and previous.key = key
        entry.focusId = previous.focusId
        entry.focusOffset = previous.focusOffset
    end if
    m.vodCacheActiveKey = key
    m.vodPageCacheOrder = StoreCatalogCacheEntry(m.vodPageCache, m.vodPageCacheOrder, key, entry, 4)
end sub

sub MarkVodCacheRetry(key as Dynamic, page as Dynamic)
    if key = invalid or m.vodPageCache = invalid or key <> CurrentVodPageCacheKey() then return
    retryPage% = PositiveVodCatalogInteger(page)
    if retryPage% < 1 then return
    entry = m.vodPageCache[key]
    if entry = invalid or entry.key <> key then return
    cachedPage% = PositiveVodCatalogInteger(entry.page)
    if cachedPage% < 1 or cachedPage% <> PositiveVodCatalogInteger(m.vodPage) or retryPage% <> cachedPage% + 1 then return
    ' Conservar el tiempo de la última respuesta válida; cancelar no renueva caché.
    entry.retryPage = retryPage%
    RememberVodCacheFocus()
end sub

function RestoreVodPageCache(now as Integer) as Boolean
    if m.itemTask <> invalid or m.vodPageRequestOwner <> invalid or m.vodPageCache = invalid then return false
    key = CurrentVodPageCacheKey()
    if key = invalid then return false
    entry = m.vodPageCache[key]
    if entry = invalid or entry.key <> key then return false
    ' El reloj de pared puede retroceder; en ese caso se descarta la entrada.
    if now < entry.storedAt or now - entry.storedAt >= 120
        m.vodPageCache.Delete(key)
        return false
    end if
    rows = ParseJson(entry.rowsJson)
    if Type(rows) <> "roArray" or rows.Count() = 0 then return false
    savedFocus = SafeStr(entry.focusId)
    savedOffset = entry.focusOffset
    m.vodCacheActiveKey = key
    m.vodCacheFocusRestoring = true
    m.rawItems = rows
    m.items = []
    m.gridIdx = 0
    m.rowOffset = 0
    m.vodPage = entry.page
    m.vodTotal = entry.total
    m.vodAutoFetchCount = 0
    m.vodFailedPage = invalid
    retryPage% = PositiveVodCatalogInteger(entry.retryPage)
    cachedPage% = PositiveVodCatalogInteger(entry.page)
    if retryPage% > 0 and cachedPage% > 0 and retryPage% = cachedPage% + 1 then m.vodFailedPage = retryPage%
    m.pendingVodPage = invalid
    m.vodRetryInFlight = false
    ' Aplicar el filtro actual sin reentrar la paginación durante la restauración.
    m.vodLoadingMore = true
    ApplyVodFilter(false)
    selected = UniqueVodCacheFocusIndex(m.items,savedFocus)
    if selected >= 0 and UniqueVodCacheFocusIndex(m.rawItems,savedFocus) >= 0
        m.gridIdx = selected
        rowsVisible = VisRows()
        columns = GRID_COLS()
        maxOffset = Int((m.items.Count() - 1) / columns) - rowsVisible + 1
        if maxOffset < 0 then maxOffset = 0
        if Type(savedOffset) = "Integer" or Type(savedOffset) = "roInt" then m.rowOffset = savedOffset
        if m.rowOffset < 0 then m.rowOffset = 0
        if m.rowOffset > maxOffset then m.rowOffset = maxOffset
        EnsureRowVisible()
    else
        m.gridIdx = 0
        m.rowOffset = 0
    end if
    m.vodCacheFocusRestoring = false
    RememberVodCacheFocus()
    m.vodLoadingMore = false
    RenderHeader() : RenderGrid()
    MaybeEnterPending()
    return true
end function

function CurrentVodPageIdentity(page as Dynamic, reason = invalid as Dynamic) as Dynamic
    if reason <> invalid then reason.probeIn = CatalogPageProbeCode(page)
    failure = ""
    canonicalPage% = PositiveVodCatalogInteger(page)
    if not IsVodCatalogIntegerType(Type(page))
        failure = "identity_page-type"
    else if canonicalPage% < 1
        failure = "identity_page-value"
    else if m.NAV = invalid
        failure = "identity_nav-missing"
    else if m.categories = invalid
        failure = "identity_categories-missing"
    else if m.navIdx < 0 or m.navIdx >= m.NAV.Count()
        failure = "identity_nav-index"
    else if m.catIdx < 0 or m.catIdx >= m.categories.Count()
        failure = "identity_category-index"
    else
        nav = m.NAV[m.navIdx]
        cat = m.categories[m.catIdx]
        if nav.id = "favs" or not IsVodSection(nav.id)
            failure = "identity_section"
        else if m.seriesMode = true
            failure = "identity_series"
        else if nav.id = "home" and IsHomeShelf("local")
            failure = "identity_local"
        else
            catalogContext = CurrentPortalCatalogContext()
            if catalogContext = invalid
                failure = "identity_technical"
            else if Type(cat.tag) <> "String" and Type(cat.tag) <> "roString"
                failure = "identity_tag"
            end if
        end if
    end if
    if reason <> invalid then reason.code = failure
    if failure <> "" then return invalid
    identity = {navIndex:m.navIdx,categoryIndex:m.catIdx,sectionId:nav.id,columnId:nav.vodCol,tag:cat.tag,page:canonicalPage%,scope:CurrentWatchScope(),catalogContext:catalogContext}
    identity.cacheKey = CurrentVodPageCacheKey(identity)
    if reason <> invalid then reason.probeOut = CatalogPageProbeCode(identity.page,identity.DoesExist("page"))
    return identity
end function
function VodPageIdentityMatches(ticket as Dynamic, page as Dynamic, reason = invalid as Dynamic) as Boolean
    mismatch = ""
    if Type(ticket) <> "roAssociativeArray"
        mismatch = "ticket"
    else
        current = CurrentVodPageIdentity(page,reason)
        if current = invalid
            mismatch = "identity"
            if reason <> invalid and reason.code <> invalid then mismatch = reason.code
        else if ticket.navIndex <> current.navIndex
            mismatch = "nav-index"
        else if ticket.categoryIndex <> current.categoryIndex
            mismatch = "category-index"
        else if ticket.sectionId <> current.sectionId
            mismatch = "section"
        else if ticket.columnId <> current.columnId
            mismatch = "column"
        else if ticket.tag <> current.tag
            mismatch = "category"
        else if PositiveVodCatalogInteger(ticket.page) <> PositiveVodCatalogInteger(current.page)
            mismatch = "page"
        else if ticket.scope <> current.scope
            mismatch = "scope"
        else if ticket.catalogContext <> current.catalogContext
            mismatch = "provider"
        else if ticket.cacheKey <> current.cacheKey
            mismatch = "cache"
        end if
    end if
    if reason <> invalid then reason.code = mismatch
    return mismatch = ""
end function
sub RetireVodPageOwner(completed = false as Boolean)
    owner = m.vodPageRequestOwner
    m.vodPageRequestOwner = invalid
    m.vodPageRequestBinding = invalid
    m.vodPageProbe = invalid
    if owner = invalid then return
    owner.UnobserveField("rawResp")
    owner.UnobserveField("error")
    ReleaseVodPageRequestOwner(owner,completed)
end sub
function TakeVodPageOwner(event as Object) as Dynamic
    owner = m.vodPageRequestOwner
    if not m.vodLoadingMore or owner = invalid then return invalid
    sender = event.GetRoSGNode()
    if sender = invalid or not owner.IsSameNode(sender) then return invalid
    trace = m.vodPageProbe
    ticket = CurrentVodPageTicket()
    if trace <> invalid
        trace.owner = true
        trace.childTerminal = owner.probeTerminal
    end if
    generation = m.vodPageRequestGeneration
    RetireVodPageOwner(true)
    ' El retiro puede activar callbacks; nunca modificar un sucesor.
    if m.vodPageRequestOwner <> invalid or generation <> m.vodPageRequestGeneration then return invalid
    reason = {}
    page = invalid
    if Type(ticket) = "roAssociativeArray" then page = ticket.page
    if trace <> invalid
        present = false
        if Type(ticket) = "roAssociativeArray" then present = ticket.DoesExist("page")
        trace.take = CatalogPageProbeCode(page,present)
    end if
    matches = VodPageIdentityMatches(ticket,page,reason)
    if trace <> invalid
        trace.match = reason.probeIn
        trace.matchOut = reason.probeOut
        if reason.code = "scope" or reason.code = "provider" or reason.code = "identity_technical" then trace.context = false
        if matches or reason.code = "cache" then trace.context = true
    end if
    if not matches
        m.vodPageProbeFailure = CatalogPageProbeSummary(trace,true)
        print "XPR page probe ";CatalogPageProbeSummary(trace)
        m.vodPageIdentityMismatch = reason.code
        FinishVodPageFailure("context_changed")
        return invalid
    end if
    ' La página de la solicitud no depende del cursor temporal de presentación.
    acceptedPage% = PositiveVodCatalogInteger(ticket.page)
    ticket.page = acceptedPage%
    m.pendingVodPage = acceptedPage%
    if trace <> invalid
        m.vodPageProbeTerminal = trace
    end if
    return ticket
end function
sub LoadVodPage(page as Integer)
    if m.NAV[m.navIdx].id = "favs" then return
    if m.NAV[m.navIdx].id = "home" and IsHomeShelf("local") then return
    active = CurrentVodPageTicket()
    if m.vodLoadingMore and VodPageIdentityMatches(active,page) then return
    generation = m.vodPageRequestGeneration
    RetireVodPageOwner()
    if m.vodPageRequestOwner <> invalid or generation <> m.vodPageRequestGeneration then return
    m.vodPageIdentityMismatch = invalid
    m.vodPageProbeFailure = invalid
    m.vodPageProbeTerminal = invalid
    m.vodPageProbe = {load:CatalogPageProbeCode(page)}
    trace = m.vodPageProbe
    m.pendingVodPage = page
    m.vodLoadingMore = true
    reason = {}
    ticket = CurrentVodPageIdentity(page,reason)
    trace.identity = reason.probeIn
    trace.identityOut = reason.probeOut
    if ticket = invalid
        m.vodPageProbeFailure = CatalogPageProbeSummary(trace,true)
        print "XPR page probe ";CatalogPageProbeSummary(trace)
        FinishVodPageFailure("catalog_identity_unavailable")
        return
    end if
    owner = CreateVodPageRequestOwner(ticket)
    if owner = invalid
        m.vodPageProbeFailure = CatalogPageProbeSummary(trace,true)
        print "XPR page probe ";CatalogPageProbeSummary(trace)
        FinishVodPageFailure("catalog_owner_unavailable")
        return
    end if
    ' El propietario aceptó el ticket; Home conserva su copia inmutable.
    accepted = {}
    accepted.Append(ticket)
    trace.homeAppend = CatalogPageProbeCode(accepted.page,accepted.DoesExist("page"))
    m.vodPageRequestBinding = {owner:owner,ticket:accepted}
    m.vodPageRequestOwner = owner
    responseObserved = owner.ObserveField("rawResp","OnVodPageResp")
    errorObserved = owner.ObserveField("error","OnVodPageError")
    if responseObserved <> true or errorObserved <> true
        m.vodPageProbeFailure = CatalogPageProbeSummary(trace,true)
        print "XPR page probe ";CatalogPageProbeSummary(trace)
        RetireVodPageOwner()
        FinishVodPageFailure("catalog_observer_unavailable")
        return
    end if
    if owner.CallFunc("StartCatalogPageRequest") <> true
        m.vodPageProbeFailure = CatalogPageProbeSummary(trace,true)
        print "XPR page probe ";CatalogPageProbeSummary(trace)
        RetireVodPageOwner()
        FinishVodPageFailure("catalog_start_unavailable")
        return
    end if
end sub
sub OnVodPageResp(event as Object)
    ticket = TakeVodPageOwner(event)
    if ticket = invalid then return
    trace = m.vodPageProbeTerminal
    m.vodPageProbeTerminal = invalid
    if trace <> invalid
        trace.response = CatalogPageProbeCode(ticket.page)
        print "XPR page probe ";CatalogPageProbeSummary(trace)
    end if
    cacheKey = ticket.cacheKey
    retryingPartial = m.vodRetryInFlight = true
    admission = ResolveVodPageAdmission(Api_ParseOp(event.GetData()), ticket.page, m.rawItems, m.vodTotal, retryingPartial, m.NAV[m.navIdx].id = "home")
    if admission.state = "invalid"
        FinishVodPageFailure(admission.detail)
        return
    end if
    m.rawItems = admission.rows
    if admission.state = "partial"
        ' Conservar las filas válidas, pero no avanzar ni almacenar una página incompleta.
        ApplyVodFilter(true)
        FinishVodPageFailure(admission.detail)
        RenderHeader() : RenderGrid()
        return
    end if
    m.vodPage = admission.acceptedPage
    m.vodTotal = admission.total
    m.vodFailedPage = invalid
    m.vodRetryInFlight = false
    if cacheKey <> invalid then RememberVodPageCache(cacheKey, CreateObject("roDateTime").AsSeconds())
    ' Conserva el bloqueo durante EnsureRowVisible y su llamada de paginación.
    ApplyVodFilter(true)
    m.vodLoadingMore = false
    RenderHeader() : RenderGrid()
    MaybeEnterPending()
    if retryingPartial or m.vodTotal = invalid then return
    ' Sin avance no encadenamos otra petición automática; el cursor queda vigente.
    if not admission.advanced then return
    if m.vodFilter <> "all" and m.items.Count() < (GRID_COLS() * 2) and m.rawItems.Count() < m.vodTotal
        if m.vodAutoFetchCount = invalid then m.vodAutoFetchCount = 0
        if m.vodAutoFetchCount < 25
            m.vodAutoFetchCount = m.vodAutoFetchCount + 1
            if m.items.Count() = 0
                m.gridState = "loading"
                RenderGrid()
            end if
            MaybeLoadMoreVod()
        end if
    else if m.items.Count() > 0
        MaybeLoadMoreVod()
    end if
end sub
sub OnVodPageError(event as Object)
    ticket = TakeVodPageOwner(event)
    if ticket = invalid then return
    trace = m.vodPageProbeTerminal
    m.vodPageProbeTerminal = invalid
    if trace <> invalid
        trace.response = CatalogPageProbeCode(ticket.page)
        print "XPR page probe ";CatalogPageProbeSummary(trace)
    end if
    if Api_LicenseGone(event.GetData()) then return
    FinishVodPageFailure(event.GetData())
end sub
sub FinishVodPageFailure(detail as Dynamic)
    m.vodLoadingMore = false
    m.vodRetryInFlight = false
    if detail = "context_changed"
        ' Un resultado del ámbito retirado no autoriza conservar sus filas o cursor.
        m.vodCacheActiveKey = invalid
        m.vodFailedPage = invalid
        m.pendingVodPage = invalid
        m.vodPage = 0
        m.vodTotal = invalid
        m.rawItems = [] : m.items = []
        m.gridIdx = 0 : m.rowOffset = 0
        m.pendingEnter = false
        RenderHeader()
    end if
    if m.rawItems.Count() = 0
        SetGridError("filter", detail)
    else
        m.vodFailedPage = m.pendingVodPage
        if m.vodPageCache <> invalid then MarkVodCacheRetry(CurrentVodPageCacheKey(), m.vodFailedPage)
        if m.gridState = "loading"
            ' La página falló, pero el filtro sigue activo sobre las filas válidas.
            m.gridState = Tern(m.items.Count() > 0, "ready", "empty")
            RenderGrid()
        else
            RenderHeader()
        end if
    end if
end sub
function RetryFailedVodPage() as Boolean
    if m.NAV[m.navIdx].id = "favs" then return false
    if m.NAV[m.navIdx].id = "home" and IsHomeShelf("local") then return false
    if not IsVodSection(m.NAV[m.navIdx].id) or m.seriesMode then return false
    if m.vodFailedPage = invalid then return false
    if m.vodLoadingMore then return true
    m.vodRetryInFlight = true
    LoadVodPage(m.vodFailedPage)
    if m.gridState = "empty" and m.vodLoadingMore = true and m.vodPageRequestOwner <> invalid
        m.gridState = "loading"
        RenderGrid()
    else
        RenderHeader()
    end if
    return true
end function
function VodPartialPageNotice() as String
    if m.NAV[m.navIdx].id = "favs" then return ""
    if m.NAV[m.navIdx].id = "home" and IsHomeShelf("local") then return ""
    if m.vodFailedPage = invalid
        if m.gridState = "empty" and m.vodFilter <> "all" and m.vodLoadingMore <> true
            if m.rawItems.Count() > 0 and (m.vodTotal = invalid or m.rawItems.Count() < m.vodTotal)
                return "Sin coincidencias · OK para cargar más"
            end if
        end if
        return ""
    end if
    if m.vodRetryInFlight = true then return "Catálogo parcial · Reintentando página…"
    return "Catálogo parcial · ▶ Reintentar página"
end function
sub MaybeLoadMoreVod()
    if m.NAV[m.navIdx].id = "favs" then return
    if m.NAV[m.navIdx].id = "home" and IsHomeShelf("local") then return
    if not IsVodSection(m.NAV[m.navIdx].id) then return
    if m.seriesMode then return   ' los episodios vienen todos de una (getItemData)
    if m.vodLoadingMore = true or m.vodFailedPage <> invalid then return
    if m.vodTotal <> invalid and m.rawItems.Count() >= m.vodTotal then return
    if m.gridIdx >= m.items.Count() - (GRID_COLS() * 2) or (m.vodFilter <> "all" and m.items.Count() < (GRID_COLS() * 2))
        LoadVodPage(m.vodPage + 1)
    end if
end sub
sub LoadItemsForCurrentCategory(allowReuse = true as Boolean)
    m.liveItemsPartial = false
    if allowReuse and m.vodPageRequestOwner <> invalid
        if VodPageIdentityMatches(CurrentVodPageTicket(),m.pendingVodPage) then return
    end if
    RetireCatalogItemTask()
    m.vodCacheActiveKey = invalid
    nav = m.NAV[m.navIdx]
    if nav.id = "favs" and m.categories.Count() > 0 and m.categories[m.catIdx].favoriteKind <> invalid
        LoadFavoriteShelf()
        return
    end if
    if nav.id = "home" and IsHomeShelf("overview")
        LoadHomeOverviewShelf()
        return
    end if
    if nav.id = "home" and IsHomeShelf("favorites")
        LoadHomeFavoriteShelf()
        return
    end if
    if nav.id = "home" and IsHomeShelf("recent-live")
        LoadHomeRecentLiveShelf()
        return
    end if
    if nav.id = "home" and IsHomeShelf("recent")
        LoadHomeRecentShelf()
        return
    end if
    if nav.id = "home" and IsHomeShelf()
        LoadHomeContinueShelf()
        return
    end if
    if m.categories.Count() = 0
        m.rawItems  = []
        m.items     = []
        m.gridState = "empty"
        RenderGrid()
        return
    end if
    cat = m.categories[m.catIdx]
    nav = m.NAV[m.navIdx]
    if IsFavCat(cat)
        m.items = FavItems()
        m.gridIdx = 0
        m.rowOffset = 0
        if m.items.Count() = 0
            if m.player.visible and not m.liveFullscreen then ClosePlayer()
            m.gridState = "empty"
        else
            m.gridState = "ready"
        end if
        RenderHeader() : RenderGrid()
        MaybeEnterPending()
        FullCategoryLoaded()
        ContinueLiveStartup()
        ContinueLiveResume()
        return
    end if
    if IsVodSection(nav.id)
        if allowReuse and RestoreVodPageCache(CreateObject("roDateTime").AsSeconds()) then return
        m.rawItems = []
        m.items = []
        m.gridIdx = 0
        m.rowOffset = 0
        m.vodPage = 0
        m.vodTotal = 0
        m.vodLoadingMore = false
        m.vodAutoFetchCount = 0
        m.gridState = "loading"
        RenderGrid()
        LoadVodPage(1)
        return
    end if
    cacheKey = nav.id + ":" + GetCatId(cat).ToStr()
    cachedItems = invalid
    if allowReuse then cachedItems = ReadLiveCatalogCacheEntry(m.itemCache, cacheKey, "items", CreateObject("roDateTime").AsSeconds())
    if cachedItems <> invalid and cachedItems.Count() > 0
        m.items = cachedItems
        m.gridIdx = 0
        m.rowOffset = 0
        m.gridState = Tern(m.items.Count() > 0, "ready", "empty")
        RenderHeader() : RenderGrid()
        MaybeEnterPending()
        FullCategoryLoaded()
        ContinueLiveStartup()
        ContinueLiveResume()
        return
    end if
    m.gridState = "loading"
    RenderGrid()
    candidate = Api_OpTask("channels", { columnId: GetCatId(cat) })
    if candidate <> invalid
        responseObserved = candidate.ObserveField("rawResp", "OnItemsResp")
        errorObserved = candidate.ObserveField("error", "OnItemsError")
        catalogContext = CurrentPortalCatalogContext()
        if responseObserved = true and errorObserved = true and catalogContext <> invalid
            m.activeItemCacheKey = cacheKey
            m.activeItemCacheContext = cacheKey
            m.activeItemCatalogContext = catalogContext
            m.itemTask = candidate
            candidate.control = "RUN"
            return
        end if
        candidate.UnobserveField("rawResp")
        candidate.UnobserveField("error")
        candidate.control = "STOP"
    end if
    if nav.id = "vivo" and m.startupActive = true
        if TryNextStartupCategory() then return
        m.startupActive = false
    end if
    if m.fullPanelWaiting = true
        m.fullPanelWaiting = false
        m.fullPanelMode = "categories"
        RenderFullLivePanel()
    end if
    SetGridError("channelList", "operation_unavailable")
end sub
function ReadLiveCatalogCacheEntry(cache as Object, key as String, kind as String, now as Integer) as Dynamic
    if cache[key] = invalid then return invalid
    stamp = invalid
    if m.liveCatalogCacheStamps <> invalid then stamp = m.liveCatalogCacheStamps[kind + ":" + key]
    scope = CurrentWatchScope()
    catalogContext = CurrentPortalCatalogContext()
    ' Una consulta de otro proveedor no debe consumir ni invalidar la entrada.
    if catalogContext = invalid or not IsWatchScope(scope) then return invalid
    if stamp <> invalid
        if stamp.catalogContext <> invalid and stamp.catalogContext <> catalogContext then return invalid
        if stamp.scope <> invalid and stamp.scope <> scope then return invalid
    end if
    valid = false
    if stamp <> invalid
        if stamp.catalogContext = catalogContext and stamp.scope = scope and now >= stamp.at and now - stamp.at < 120 then valid = true
    end if
    if not valid
        cache.Delete(key)
        if m.liveCatalogCacheStamps <> invalid then m.liveCatalogCacheStamps.Delete(kind + ":" + key)
        return invalid
    end if
    return ParseJson(FormatJson(cache[key]))
end function

function RememberLiveCatalogCacheEntry(cache as Object, order as Dynamic, key as String, rows as Object, limit as Integer, kind as String, now as Integer) as Dynamic
    scope = CurrentWatchScope()
    catalogContext = CurrentPortalCatalogContext()
    if not IsWatchScope(scope) or catalogContext = invalid then return order
    if rows.Count() > 512 then return order
    projected = []
    for each row in rows
        item = VodCacheMetadataRow(row,false)
        if item = invalid or item.Count() = 0 then return order
        projected.Push(item)
    end for
    if Len(FormatJson(projected)) > 131072 then return order
    if m.liveCatalogCacheStamps = invalid then m.liveCatalogCacheStamps = {}
    order = StoreCatalogCacheEntry(cache, order, key, projected, limit)
    prefix = kind + ":"
    for each stampKey in m.liveCatalogCacheStamps.Keys()
        if Left(stampKey,Len(prefix)) = prefix
            if cache[Mid(stampKey,Len(prefix)+1)] = invalid then m.liveCatalogCacheStamps.Delete(stampKey)
        end if
    end for
    m.liveCatalogCacheStamps[prefix+key] = {scope:scope,catalogContext:catalogContext,at:now}
    return order
end function

function StoreCatalogCacheEntry(cache as Object, previousOrder as Dynamic, key as String, rows as Object, limit as Integer) as Object
    ' FIFO por última incorporación. Un reemplazo entra al final y nunca
    ' se elimina a sí mismo; los resultados visibles siguen en m.items.
    order = []
    known = {}
    known.SetModeCaseSensitive()
    if previousOrder <> invalid
        for each oldKey in previousOrder
            if oldKey <> key and cache[oldKey] <> invalid and known[oldKey] = invalid
                order.Push(oldKey)
                known[oldKey] = true
            end if
        end for
    end if
    ' Si la caché se reinició o se recibió una entrada anterior, reconstruir
    ' sólo desde las claves existentes, con orden estable.
    remaining = cache.Keys()
    remaining.Sort()
    for each oldKey in remaining
        if oldKey <> key and known[oldKey] = invalid then order.Push(oldKey)
    end for
    cache[key] = rows
    order.Push(key)
    while order.Count() > limit
        cache.Delete(order.Shift())
    end while
    return order
end function
function LiveCatalogRequestContextCurrent() as Boolean
    ' La respuesta pertenece al ámbito de inicio, no al ámbito al recibirla.
    return m.activeItemCatalogContext <> invalid and m.activeItemCatalogContext = CurrentPortalCatalogContext()
end function

sub OnItemsResp(event as Object)
    sender = event.GetRoSGNode()
    if sender = invalid or m.itemTask = invalid then return
    if not m.itemTask.IsSameNode(sender) then return
    if not LiveCatalogRequestContextCurrent()
        RetireCatalogItemTask()
        return
    end if
    cacheKey = m.activeItemCacheKey
    if m.activeItemCacheContext <> invalid
        if m.catIdx < 0 or m.catIdx >= m.categories.Count() then return
        currentKey = m.NAV[m.navIdx].id + ":" + GetCatId(m.categories[m.catIdx]).ToStr()
        if currentKey <> m.activeItemCacheContext then return
    end if
    m.itemTask = invalid
    m.activeItemCacheKey = invalid
    m.activeItemCacheContext = invalid
    m.activeItemCatalogContext = invalid
    admission = ResolveLiveCatalogAdmission(Api_ParseOp(event.GetData()), ["channelList", "liveList", "list"])
    if admission.state = "invalid"
        if m.startupActive = true
            if TryNextStartupCategory() then return
            m.startupActive = false
        end if
        if m.fullPanelWaiting = true
            m.fullPanelWaiting = false
            m.fullPanelMode = "categories"
            RenderFullLivePanel()
        end if
        SetGridError("channelList", admission.detail)
        return
    end if
    items = admission.rows
    m.liveItemsPartial = admission.state = "partial"
    m.items = items
    if not m.liveItemsPartial and cacheKey <> invalid and cacheKey <> ""
        m.itemCacheOrder = RememberLiveCatalogCacheEntry(m.itemCache, m.itemCacheOrder, cacheKey, items, 12, "items", CreateObject("roDateTime").AsSeconds())
    end if
    m.gridIdx   = 0
    m.rowOffset = 0
    m.gridState = Tern(items.Count() > 0, "ready", "empty")
    RenderHeader() : RenderGrid()
    MaybeEnterPending()
    FullCategoryLoaded()
    ContinueLiveStartup()
    ContinueLiveResume()
end sub
sub OnVodItemsResp(event as Object)
    sender = event.GetRoSGNode()
    if sender = invalid or m.itemTask = invalid then return
    if not m.itemTask.IsSameNode(sender) or not IsVodSection(m.NAV[m.navIdx].id) then return
    m.itemTask = invalid
    sender.UnobserveField("rawResp")
    sender.UnobserveField("error")
    data = Api_ParseOp(event.GetData())
    items = []
    seen = {}
    if data <> invalid and data.recommendList <> invalid
        for each row in data.recommendList
            if row.assetList <> invalid
                for each a in row.assetList
                    code = SafeStr(a.contentId)
                    if code <> "" and seen[code] = invalid
                        seen[code] = true
                        items.Push(a)
                    end if
                end for
            end if
        end for
    end if
    m.rawItems  = items
    m.gridIdx   = 0
    m.rowOffset = 0
    ApplyVodFilter(false)
    RenderHeader() : RenderGrid()
end sub
sub OnItemsError(event as Object)
    sender = event.GetRoSGNode()
    if sender = invalid or m.itemTask = invalid then return
    if not m.itemTask.IsSameNode(sender) then return
    episodeRequest = m.seriesMode = true
    if episodeRequest
        if m.episodeErrorSeriesId = invalid or m.episodeErrorSeriesId = "" or m.episodeErrorSeriesId <> m.seriesContentId
            m.episodeErrorSeriesId = ""
            RetireCatalogItemTask()
            return
        end if
    else if not LiveCatalogRequestContextCurrent()
        RetireCatalogItemTask()
        return
    end if
    m.itemTask = invalid
    m.activeItemCacheKey = invalid
    m.activeItemCacheContext = invalid
    m.activeItemCatalogContext = invalid
    if episodeRequest then m.episodeErrorSeriesId = ""
    if Api_LicenseGone(event.GetData()) then return
    if episodeRequest
        SetGridError("itemData", event.GetData())
        return
    end if
    if m.startupActive
        if TryNextStartupCategory() then return
        m.startupActive = false
    end if
    if m.fullPanelWaiting
        m.fullPanelWaiting = false
        m.fullPanelMode = "categories"
        RenderFullLivePanel()
    end if
    SetGridError("channelList", event.GetData())
end sub
function VisRows() as Integer
    id = m.NAV[m.navIdx].id
    if IsVodSection(id) or id = "search" or id = "history" then return 2
    return VISIBLE_ROWS()
end function
sub EnsureRowVisible()
    row = Int(m.gridIdx / GRID_COLS())
    m.rowOffset = CatalogViewportOffset(row, m.rowOffset, VisRows())
    if m.vodCacheActiveKey <> invalid and m.vodCacheFocusRestoring <> true then RememberVodCacheFocus()
    if m.vodTotal <> invalid then MaybeLoadMoreVod()   ' paginación automática con total conocido
end sub
function GetCatId(cat as Object) as Integer
    if cat.id <> invalid then return cat.id
    if cat.columnId <> invalid then return cat.columnId
    return 0
end function
function ProjectLastLiveRecord(data as Dynamic) as Dynamic
    if Type(data) <> "roAssociativeArray" then return invalid
    if not IsWatchScope(data.scope) then return invalid
    if Type(data.protected) <> "Boolean" and Type(data.protected) <> "roBoolean" then return invalid
    if data.protected <> false then return invalid
    if not WatchContextId(data.provider) or not WatchContextId(data.channelId) or not WatchContextId(data.categoryId) or not WatchContextId(data.channelCode) then return invalid
    record = {scope:data.scope, provider:data.provider, categoryId:data.categoryId, channelId:data.channelId, channelCode:data.channelCode, protected:false}
    if WatchContextId(data.apiId) then record.apiId = data.apiId
    name = data.categoryName
    if Type(name) = "String" or Type(name) = "roString"
        if Len(name) <= 128
            plain = true
            for i = 1 to Len(name)
                ch = Mid(name,i,1)
                if Asc(ch) < 32 or Instr(1,":/?&=",ch) > 0 then plain = false
            end for
            if plain then record.categoryName = name
        end if
    end if
    return record
end function
function ReadLastLiveRows(reg as Object, snapshot = invalid as Dynamic) as Dynamic
    if reg = invalid then return invalid
    existed = reg.Exists("lastLiveScopedV1")
    raw = ""
    if existed then raw = reg.Read("lastLiveScopedV1")
    if snapshot <> invalid
        snapshot.existed = existed
        snapshot.raw = raw
    end if
    if not existed then return []
    if Len(raw) > 32768 then return invalid
    rows = ParseJSON(raw)
    if Type(rows) <> "roArray" then return invalid
    seen = {}
    safe = []
    for each rawRecord in rows
        record = ProjectLastLiveRecord(rawRecord)
        if record = invalid then return invalid
        if seen.DoesExist(record.scope) then return invalid
        seen[record.scope] = true
        safe.Push(record)
    end for
    return safe
end function
function LastLiveLoad() as Dynamic
    if m.lastLivePersistenceSuspended = true then return invalid
    scope = CurrentWatchScope()
    if not IsWatchScope(scope) then return invalid
    reg = CreateObject("roRegistrySection", "jglcustoms")
    rows = ReadLastLiveRows(reg)
    if rows = invalid then return invalid
    for each record in rows
        if record.scope = scope and record.provider = LiveProviderId() and CurrentWatchScope() = scope then return record
    end for
    return invalid
end function

function LiveProviderId() as String
    s = v4a25()
    return SafeStr(s.portalCode)
end function
function LiveStableId(it as Object) as String
    if it = invalid then return ""
    if IsValidStr(SafeStr(it.id)) then return SafeStr(it.id)
    if IsValidStr(SafeStr(it.channelCode)) then return SafeStr(it.channelCode)
    return ""
end function
sub SavePendingLive()
    data = m.pendingLiveSave
    m.pendingLiveSave = invalid
    if m.lastLivePersistenceSuspended = true then return
    record = ProjectLastLiveRecord(data)
    if record = invalid then return
    if record.scope <> CurrentWatchScope() or record.provider <> LiveProviderId() then return
    sig = FormatJson(record)
    m.liveSessionChannelId = record.channelId
    m.liveSessionCatId = record.categoryId
    m.savedLiveCatIdx = m.catIdx
    reg = CreateObject("roRegistrySection", "jglcustoms")
    snapshot = {}
    rows = ReadLastLiveRows(reg,snapshot)
    if rows = invalid then return
    out = [record]
    for each old in rows
        if old.scope <> record.scope then out.Push(old)
    end for
    encoded = FormatJson(out)
    ' Conserva el registro histórico sin asignarle una cuenta desconocida.
    if Len(encoded) > 32768 or CurrentWatchScope() <> record.scope or LiveProviderId() <> record.provider then return
    existed = snapshot.existed
    existing = snapshot.raw
    if not LastLiveRegistryMatches(reg,existed,existing) then return
    if CurrentWatchScope() <> record.scope or LiveProviderId() <> record.provider then return
    accepted = true
    if not existed or existing <> encoded
        accepted = reg.Write("lastLiveScopedV1", encoded)
    end if
    if accepted then accepted = LastLiveRegistryMatches(reg,true,encoded)
    if accepted then accepted = CurrentWatchScope() = record.scope and LiveProviderId() = record.provider
    if accepted then accepted = reg.Flush()
    if accepted then accepted = LastLiveRegistryMatches(reg,true,encoded)
    if accepted then accepted = CurrentWatchScope() = record.scope and LiveProviderId() = record.provider
    if not accepted
        ' No dejar bytes provisionales como si fueran el canal confirmado.
        if not RestoreLastLiveRegistry(reg,existed,existing,encoded)
            m.lastLivePersistenceSuspended = true
            m.startupRecord = invalid
            m.lastSavedSignature = ""
        end if
        return
    end if
    m.lastSavedSignature = sig
    m.startupRecord = record
    if Type(data.historyItem) = "roAssociativeArray"
        if SafeStr(data.historyItem.channelCode) = record.channelCode and LiveStableId(data.historyItem) = record.channelId
            HistoryAdd(data.historyItem,"live",true)
        end if
    end if
end sub
function LastLiveRegistryMatches(reg as Object, existed as Boolean, raw as String) as Boolean
    if reg.Exists("lastLiveScopedV1") <> existed then return false
    if not existed then return true
    return reg.Read("lastLiveScopedV1") = raw
end function
function RestoreLastLiveRegistry(reg as Object, existed as Boolean, raw as String, encoded as String) as Boolean
    if not LastLiveRegistryMatches(reg,existed,raw)
        if not LastLiveRegistryMatches(reg,true,encoded) then return false
        restored = false
        if existed
            restored = reg.Write("lastLiveScopedV1",raw)
        else
            restored = reg.Delete("lastLiveScopedV1")
        end if
        if not restored then return false
    end if
    if not LastLiveRegistryMatches(reg,existed,raw) then return false
    if not reg.Flush() then return false
    return LastLiveRegistryMatches(reg,existed,raw)
end function

function ReadFavoriteGroups(reg as Object, snapshot = invalid as Dynamic) as Dynamic
    if reg = invalid then return invalid
    existed = reg.Exists("favoritesScopedV1")
    raw = ""
    if existed then raw = reg.Read("favoritesScopedV1")
    if snapshot <> invalid
        snapshot.existed = existed
        snapshot.raw = raw
    end if
    if not existed then return []
    if Len(raw) > 32768 then return invalid
    groups = ParseJSON(raw)
    if Type(groups) <> "roArray" then return invalid
    seen = {}
    for each group in groups
        if Type(group) <> "roAssociativeArray" then return invalid
        if not IsWatchScope(group.scope) or Type(group.items) <> "roArray" then return invalid
        if group.vodItems <> invalid and Type(group.vodItems) <> "roArray" then return invalid
        if seen.DoesExist(group.scope) then return invalid
        seen[group.scope] = true
    end for
    return groups
end function

sub FavLoad(reload = false as Boolean)
    if m.favoritesPersistenceSuspended = true and not reload then return
    m.favList = []
    m.favs = {}
    m.favs.SetModeCaseSensitive()
    m.vodFavList = []
    m.vodFavs = {}
    m.vodFavs.SetModeCaseSensitive()
    m.favoritesScope = invalid
    m.favoritesPersistenceSuspended = true
    scope = CurrentWatchScope()
    if not IsWatchScope(scope) then return
    reg = CreateObject("roRegistrySection", "jglcustoms")
    if not RecoverFavoriteStorage(reg,scope) then return
    groups = ReadFavoriteGroups(reg)
    if groups = invalid then return
    arr = []
    for each group in groups
        if group.scope = scope
            arr = group.items
            if Type(group.vodItems) = "roArray" then LoadVodFavoriteRows(group.vodItems)
        end if
    end for
    for each it in arr
        descriptor = ProjectLiveFavoriteDescriptor(it,scope)
        if descriptor <> invalid
            code = descriptor.channelCode
            if m.favs[code] = invalid
                m.favList.Push(descriptor)
                m.favs[code] = descriptor
            end if
        end if
    end for
    if CurrentWatchScope() <> scope
        m.favList = []
        m.favs = {}
        m.vodFavList = []
        m.vodFavs = {}
        return
    end if
    m.favoritesScope = scope
    m.favoritesPersistenceSuspended = false
end sub
function FavSave(candidate = invalid as Dynamic, removedCode = invalid as Dynamic) as Boolean
    if m.favoritesPersistenceSuspended = true then return false
    scope = m.favoritesScope
    if not IsWatchScope(scope) or CurrentWatchScope() <> scope then return false
    if candidate = invalid then candidate = m.favList
    if Type(candidate) <> "roArray" then return false
    reg = CreateObject("roRegistrySection", "jglcustoms")
    if not RecoverFavoriteStorage(reg,scope) then return false
    snapshot = {}
    groups = ReadFavoriteGroups(reg,snapshot)
    if groups = invalid then return false
    previous = []
    entry = {scope:scope,items:[]}
    out = [entry]
    for each group in groups
        if group.scope <> scope
            out.Push(group)
        else
            previous = group.items
            if group.vodItems <> invalid then entry.vodItems = group.vodItems
        end if
    end for
    merged = MergeLiveFavoriteRows(previous,candidate,removedCode,scope)
    if merged = invalid then return false
    entry.items = merged
    encoded = FormatJson(out)
    ' No desplazar otra cuenta ni confirmar el cambio antes del guardado.
    if Len(encoded) > 32768 or CurrentWatchScope() <> scope then return false
    return PersistFavoriteStorage(reg,scope,encoded,snapshot)
end function

function FavoriteStorageMatches(reg as Object, existed as Boolean, raw as String) as Boolean
    if reg.Exists("favoritesScopedV1") <> existed then return false
    if not existed then return true
    return reg.Read("favoritesScopedV1") = raw
end function

function RecoverFavoriteStorage(reg as Dynamic, scope as Dynamic) as Boolean
    if reg = invalid or not IsWatchScope(scope) or CurrentWatchScope() <> scope then return false
    pending = m.favoriteStorageRecovery
    if pending = invalid then return true
    ' Un propietario distinto no debe consumir o consolidar una colección provisional.
    if pending.scope <> scope then return false
    if not FavoriteStorageMatches(reg,pending.existed,pending.raw)
        ' Una representación ajena o desconocida no acredita nuestra escritura.
        if not FavoriteStorageMatches(reg,true,pending.encoded)
            m.favoritesPersistenceSuspended = true
            return false
        end if
        restored = false
        if pending.existed
            restored = reg.Write("favoritesScopedV1",pending.raw)
        else
            restored = reg.Delete("favoritesScopedV1")
        end if
        if not restored then return false
    end if
    if not FavoriteStorageMatches(reg,pending.existed,pending.raw) or CurrentWatchScope() <> scope then return false
    if not reg.Flush() then return false
    if not FavoriteStorageMatches(reg,pending.existed,pending.raw) or CurrentWatchScope() <> scope then return false
    m.favoriteStorageRecovery = invalid
    return true
end function

function PersistFavoriteStorage(reg as Object, scope as String, encoded as String, snapshot as Object) as Boolean
    if m.favoriteStorageRecovery <> invalid or CurrentWatchScope() <> scope then return false
    ' Vincular el plan a los bytes que realmente produjeron la colección.
    if not FavoriteStorageMatches(reg,snapshot.existed,snapshot.raw) then return false
    if CurrentWatchScope() <> scope then return false
    m.favoriteStorageRecovery = {scope:scope,existed:snapshot.existed,raw:snapshot.raw,encoded:encoded}
    accepted = reg.Write("favoritesScopedV1",encoded)
    if accepted then accepted = FavoriteStorageMatches(reg,true,encoded)
    if accepted then accepted = CurrentWatchScope() = scope
    if accepted then accepted = reg.Flush()
    if accepted then accepted = FavoriteStorageMatches(reg,true,encoded)
    if accepted then accepted = CurrentWatchScope() = scope
    if accepted
        m.favoriteStorageRecovery = invalid
    else
        RecoverFavoriteStorage(reg,scope)
    end if
    return accepted
end function

function FavItems() as Object
    if m.favoritesPersistenceSuspended = true then return []
    if m.favoritesScope = invalid or m.favoritesScope <> CurrentWatchScope() then return []
    out = []
    for each it in m.favList
        out.Push(it)
    end for
    return out
end function
function IsChannelFav(it as Object) as Boolean
    if m.favoritesPersistenceSuspended = true or m.favoritesScope = invalid or m.favoritesScope <> CurrentWatchScope() then return false
    if it = invalid then return false
    code = ItemCode(it)
    return (code <> "" and m.favs[code] <> invalid)
end function
function IsFavCat(cat as Object) as Boolean
    if cat = invalid then return false
    return (GetCatId(cat) = -99 or cat.isFavCat = true)
end function
function InjectFavCategory(cats as Object) as Object
    out = [{ id: -99, columnId: -99, name: "Favoritos (" + m.favList.Count().ToStr() + ")", isFavCat: true }]
    if cats <> invalid
        for each c in cats
            if not IsFavCat(c) then out.Push(c)
        end for
    end if
    return out
end function
sub RefreshFavCategoryLabel()
    ' La etiqueta local se refresca al mostrar categorías, no en snapshots
    ' reutilizables que pueden pertenecer a otra configuración.
    if m.categories <> invalid and m.categories.Count() > 0 and IsFavCat(m.categories[0]) and m.NAV[m.navIdx].id = "vivo"
        m.categories[0].name = "Favoritos (" + m.favList.Count().ToStr() + ")"
    end if
    if m.navLabels <> invalid and m.navLabels.Count() > 2 and m.navLabels[2] <> invalid
        cnt = m.favList.Count()
        if m.vodFavList <> invalid then cnt += m.vodFavList.Count()
        m.navLabels[2].text = Tern(cnt > 0, "Favoritos (" + cnt.ToStr() + ")", "Favoritos")
    end if
end sub
sub ShowUiNotice(msg as String)
    m.uiNotice = msg
    RenderHeader()
    if m.uiNoticeTimer <> invalid then m.uiNoticeTimer.control = "stop"
    t = CreateObject("roSGNode", "Timer")
    t.duration = 2.6
    t.repeat = false
    t.ObserveField("fire", "OnUiNoticeHide")
    m.uiNoticeTimer = t
    t.control = "start"
end sub
sub OnUiNoticeHide(event as Object)
    if m.uiNoticeTimer = invalid then return
    owner = event.GetRoSGNode()
    if owner = invalid then return
    if not m.uiNoticeTimer.IsSameNode(owner) then return
    m.uiNoticeTimer = invalid
    m.uiNotice = ""
    RenderHeader()
end sub
sub ShowFavToast(msg as String)
    m.player.statusMessage = msg
    if m.favToastTimer <> invalid then m.favToastTimer.control = "stop"
    t = CreateObject("roSGNode", "Timer")
    t.duration = 2.4
    t.repeat = false
    t.ObserveField("fire", "OnFavToastHide")
    m.favToastTimer = t
    t.control = "start"
end sub
sub OnFavToastHide(event as Object)
    if m.favToastTimer = invalid then return
    owner = event.GetRoSGNode()
    if owner = invalid then return
    if not m.favToastTimer.IsSameNode(owner) then return
    m.favToastTimer = invalid
    if m.recoveryState <> "RECOVERING" and m.recoveryState <> "FAILED"
        m.player.statusMessage = ""
    end if
end sub
function ToggleFavItem(it as Object, allowCategoryFallback = true as Boolean) as Dynamic
    scope = CurrentWatchScope()
    if m.favoritesPersistenceSuspended = true or not IsWatchScope(scope) or m.favoritesScope <> scope then return invalid
    descriptor = ProjectLiveFavoriteDescriptor(it,scope)
    if descriptor = invalid then return invalid
    code = descriptor.channelCode
    if code = "" or m.favList = invalid then return invalid
    candidate = []
    removed = false
    for each existing in m.favList
        projected = ProjectLiveFavoriteDescriptor(existing,scope)
        if projected <> invalid
            if projected.channelCode = code
                removed = true
            else
                candidate.Push(projected)
            end if
        end if
    end for
    if not removed
        copy = descriptor
        if allowCategoryFallback and (copy._favColumnId = invalid or CoerceInteger(copy._favColumnId) <= 0)
            colId = 76182
            catNm = "TV en vivo"
            if m.catIdx >= 0 and m.catIdx < m.categories.Count() and not IsFavCat(m.categories[m.catIdx])
                colId = GetCatId(m.categories[m.catIdx])
                label = LiveFavoriteText(m.categories[m.catIdx].name,128)
                if label <> invalid then catNm = label
            else
                historyColumn = LiveFavoriteColumn(it._historyColumnId)
                if historyColumn <> invalid then colId = historyColumn
            end if
            safeColumn = LiveFavoriteColumn(colId)
            if safeColumn <> invalid then copy["_favColumnId"] = safeColumn
            safeCategory = LiveFavoriteText(catNm,128)
            if safeCategory <> invalid then copy["_favCategoryName"] = safeCategory
        end if
        candidate.Unshift(copy)
    end if
    removedCode = invalid
    if removed then removedCode = code
    if not FavSave(candidate,removedCode) then return invalid
    if CurrentWatchScope() <> scope then return invalid
    m.favList = candidate
    m.favs = {}
    m.favs.SetModeCaseSensitive()
    for each row in candidate
        m.favs[ItemCode(row)] = row
    end for
    RefreshFavCategoryLabel()
    return not removed
end function
function HasValidCatalogIdentity(item as Object) as Boolean
    for each field in ["channelCode", "contentId", "id"]
        identityType = Type(item[field])
        if identityType = "roAssociativeArray" or identityType = "roArray" then return false
    end for
    return true
end function
function ReadRawHistoryRows(reg as Object, snapshot = invalid as Dynamic) as Dynamic
    if reg = invalid then return invalid
    existed = reg.Exists("historyScopedV1")
    raw = ""
    if existed then raw = reg.Read("historyScopedV1")
    if snapshot <> invalid
        snapshot.existed = existed
        snapshot.raw = raw
    end if
    if not existed then return []
    if Len(raw) > 32768 then return invalid
    rows = ParseJSON(raw)
    if Type(rows) <> "roArray" then return invalid
    return rows
end function
function HistoryItems() as Object
    scope = CurrentWatchScope()
    if not IsWatchScope(scope) then return []
    reg = CreateObject("roRegistrySection", "jglcustoms")
    if reg = invalid then return []
    ' Resolver sólo la restauración pendiente del propietario vigente.
    ' Consultar Historial no vuelve a confirmar el intento fallido.
    if not RestoreConfirmedHistoryStorage(reg,scope) then return []
    items = ReadRawHistoryRows(reg)
    if items = invalid then return []
    safe = []
    for each item in items
        if Type(item) = "roAssociativeArray" and item._historyScope = scope
            if (item._homeContinueScope = invalid or item._homeContinueScope = scope) and HasValidCatalogIdentity(item) and HasVodSeasonRestrictionShape(item)
                if not IsLocked(item)
                    safe.Push(item)
                    if safe.Count() >= 10 then exit for
                end if
            end if
        end if
    end for
    if CurrentWatchScope() <> scope then return []
    return safe
end function
sub HistoryAdd(it as Object, kind as String, confirmed = false as Boolean)
    scope = CurrentWatchScope()
    if not IsWatchScope(scope) then return
    if kind <> "live" and kind <> "vod" then return
    if not HasValidCatalogIdentity(it) or not HasVodSeasonRestrictionShape(it) then return
    if IsLocked(it) then return
    if kind = "live" and m.catIdx >= 0 and m.catIdx < m.categories.Count()
        if IsCatAdult(m.categories[m.catIdx]) then return
    end if
    copy = ProjectHistoryDescriptor(it, kind, scope)
    if copy = invalid then return
    if kind = "live" and confirmed then copy._historyLiveConfirmed = true
    key = ItemCode(copy)
    if kind = "vod" then key = SafeStr(copy.contentId)
    reg = CreateObject("roRegistrySection", "jglcustoms")
    if reg = invalid then return
    if not RestoreConfirmedHistoryStorage(reg,scope) then return
    snapshot = {}
    history = ReadRawHistoryRows(reg,snapshot)
    if history = invalid then return
    out = [copy]
    ownCount = 1
    matchingRecords = 0
    artworkConflict = false
    priorArtwork = invalid
    for each old in history
        eligible = false
        if Type(old) = "roAssociativeArray" and old._historyScope = scope
            if (old._homeContinueScope = invalid or old._homeContinueScope = scope) and HasValidCatalogIdentity(old) and HasVodSeasonRestrictionShape(old)
                eligible = not IsLocked(old)
            end if
        end if
        if eligible
            oldKey = ItemCode(old)
            if kind = "vod" then oldKey = SafeStr(old.contentId)
            sameEntry = key <> "" and oldKey = key and SafeStr(old._historyKind) = kind
            if sameEntry and kind = "vod" then sameEntry = HistoryVodParentsMatch(copy, old)
            if sameEntry and kind = "live" and not confirmed and old._historyLiveConfirmed = true then return
            if sameEntry
                matchingRecords++
                sameArtworkOwner = true
                if kind = "live"
                    sameArtworkOwner = copy.channelCode <> invalid and HistoryDescriptorId(old.channelCode) = copy.channelCode
                    for each field in ["id","contentId"]
                        if old[field] <> invalid and copy[field] <> invalid
                            if HistoryDescriptorId(old[field]) <> copy[field] then sameArtworkOwner = false
                        end if
                    end for
                end if
                if sameArtworkOwner and VodCacheArtwork(old.posterUrl) and old.posterUrl <> "" then priorArtwork = old.posterUrl
            end if
            if not sameEntry and ownCount < 10
                out.Push(old)
                ownCount++
            end if
        else
            ' Una fila restringida o de alcance contradictorio no es
            ' utilizable, pero puede volver ambigua la misma identidad.
            if Type(old) = "roAssociativeArray" and old._historyScope = scope and old._historyKind = kind and key <> ""
                if kind = "live"
                    sourceId = old.channelCode
                    if sourceId = invalid then sourceId = old.contentId
                    if sourceId = invalid then sourceId = old.id
                    if HistoryDescriptorId(sourceId) = key then artworkConflict = true
                else if HistoryDescriptorId(old.contentId) = key and HistoryVodParentsMatch(copy, old)
                    artworkConflict = true
                end if
            end if
            ' Las filas ajenas o no vinculadas se conservan sin migrarlas.
            out.Push(old)
        end if
    end for
    ' Una respuesta parcial no elimina la portada pública del mismo
    ' registro inequívoco. Nunca heredar rutas de otro propietario.
    if copy.posterUrl = invalid and matchingRecords = 1 and not artworkConflict and priorArtwork <> invalid then copy.posterUrl = priorArtwork
    encoded = FormatJson(out)
    ' No liberar espacio borrando filas de otra cuenta o datos no vinculados.
    if Len(encoded) > 32768 or CurrentWatchScope() <> scope then return
    if not ConfirmedHistoryStorageMatches(reg,snapshot.existed,snapshot.raw) then return
    if CurrentWatchScope() <> scope then return
    m.historyStorageRecovery = {scope:scope,existed:snapshot.existed,raw:snapshot.raw,encoded:encoded}
    accepted = reg.Write("historyScopedV1",encoded)
    if accepted then accepted = ConfirmedHistoryStorageMatches(reg,true,encoded)
    if accepted then accepted = CurrentWatchScope() = scope
    if accepted then accepted = reg.Flush()
    if accepted then accepted = ConfirmedHistoryStorageMatches(reg,true,encoded)
    if accepted then accepted = CurrentWatchScope() = scope
    if not accepted or (kind = "live" and confirmed) then m.homeRecentLiveStorageUncertain = not accepted
    if accepted
        m.historyStorageRecovery = invalid
    else
        RestoreConfirmedHistoryStorage(reg,scope)
    end if
end sub
function ConfirmedHistoryStorageMatches(reg as Object, existed as Boolean, raw as String) as Boolean
    if reg.Exists("historyScopedV1") <> existed then return false
    if not existed then return true
    return reg.Read("historyScopedV1") = raw
end function
function RestoreConfirmedHistoryStorage(reg as Object, scope as String) as Boolean
    pending = m.historyStorageRecovery
    if pending = invalid then return true
    if pending.scope <> scope or CurrentWatchScope() <> scope then return false
    if not ConfirmedHistoryStorageMatches(reg,pending.existed,pending.raw)
        if not ConfirmedHistoryStorageMatches(reg,true,pending.encoded) then return false
        restored = false
        if pending.existed
            restored = reg.Write("historyScopedV1",pending.raw)
        else
            restored = reg.Delete("historyScopedV1")
        end if
        if not restored then return false
    end if
    if not ConfirmedHistoryStorageMatches(reg,pending.existed,pending.raw) or CurrentWatchScope() <> scope then return false
    if not reg.Flush() then return false
    if not ConfirmedHistoryStorageMatches(reg,pending.existed,pending.raw) or CurrentWatchScope() <> scope then return false
    m.historyStorageRecovery = invalid
    return true
end function

sub RenderRail()
    settingsVisible = m.top.settingsOverlayVisible = true
    railOn = not settingsVisible and ((m.region = "nav" and (m.vodDetailMode = invalid or m.vodDetailMode = "")) or m.vodDetailRailFocused = true)
    w = RAIL_W_EXPANDED()
    if m.railLayoutWidth <> w
        m.railLayoutWidth = w
        m.tileGridSignature = ""
    end if
    m.content.translation = [w,0]
    m.railExtraContentWidth = 0
    rowX = 26
    rowWidth = 248
    m.top.FindNode("railGlass").width = w-26
    m.top.FindNode("railGlassBorder").width = w-22
    m.top.FindNode("railBg").width  = w
    m.top.FindNode("railBg").color  = THEME_BG()
    m.top.FindNode("railLine").translation = [w - 1, 0]
    m.top.FindNode("railLine").color = "0x00000000"
    shadow = m.top.FindNode("railShadow")
    shadow.translation = [w, 0]
    shadow.visible = true
    m.brandGroup.visible = true
    m.top.FindNode("brandMini").visible = false
    footer = m.top.FindNode("buildFooter")
    footer.translation = [rowX,996]
    footer.width = rowWidth
    RefreshFavCategoryLabel()
    for i = 0 to m.NAV.Count() - 1
        active = (settingsVisible and m.NAV[i].id = "settings") or (not settingsVisible and i = m.navIdx)
        focused = railOn and (i = m.navCursor)
        frame = m.top.FindNode("navFrame" + i.ToStr())
        if frame <> invalid
            frame.visible = focused
            frame.frameWidth = rowWidth
        end if
        bg = m.navBgs[i]
        focus = m.navFocus[i]
        icon = m.navIcons[i]
        lbl = m.navLabels[i]
        ' El foco y la selección usan la misma familia azul en todas las rutas.
        if focused
            focus.blendColor = THEME_ACCENT_LT()
            bg.blendColor = THEME_ACCENT()
            icon.blendColor = "0xFFFFFFFF"
            icon.opacity = 1.0
            lbl.color = "0xFFFFFFFF"
        else if active
            focus.blendColor = THEME_ACCENT_LT()
            bg.blendColor = THEME_ACCENT()
            icon.blendColor = THEME_ACCENT_LT()
            icon.opacity = 1.0
            lbl.color = THEME_TEXT()
        else
            focus.blendColor = "0x00000000"
            bg.blendColor = "0x00000000"
            icon.blendColor = THEME_MUTED()
            icon.opacity = 0.85
            lbl.color = THEME_TEXT()
        end if
        focus.visible = true
        lbl.visible = true
        bg.width = rowWidth
        m.navRows[i].translation = [rowX,126+i*68]
        icon.translation = [22,13]
        lbl.translation = [62,0]
        lbl.width = 180
        lbl.height = 54
        lbl.horizAlign = "left"
        lbl.wrap = false
        lbl.maxLines = 1
        lbl.font = ThemeFont(24,true)
        ' El contador de favoritos puede ser más largo que el nombre del menú.
        if i = 2 and lbl.text <> invalid
            if Len(lbl.text) > 9
                lbl.wrap = true
                lbl.maxLines = 2
                lbl.font = ThemeFont(19,true)
            end if
        end if
    end for
end sub
sub RenderHeader()
    nav = m.NAV[m.navIdx]
    m.hardwareLabel.visible = false
    m.hardwareSummary.visible = IsLiveSection(nav.id)
    ' Las dos líneas extensas sólo caben en Vivo, que no tiene pestañas.
    if m.hardwareCompat1 <> invalid then m.hardwareCompat1.visible = nav.id = "vivo"
    if m.hardwareCompat2 <> invalid then m.hardwareCompat2.visible = nav.id = "vivo"
    m.eyebrow.visible = true
    m.eyebrow.text = UCase(nav.label)
    m.eyebrow.color = Tern(nav.id = "favs", THEME_GOLD(), THEME_ACCENT_LT())
    m.sectionTitle.visible = true
    m.titleAccent.visible = true
    m.sectionSub.visible = true
    m.sectionSub.translation = [0, 98]
    m.sectionSub.width = 1200
    m.sectionSub.height = 30
    m.catRow.translation = [40, 160]
    m.gridArea.translation = [40, 250]
    if nav.id = "home"
        m.eyebrow.text = "XUPERTV  ·  CATÁLOGO"
        m.sectionTitle.text = "Inicio"
        if m.categories <> invalid and m.catIdx >= 0 and m.catIdx < m.categories.Count() then m.sectionTitle.text = CategoryDisplayName(m.categories[m.catIdx])
        m.sectionTitle.visible = true
        m.titleAccent.visible = true
        m.sectionSub.translation = [0, 98]
        m.gridArea.translation = [40, 250]
    else if IsLiveSection(nav.id)
        if nav.id = "favs"
            m.eyebrow.visible = true
            m.eyebrow.text = "MIS CANALES FAVORITOS"
        else
            m.eyebrow.visible = false
        end if
        ' Debajo del resumen y a la izquierda de la lista de canales.
        m.sectionSub.translation = [0, 88]
        m.sectionSub.width = 1044
        m.sectionSub.height = 26
        m.sectionSub.visible = m.gridState <> "loading" or m.uiNotice <> ""
        m.sectionTitle.visible = false
        m.titleAccent.visible = false
        m.catRow.translation = [20, 110]
        if nav.id = "favs"
            ' Banda de resumen y pestañas antes del borde Live (y=142).
            m.sectionSub.translation = [0, 40]
            m.catRow.translation = [40, 94]
        end if
        m.gridArea.translation = [0, 0]
    else if nav.id = "search"
        m.sectionTitle.text = "Buscar"
        if SafeStr(m.searchQuery).Trim() <> "" then m.sectionTitle.text = "Buscar: " + SafeStr(m.searchQuery)
    else if nav.id = "history"
        m.sectionTitle.text = "Vistos recientemente"
    else if nav.id = "settings"
        m.sectionTitle.text = "Configuración"
    else if m.categories.Count() > 0 and not m.seriesMode
        m.sectionTitle.text = CategoryDisplayName(m.categories[m.catIdx])
    else if not m.seriesMode
        m.sectionTitle.text = nav.label
    end if
    if nav.id = "search"
        searchNotice = SearchPageNotice()
        if searchNotice <> ""
            m.sectionSub.color = THEME_GOLD()
            m.sectionSub.text = searchNotice
            return
        end if
    end if
    if IsVodSection(nav.id) and not m.seriesMode
        partialNotice = VodPartialPageNotice()
        if partialNotice <> ""
            m.sectionSub.color = THEME_GOLD()
            m.sectionSub.text = partialNotice
            return
        end if
    end if
    if m.uiNotice <> ""
        m.sectionSub.color = THEME_GOLD()
        m.sectionSub.text = m.uiNotice
        return
    end if
    if nav.id = "vivo" and m.gridState <> "loading" and m.gridState <> "error"
        if m.liveColumnsPartial = true or m.liveItemsPartial = true
            m.sectionSub.color = THEME_GOLD()
            m.sectionSub.text = "Canales parciales · vuelve a elegir la categoría"
            if m.liveColumnsPartial = true then m.sectionSub.text = "Categorías parciales · vuelve a abrir TV en vivo"
            return
        end if
    end if
    m.sectionSub.color = THEME_MUTED()
    count = m.items.Count()
    if m.gridState = "loading"
        m.sectionSub.text = "Cargando contenido..."
    else if m.gridState = "error"
        m.sectionSub.text = "Error de señal"
    else if count = 0
        if IsVodFilterContext() and m.rawItems.Count() > 0
            m.sectionSub.text = "0 de " + m.rawItems.Count().ToStr() + " títulos  ·  Filtro: " + VodFilterLabel() + "  (* cambiar)"
        else
            m.sectionSub.text = Tern(nav.id = "favs", "Usa la flecha Derecha + OK en cualquier canal para guardarlo aquí", "Sin contenido")
        end if
    else if IsLiveSection(nav.id)
        catTxt = ""
        if nav.id = "vivo" and m.catIdx >= 0 and m.catIdx < m.categories.Count()
            catTxt = CategoryDisplayName(m.categories[m.catIdx]) + "  ·  "
        end if
        favCount = m.favList.Count()
        favTxt = Tern(favCount > 0 and nav.id = "vivo", "  ·  " + favCount.ToStr() + " en Favoritos", "")
        if nav.id = "favs" then favTxt = "  ·  Derecha + OK para quitar"
        m.sectionSub.text = catTxt + count.ToStr() + Tern(count = 1, " canal", " canales") + favTxt
    else
        unidad = Tern(IsVodSection(nav.id) or nav.id = "search" or nav.id = "history", " títulos", " canales")
        totalRows = Int((count - 1) / GRID_COLS()) + 1
        rowTxt = ""
        if totalRows > VisRows()
            curRow = m.rowOffset + 1
            rowTxt = "  ·  fila " + curRow.ToStr() + " de " + totalRows.ToStr()
        end if
        filterTxt = ""
        if IsVodFilterContext()
            filterTxt = "  ·  Filtro: " + VodFilterLabel() + " (* cambiar)"
        end if
        m.sectionSub.text = count.ToStr() + unidad + rowTxt + filterTxt
    end if
end sub
sub SetHardwareIndicator(prefix as String, value as Dynamic)
    isYes = (value = true)
    isNo = (value = false)
    m.top.FindNode(prefix + "CheckShort").visible = isYes
    m.top.FindNode(prefix + "CheckLong").visible = isYes
    m.top.FindNode(prefix + "X1").visible = isNo
    m.top.FindNode(prefix + "X2").visible = isNo
    m.top.FindNode(prefix + "Unknown").visible = (value = invalid)
end sub
sub RenderHardwareSummary()
    info = m.top.hardwareInfo
    if Type(info) <> "roAssociativeArray" then info = {}
    name = SafeStr(info.modelName)
    if name = "" then name = ("Roku " + SafeStr(info.model)).Trim()
    resolution = SafeStr(info.videoMode)
    if resolution = "" then resolution = "No determinado"
    m.hardwareModel.text = name
    m.hardwareResolution.text = "Salida: " + resolution
    SetHardwareIndicator("avc", info.avc)
    SetHardwareIndicator("hevc", info.hevc)
    m.hardwareCompat1.text = "Consulta general: H.264 " + HardwareSupportStatusText(info.avc) + " · HEVC " + HardwareSupportStatusText(info.hevc) + ". No confirma una fuente."
    m.hardwareCompat1.color = "0xAEBBCDFF"
    m.hardwareCompat2.text = "HEVC Main (consulta): 1080p " + HardwareSupportStatusText(info.hevcMain1080) + " · 4K " + HardwareSupportStatusText(info.hevcMain4k)
    m.hardwareCompat2.color = "0xAEBBCDFF"
end sub
function CategoryDisplayName(category as Object) as String
    label = SafeStr(category.displayName)
    if label.Trim() <> "" then return label
    return SafeStr(category.name)
end function
sub RenderCategories()
    m.catRow.RemoveChildren(m.catRow.GetChildren(-1, 0))
    m.liveCatOverlay.RemoveChildren(m.liveCatOverlay.GetChildren(-1, 0))
    m.liveCatOverlay.visible = false
    nav = m.NAV[m.navIdx]
    m.catRow.visible = true
    if m.searchScreen <> invalid then m.searchScreen.visible = nav.id = "search"
    if nav.id = "vivo"
        m.catRow.visible = false
        if m.region = "cats" then RenderLiveCategories()
        return
    end if
    if nav.id = "search"
        m.catRow.visible = false
        RenderSearchTypeTabs()
        return
    end if
    if nav.id = "history" or nav.id = "settings"
        m.catRow.visible = false
        return
    end if
    CHIP_H  = 48
    if nav.id = "favs" and IsLiveSection(nav.id) then CHIP_H = 38
    FS      = 17
    AVAIL_W = 1520
    if m.railExtraContentWidth <> invalid then AVAIL_W += m.railExtraContentWidth
    for each placement in BuildCategoryRailLayout(m.categories, m.catIdx, FS, AVAIL_W, CategoryDisplayName)
        i = placement.index
        label = placement.label
        x = placement.x
        w = placement.width
        chip = m.catRow.CreateChild("Group")
        chip.translation = [x, 4]
        focused  = (m.region = "cats") and (i = m.catIdx)
        selected = (i = m.catIdx)
        if focused
            ring = chip.CreateChild("FocusFrame")
            ring.frameWidth = w + 8
            ring.frameHeight = CHIP_H + 8
            ring.translation = [-4, -4]
        else
            borderChip = chip.CreateChild("Poster")
            borderChip.uri = "pkg:/images/ui/pill_white.9.png"
            borderChip.width = w + 2
            borderChip.height = CHIP_H + 2
            borderChip.translation = [-1, -1]
            borderChip.blendColor = Tern(selected, "0x39BBFF66", "0xFFFFFF2A")
        end if
        if focused
            bg = chip.CreateChild("Rectangle")
            bg.color = THEME_ACCENT()
        else
            bg = chip.CreateChild("Poster")
            bg.uri = "pkg:/images/ui/pill_white.9.png"
            bg.blendColor = Tern(selected, "0x174D76EA", "0x101F38D4")
        end if
        bg.width = w
        bg.height = CHIP_H
        txt = chip.CreateChild("Label")
        txt.text = label
        txt.font = ThemeFont(FS, focused or selected)
        txt.color = Tern(focused or selected, "0xFFFFFFFF", "0xCBD5E1FF")
        txt.width = w
        txt.height = CHIP_H
        txt.horizAlign = "center"
        txt.vertAlign = "center"
    end for
end sub
sub RenderLiveCategories()
    m.liveCatOverlay.visible = true
    VISIBLE = 12
    ROW_H = 68
    startI = m.liveCatCursor - Int(VISIBLE / 2)
    if startI < 0 then startI = 0
    maxStart = m.categories.Count() - VISIBLE
    if maxStart < 0 then maxStart = 0
    if startI > maxStart then startI = maxStart
    lastI = startI + VISIBLE - 1
    if lastI > m.categories.Count() - 1 then lastI = m.categories.Count() - 1
    overlayShade = m.liveCatOverlay.CreateChild("Rectangle")
    overlayShade.width = 1620
    overlayShade.height = 1080
    overlayShade.translation = [300, 0]
    overlayShade.color = "0x00000099"
    panelBorder = m.liveCatOverlay.CreateChild("Poster")
    panelBorder.uri = "pkg:/images/ui/card_white.9.png"
    panelBorder.width = 456
    panelBorder.height = 1044
    panelBorder.translation = [309, 18]
    panelBorder.blendColor = "0xFFFFFF36"
    panel = m.liveCatOverlay.CreateChild("Poster")
    panel.uri = "pkg:/images/ui/card_white.9.png"
    panel.width = 452
    panel.height = 1040
    panel.translation = [311, 20]
    panel.blendColor = "0x101F38EE"
    accent = m.liveCatOverlay.CreateChild("Rectangle")
    accent.width = 5
    accent.height = 50
    accent.translation = [334, 54]
    accent.color = "0x39BBFFFF"
    heading = m.liveCatOverlay.CreateChild("Label")
    heading.text = "CATEGORÍAS"
    heading.font = ThemeFont(28, true)
    heading.color = THEME_TEXT()
    heading.translation = [356, 54]
    heading.width = 385
    heading.height = 50
    help = m.liveCatOverlay.CreateChild("Label")
    help.text = "↑↓ Elegir carpeta   ·   OK Abrir   ·   Atrás Volver"
    help.font = ThemeFont(15, false)
    help.color = THEME_MUTED()
    help.translation = [334, 112]
    help.width = 415
    help.height = 32
    if lastI < startI then return
    for i = startI to lastI
        cat = m.categories[i]
        isFavEntry = IsFavCat(cat)
        y = 172 + (i - startI) * ROW_H
        selected = (i = m.catIdx)
        focused = (i = m.liveCatCursor) and m.region = "cats"
        row = m.liveCatOverlay.CreateChild("Group")
        row.translation = [328, y]
        if focused
            bg = row.CreateChild("Rectangle")
            bg.color = Tern(isFavEntry, THEME_GOLD(), THEME_ACCENT())
        else
            bg = row.CreateChild("Poster")
            bg.uri = "pkg:/images/ui/pill_white.9.png"
            bg.blendColor = Tern(selected, "0x174D76D8", "0x101F38D8")
        end if
        bg.width = 420
        bg.height = 60
        if focused
            frame = row.CreateChild("FocusFrame")
            frame.translation = [0, 0]
            frame.frameWidth = 420
            frame.frameHeight = 60
        end if
        bar = row.CreateChild("Rectangle")
        bar.width = 5
        bar.height = 38
        bar.translation = [0, 11]
        bar.color = Tern(selected and not focused, Tern(isFavEntry, THEME_GOLD(), THEME_ACCENT_LT()), "0x00000000")
        textX = 18
        if isFavEntry
            starIc = row.CreateChild("Poster")
            starIc.uri = Tern(focused, "pkg:/images/ui/star_dark.png", "pkg:/images/ui/star_gold.png")
            starIc.width = 24
            starIc.height = 24
            starIc.translation = [16, 18]
            starIc.loadDisplayMode = "scaleToFit"
            textX = 48
        end if
        label = row.CreateChild("Label")
        label.text = CategoryDisplayName(cat)
        label.font = ThemeFont(19, focused or selected or isFavEntry)
        if focused and isFavEntry
            label.color = "0x081321FF"
        else if focused or selected
            label.color = "0xFFFFFFFF"
        else if isFavEntry
            label.color = THEME_GOLD()
        else
            label.color = "0xCBD5E1FF"
        end if
        label.translation = [textX, 0]
        label.width = Tern(IsCatAdult(cat), 342, 412 - textX)
        label.height = 60
        label.vertAlign = "center"
        label.ellipsisText = "..."
        if IsCatAdult(cat)
            badge = row.CreateChild("Label")
            badge.text = "+18"
            badge.font = ThemeFont(15, true)
            badge.color = THEME_ACCENT_LT()
            badge.translation = [370, 0]
            badge.width = 46
            badge.height = 60
            badge.horizAlign = "center"
            badge.vertAlign = "center"
        end if
    end for
end sub
sub CalculateFullPanelWidth(mode as String)
    widthKey = "sections"
    if mode = "channels" and m.catIdx >= 0 and m.catIdx < m.categories.Count()
        widthKey = "channels:" + GetCatId(m.categories[m.catIdx]).ToStr()
    end if
    if widthKey = m.fullPanelWidthKey then return
    if mode = "channels"
        heading = ""
        if m.catIdx >= 0 and m.catIdx < m.categories.Count()
            heading = CategoryDisplayName(m.categories[m.catIdx])
        end if
        m.fullPanelWidth = MeasureLiveGuideWidth(m.items, heading, true)
    else
        m.fullPanelWidth = MeasureLiveGuideWidth(m.categories, "", false)
    end if
    m.fullPanelWidthKey = widthKey
end sub
sub RenderFullLivePanel()
    if m.gridArtworkOwners <> invalid then RetireGridPosterArtwork()
    m.liveCatOverlay.RemoveChildren(m.liveCatOverlay.GetChildren(-1, 0))
    if m.fullPanelMode = ""
        m.liveCatOverlay.visible = false
        return
    end if
    m.liveCatOverlay.visible = true
    ' Reservar margen seguro de 96 px aun durante la entrada de 52 px.
    PANEL_X = 148
    PANEL_Y = 74
    PANEL_W = m.fullPanelWidth
    PANEL_H = 932
    ROW_X = PANEL_X + 20
    ROW_W = PANEL_W - 40
    shade = m.liveCatOverlay.CreateChild("Rectangle")
    shade.width = 1920 : shade.height = 1080 : shade.color = "0x00000070"
    panelBorder = m.liveCatOverlay.CreateChild("Poster")
    panelBorder.uri = "pkg:/images/ui/card_white.9.png"
    panelBorder.translation = [PANEL_X - 2, PANEL_Y - 2] : panelBorder.width = PANEL_W + 4 : panelBorder.height = PANEL_H + 4
    panelBorder.blendColor = "0xFFFFFF38"
    panel = m.liveCatOverlay.CreateChild("Poster")
    panel.uri = "pkg:/images/ui/card_white.9.png"
    panel.translation = [PANEL_X, PANEL_Y] : panel.width = PANEL_W : panel.height = PANEL_H : panel.blendColor = "0x101F38EE"
    accent = m.liveCatOverlay.CreateChild("Rectangle")
    accent.translation = [PANEL_X + 12, PANEL_Y + 24] : accent.width = 4 : accent.height = 54 : accent.color = "0x39BBFFFF"
    eyebrow = m.liveCatOverlay.CreateChild("Label")
    eyebrow.translation = [ROW_X, 98] : eyebrow.width = ROW_W : eyebrow.height = 26
    eyebrow.font = ThemeFont(13, true) : eyebrow.color = THEME_ACCENT_LT()
    eyebrow.text = "XUPERTV  ·  GUÍA RÁPIDA"
    title = m.liveCatOverlay.CreateChild("Label")
    title.translation = [ROW_X, 126] : title.width = ROW_W : title.height = 44
    title.font = ThemeFont(25, true) : title.color = THEME_TEXT()
    title.ellipsisText = "..."
    if m.fullPanelMode = "channels" and m.catIdx >= 0 and m.catIdx < m.categories.Count()
        title.text = UCase(CategoryDisplayName(m.categories[m.catIdx]))
    else
        title.text = "CATEGORÍAS"
    end if
    if m.fullPanelMode = "loading"
        title.text = "CARGANDO CANALES..."
        return
    end if
    source = m.categories
    if m.fullPanelMode = "channels" then source = m.items
    if source.Count() = 0
        emptyMsg = m.liveCatOverlay.CreateChild("Label")
        emptyMsg.translation = [ROW_X, 230] : emptyMsg.width = ROW_W : emptyMsg.height = 100
        emptyMsg.wrap = true : emptyMsg.font = ThemeFont(17, false) : emptyMsg.color = THEME_MUTED()
        emptyMsg.text = "Aún no tienes canales guardados en Favoritos. Usa Flecha Derecha + OK sobre cualquier canal para agregarlo."
        helpEmpty = m.liveCatOverlay.CreateChild("Label")
        helpEmpty.translation = [ROW_X, 956] : helpEmpty.width = ROW_W : helpEmpty.height = 26
        helpEmpty.font = ThemeFont(14, false) : helpEmpty.color = THEME_MUTED()
        helpEmpty.text = "Atrás Regresar"
        return
    end if
    VISIBLE = 9
    startI = m.fullPanelCursor - Int(VISIBLE / 2)
    if startI < 0 then startI = 0
    maxStart = source.Count() - VISIBLE
    if maxStart < 0 then maxStart = 0
    if startI > maxStart then startI = maxStart
    lastI = startI + VISIBLE - 1
    if lastI > source.Count() - 1 then lastI = source.Count() - 1
    if lastI < startI then return
    for i = startI to lastI
        entry = source[i]
        row = m.liveCatOverlay.CreateChild("Group")
        row.translation = [ROW_X, 194 + (i - startI) * 74]
        focusedRow = (i = m.fullPanelCursor)
        mainW = Tern(m.fullPanelMode = "channels", ROW_W - 64, ROW_W)
        focusedPill = (focusedRow and not (m.fullPanelMode = "channels" and m.fullPanelFavFocus))
        isFavCatRow = (m.fullPanelMode = "categories" and IsFavCat(entry))
        bg = row.CreateChild("Poster")
        bg.uri = "pkg:/images/ui/pill_white.9.png"
        bg.width = mainW : bg.height = 64
        active = (m.fullPanelMode = "channels" and i = m.gridIdx)
        if focusedPill
            bg.blendColor = Tern(isFavCatRow, THEME_GOLD(), THEME_ACCENT())
        else if active
            bg.blendColor = "0x174D76D8"
        else
            bg.blendColor = "0x101F38D8"
        end if
        marker = row.CreateChild("Rectangle")
        marker.width = 4 : marker.height = 64
        marker.color = Tern(active and not focusedRow, THEME_ACCENT_LT(), "0x00000000")
        xText = 22
        if m.fullPanelMode = "channels"
            logo = row.CreateChild("Poster")
            logo.translation = [14, 9]
            SetupGridPoster(logo, entry, 56, 46, "scaleToFit", m.liveCatOverlay, true)
            xText = 82
        else if isFavCatRow
            stCat = row.CreateChild("Poster")
            stCat.uri = Tern(focusedRow, "pkg:/images/ui/star_dark.png", "pkg:/images/ui/star_gold.png")
            stCat.translation = [15, 20] : stCat.width = 24 : stCat.height = 24 : stCat.loadDisplayMode = "scaleToFit"
            xText = 48
        else
            dot = row.CreateChild("Rectangle")
            dot.translation = [18, 27] : dot.width = 8 : dot.height = 8
            dot.color = Tern(focusedRow, "0xFFFFFFFF", THEME_ACCENT())
            xText = 46
        end if
        textWidth = mainW - xText - 14
        if m.fullPanelMode = "categories" then textWidth = textWidth - 42
        needsScroll = (m.fullPanelMode = "channels" and focusedRow and not m.fullPanelFavFocus and TextW(SafeStr(entry.name), 17) > textWidth)
        if needsScroll
            label = row.CreateChild("ScrollingLabel")
            label.text = SafeStr(entry.name) : label.translation = [xText, 0]
            label.maxWidth = textWidth : label.height = 64 : label.vertAlign = "center"
            label.scrollSpeed = 48 : label.repeatCount = -1
            label.font = ThemeFont(17, true) : label.color = "0xFFFFFFFF"
        else
            label = row.CreateChild("Label")
            label.text = SafeStr(entry.name) : label.translation = [xText, 0]
            label.width = textWidth : label.height = 64 : label.vertAlign = "center"
            label.ellipsisText = "..." : label.font = ThemeFont(17, focusedRow or isFavCatRow)
            if focusedRow and isFavCatRow
                label.color = "0x081321FF"
            else if not focusedRow and isFavCatRow
                label.color = THEME_GOLD()
            else
                label.color = "0xFFFFFFFF"
            end if
        end if
        if m.fullPanelMode = "channels"
            chFav = IsChannelFav(entry)
            favCellFocused = (focusedRow and m.fullPanelFavFocus)
            favBg = row.CreateChild("Rectangle")
            favBg.translation = [mainW + 6, 0]
            favBg.width = 58 : favBg.height = 64
            if favCellFocused
                favBg.color = Tern(chFav, THEME_GOLD(), THEME_ACCENT())
            else if chFav
                favBg.color = ThemeSecondarySurfaceColor()
            else
                favBg.color = "0x101F38EB"
            end if
            favIcon = row.CreateChild("Poster")
            if favCellFocused and chFav
                favIcon.uri = "pkg:/images/ui/star_dark.png"
            else if chFav
                favIcon.uri = "pkg:/images/ui/star_gold.png"
            else
                favIcon.uri = "pkg:/images/ui/star_outline.png"
            end if
            favIcon.width = 28 : favIcon.height = 28
            favIcon.translation = [mainW + 21, 18]
            favIcon.loadDisplayMode = "scaleToFit"
        else if m.fullPanelMode = "categories" and IsCatAdult(entry)
            lockBadge = row.CreateChild("Label")
            lockBadge.text = "+18" : lockBadge.translation = [ROW_W - 54, 0] : lockBadge.width = 48 : lockBadge.height = 64
            lockBadge.vertAlign = "center" : lockBadge.horizAlign = "center"
            lockBadge.font = ThemeFont(15, true) : lockBadge.color = THEME_GOLD()
        else if m.fullPanelMode = "categories"
            arrow = row.CreateChild("Label")
            arrow.text = ">" : arrow.translation = [ROW_W - 36, 0] : arrow.width = 28 : arrow.height = 64
            arrow.vertAlign = "center" : arrow.horizAlign = "center"
            arrow.font = ThemeFont(18, true) : arrow.color = Tern(focusedRow, Tern(isFavCatRow, "0x081321FF", "0xFFFFFFFF"), THEME_MUTED())
        end if
        if focusedRow
            frame = row.CreateChild("FocusFrame")
            frame.visible = true
            frame.translation = [0,0]
            frame.frameWidth = mainW
            frame.frameHeight = 64
            if m.fullPanelMode = "channels" and m.fullPanelFavFocus
                frame.translation = [mainW+6,0]
                frame.frameWidth = 58
            end if
        end if
    end for
    help = m.liveCatOverlay.CreateChild("Label")
    help.translation = [ROW_X, 958] : help.width = ROW_W : help.height = 26
    help.font = ThemeFont(14, false) : help.color = THEME_MUTED()
    backLbl = Tern(m.NAV[m.navIdx].id = "favs", "Atrás Cerrar", "Atrás Categorías")
    if m.fullPanelMode = "channels"
        help.text = Tern(m.fullPanelFavFocus, "OK Guardar/Quitar Favorito  ·  ◀ Canal", "OK Ver  ·  ▶ Favorito  ·  " + backLbl)
    else
        help.text = "OK Abrir carpeta  ·  Atrás Cerrar"
    end if
end sub
sub OpenFullLivePanel(focusFav = false as Boolean)
    ' Abrir la guía no retira la reproducción ni sus observadores.
    m.fullPanelFavFocus = focusFav
    if m.gridState = "ready" and m.items.Count() > 0
        m.fullPanelMode = "channels"
        CalculateFullPanelWidth("channels")
        m.fullPanelCursor = RecoveryOwnerRow()
        if m.fullPanelCursor < 0
            m.fullPanelCursor = 0
            m.fullPanelFavFocus = false
        end if
    else
        m.fullPanelFavFocus = false
        m.fullPanelMode = "categories"
        CalculateFullPanelWidth("categories")
        m.fullPanelCursor = m.catIdx
    end if
    m.fullPanelWaiting = false
    RenderFullLivePanel()
    if m.fullPanelSlide <> invalid then m.fullPanelSlide.control = "start"
end sub
sub CloseFullLivePanel()
    m.fullPanelMode = ""
    m.fullPanelFavFocus = false
    m.fullPanelWaiting = false
    RenderFullLivePanel()
end sub
sub FullCategoryLoaded()
    if not m.fullPanelWaiting then return
    m.fullPanelWaiting = false
    m.fullPanelMode = "channels"
    CalculateFullPanelWidth("channels")
    m.fullPanelCursor = 0
    key = GetCatId(m.categories[m.catIdx]).ToStr()
    if m.fullPanelPositions[key] <> invalid then m.fullPanelCursor = m.fullPanelPositions[key]
    if m.fullPanelCursor < 0 or m.fullPanelCursor >= m.items.Count() then m.fullPanelCursor = 0
    RenderFullLivePanel()
end sub
sub RenderGrid()
    RenderHeader()
    nav = m.NAV[m.navIdx]
    overviewActive = false
    if nav.id = "home" then overviewActive = IsHomeShelf("overview")
    if not overviewActive
        m.homeOverviewRenderStamp = invalid
        m.homeOverviewRendered = invalid
    end if
    livePreviewLoading = m.gridState = "loading" and IsLiveSection(nav.id)
    if (livePreviewLoading and CanRetainLivePreview()) or HasRetainedLiveCategoryStatus()
        ClearGridArea()
        MakeLiveBrowser(m.gridState)
        return
    end if
    if m.gridState = "loading" or m.gridState = "empty" or m.gridState = "error"
        ClearGridArea()
        stateView = m.gridArea.CreateChild("CatalogStateView")
        if m.gridState = "loading" then m.activeLiveLoadingView = stateView
        typeFilteredEmpty = false
        if nav.id = "search" and m.gridState = "empty" and m.rawItems <> invalid
            if m.rawItems.Count() > 0 and (m.searchTypeFilter = "movies" or m.searchTypeFilter = "series")
                typeFilteredEmpty = true
                expectedKind = Tern(m.searchTypeFilter = "movies", "resourceList", "seriesList")
                for each row in m.rawItems
                    if row._searchResultKind = expectedKind then typeFilteredEmpty = false
                end for
            end if
        end if
        ' El anfitrión declara lienzo lógico FHD; el rail y la retícula
        ' ya están posicionados por RenderRail y RenderHeader.
        railWidth = m.railLayoutWidth
        if railWidth = invalid then railWidth = 300
        gridOrigin = m.gridArea.translation
        if gridOrigin = invalid then gridOrigin = [40, 250]
        stateView.CallFunc("PresentCatalogState", {
            viewportWidth: 1920 - railWidth - gridOrigin[0] - 40
            viewportHeight: 1080 - gridOrigin[1] - 40
            state: m.gridState
            isLive: IsLiveSection(nav.id)
            isFavorites: IsViewingFavorites(nav.id) and IsLiveSection(nav.id)
            isHistory: nav.id = "history"
            isSearch: nav.id = "search"
            searchPrompt: nav.id = "search" and SafeStr(m.searchQuery).Trim() = ""
            searchTypeFiltered: typeFilteredEmpty
            searchCodecFiltered: nav.id = "search" and CanRecoverFilteredSearch()
            isFilteredEmpty: m.gridState = "empty" and IsVodFilterContext() and m.vodFilter <> "all" and m.rawItems <> invalid and m.rawItems.Count() > 0
            errorDetail: m.errorDetail
            tileHeight: Tern(IsVodSection(nav.id) or nav.id = "search" or nav.id = "history", POSTER_TILE_H(), CH_TILE_H())
            visibleRows: VisRows()
        })
        return
    else if m.gridState = "locked"
        ClearGridArea()
        MakeLockedState()
        return
    else if m.gridState = "nohevc"
        ClearGridArea()
        MakeNoHevcState()
        return
    end if
    if IsLiveSection(nav.id)
        ClearGridArea()
        MakeLiveBrowser()
        return
    end if
    if nav.id = "home" and IsHomeShelf("overview")
        RenderHomeOverview()
    else if nav.id = "home" and IsHomeShelf("recent-live")
        MakeTileGrid(false)
    else if IsVodSection(nav.id) or nav.id = "search" or nav.id = "history"
        MakeTileGrid(true)
    else
        MakeTileGrid(false)
    end if
end sub
sub ClearGridArea()
    loadingView = m.activeLiveLoadingView
    m.activeLiveLoadingView = invalid
    if loadingView <> invalid then loadingView.CallFunc("PresentCatalogState", {state:"clear"})
    if m.gridArtworkOwners <> invalid then RetireGridPosterArtwork()
    m.gridArea.RemoveChildren(m.gridArea.GetChildren(-1, 0))
    m.renderedTiles = []
    m.tileGridSignature = ""
    m.homeOverviewRenderStamp = invalid
    m.homeOverviewRendered = invalid
    m.homeOverviewHeroFrame = invalid
end sub
function HasActiveLivePreview() as Boolean
    return m.player <> invalid and m.player.visible and SafeStr(m.player.channelCode) <> ""
end function
function LivePreviewRow() as Integer
    if not HasActiveLivePreview() then return -1
    result = ResolveLivePreviewSelection()
    if result.state = "ambiguous" then return -2
    if result.state = "matched" then return result.index
    return -1
end function
function IsLivePreviewCategoryProtected() as Boolean
    if m.catIdx < 0 or m.catIdx >= m.categories.Count() then return false
    return IsCatAdult(m.categories[m.catIdx])
end function
function CanExpandLivePreview(playingIdx as Integer) as Boolean
    if playingIdx < 0 then return false
    owner = LivePreviewSnapshot()
    if owner = invalid or SafeStr(owner.item.channelCode) <> SafeStr(m.player.channelCode) then return false
    rowLocked = IsLocked(m.items[playingIdx])
    if rowLocked and not owner.protected then return false
    if owner.protected or rowLocked or IsLivePreviewCategoryProtected()
        if m.adultUnlocked = true then return true
        if m.liveChannelPinGrant = invalid then return false
        return LiveChannelPinGrantMatches(owner.item) and LiveChannelPinGrantMatches(m.items[playingIdx])
    end if
    return true
end function
function CanFavoriteLivePreview() as Boolean
    owner = LivePreviewSnapshot()
    if owner = invalid or owner.protected then return false
    if not LiveFavoriteRestrictionAllowed(owner.item) then return false
    if LiveFavoriteIdentity(owner.item.channelCode) <> SafeStr(m.player.channelCode) then return false
    result = ResolveLivePreviewSelection()
    if result.state = "stale" or result.state = "ambiguous" then return false
    playingIdx = result.index
    if playingIdx >= 0
        if not LiveFavoriteRestrictionAllowed(m.items[playingIdx]) or IsLivePreviewCategoryProtected() then return false
    end if
    return true
end function
function HasRetainedLiveCategoryStatus() as Boolean
    if m.NAV[m.navIdx].id <> "vivo" then return false
    if m.gridState <> "empty" and not (m.gridState = "error" and m.gridErrorScope = "channelList") then return false
    return CanRetainLivePreview()
end function
function CanRetainLivePreview() as Boolean
    if m.liveFullscreen or not HasActiveLivePreview() then return false
    owner = LivePreviewSnapshot()
    if owner = invalid or owner.protected then return false
    if IsLocked(owner.item) or IsLivePreviewCategoryProtected() then return false
    result = ResolveLivePreviewSelection()
    return result.state <> "stale" and result.state <> "ambiguous" and SafeStr(owner.item.channelCode) = SafeStr(m.player.channelCode)
end function
sub MakeLiveBrowser(categoryStatus = "" as String)
    isFav = false
    previewTitle = ""
    previewArtwork = ""
    it = invalid
    if categoryStatus = ""
        if m.items.Count() = 0 then return
        if m.gridIdx < 0 then m.gridIdx = 0
        if m.gridIdx > m.items.Count() - 1 then m.gridIdx = m.items.Count() - 1
        it = m.items[m.gridIdx]
        isFav = IsChannelFav(it)
        previewTitle = SafeStr(it.name)
        previewArtwork = it
    end if
    playingCode = SafeStr(m.player.channelCode)
    activePreview = HasActiveLivePreview()
    canExpandPreview = false
    canFavoritePreview = true
    if activePreview
        isFav = m.player.isFavorite = true
        previewTitle = SafeStr(m.player.channelName)
        previewArtwork = SafeStr(m.player.channelLogo)
        if categoryStatus = ""
            canExpandPreview = CanExpandLivePreview(LivePreviewRow())
            canFavoritePreview = CanFavoriteLivePreview()
        end if
    end if
    catTagTxt = "XUPERTV"
    if activePreview
        if SafeStr(m.player.channelCategory) <> "" then catTagTxt = UCase(SafeStr(m.player.channelCategory))
    else if IsValidStr(SafeStr(it._favCategoryName)) and (m.NAV[m.navIdx].id = "favs" or (m.catIdx >= 0 and m.catIdx < m.categories.Count() and IsFavCat(m.categories[m.catIdx])))
        catTagTxt = UCase(SafeStr(it._favCategoryName))
    else if m.catIdx >= 0 and m.catIdx < m.categories.Count()
        catTagTxt = UCase(CategoryDisplayName(m.categories[m.catIdx]))
    end if
    categoryName = "TV"
    if m.catIdx >= 0 and m.catIdx < m.categories.Count() then categoryName = SafeStr(m.categories[m.catIdx].name)
    btnCount = 0
    if categoryStatus = ""
        btnCount = PreviewBtnCount()
        if m.previewBtnIdx >= btnCount then m.previewBtnIdx = btnCount - 1
        if m.previewBtnIdx < 0 then m.previewBtnIdx = 0
    end if
    view = {
        categoryStatus: categoryStatus, region: m.region, gridIdx: m.gridIdx, rowOffset: m.rowOffset,
        rows: m.items, favorites: m.favs, favoriteSection: m.NAV[m.navIdx].id = "favs",
        previewBtnIdx: m.previewBtnIdx, buttonCount: btnCount,
        categoryName: categoryName, previewCategory: catTagTxt,
        previewTitle: previewTitle, previewArtwork: previewArtwork, isFavorite: isFav,
        activePreview: activePreview, playingCode: playingCode, playerVisible: m.player.visible,
        canExpandPreview: canExpandPreview, canFavoritePreview: canFavoritePreview
    }
    if categoryStatus = "" and m.NAV[m.navIdx].id = "vivo" and LiveCategorySearchOwner() <> invalid
        result = LiveCategorySearchProjection()
        view.searchAvailable = true
        view.searchQuery = result.query
        view.rows = result.rows
        view.gridIdx = result.cursor
        view.rowOffset = result.offset
        if LiveCategorySearchFocus(m.region,result) then view.region = "live_search"
    end if
    RenderLiveBrowser(m.gridArea, view)
end sub
sub EnsureLiveChannelVisible()
    m.rowOffset = CatalogViewportOffset(m.gridIdx, m.rowOffset, 11)
end sub
sub MakeLockedState()
    g = m.gridArea.CreateChild("Group")
    g.translation = [0, 130]
    lockBg = g.CreateChild("Rectangle")
    lockBg.width  = 104
    lockBg.height = 104
    lockBg.translation = [789, 0]
    lockBg.color = "0x101F38FF"
    lockPic = g.CreateChild("Poster")
    lockPic.uri = "pkg:/images/ui/lock.png"
    lockPic.width = 58
    lockPic.height = 58
    lockPic.translation = [812, 23]
    lockPic.loadDisplayMode = "scaleToFit"
    title = g.CreateChild("Label")
    title.text = "Contenido protegido (+18)"
    title.font = ThemeFont(32, true)
    title.color = THEME_TEXT()
    title.translation = [0, 128]
    title.width = 1682
    title.horizAlign = "center"
    sub1 = g.CreateChild("Label")
    sub1.text = "Esta sección requiere control parental para mayores de edad."
    sub1.font = ThemeFont(20, false)
    sub1.color = THEME_MUTED()
    sub1.translation = [341, 178]
    sub1.width = 1000
    sub1.horizAlign = "center"
    sub1.wrap = true
    sub2 = g.CreateChild("Label")
    sub2.text = "Presiona OK e ingresa tu PIN de 4 dígitos para desbloquear."
    sub2.font = ThemeFont(19, false)
    sub2.color = THEME_MUTED()
    sub2.translation = [341, 214]
    sub2.width = 1000
    sub2.horizAlign = "center"
    sub2.wrap = true
    btn = g.CreateChild("Rectangle")
    btn.width  = 310
    btn.height = 58
    btn.translation = [686, 276]
    btn.color = THEME_ACCENT()
    btnLbl = g.CreateChild("Label")
    btnLbl.text = "Desbloquear con PIN  ·  OK"
    btnLbl.font = ThemeFont(19, true)
    btnLbl.color = "0xFFFFFFFF"
    btnLbl.translation = [686, 276]
    btnLbl.width  = 310
    btnLbl.height = 58
    btnLbl.horizAlign = "center"
    btnLbl.vertAlign  = "center"
end sub
sub MakeNoHevcState()
    g = m.gridArea.CreateChild("Group")
    g.translation = [0, 150]
    title = g.CreateChild("Label")
    title.text = "Este equipo no puede reproducir peliculas"
    title.font = ThemeFont(30, true)
    title.color = THEME_TEXT()
    title.translation = [0, 110]
    title.width = 1682
    title.horizAlign = "center"
    sub_ = g.CreateChild("Label")
    sub_.text = "El Roku no pudo decodificar el formato de este título. Esto no significa que todas las películas o series utilicen el mismo códec."
    sub_.font = ThemeFont(18, false)
    sub_.color = THEME_MUTED()
    sub_.translation = [431, 158]
    sub_.width = 820
    sub_.horizAlign = "center"
    sub_.wrap = true
end sub
sub MakeTileGrid(isPoster as Boolean)
    tileH   = Tern(isPoster, POSTER_TILE_H(), CH_TILE_H())
    labelH  = TILE_LABEL_H()
    stepX   = TILE_W() + GRID_GAP()
    inset = 0
    if isPoster
        layout = CatalogPosterGridLayout(m.gridArea.translation, m.railLayoutWidth, VisRows())
        tileH = layout.posterHeight
        stepX = layout.stepX
        inset = layout.inset
    end if
    stepY   = tileH + labelH + GRID_GAP()
    cols    = GRID_COLS()
    firstIdx = m.rowOffset * cols
    lastIdx  = firstIdx + (VisRows() * cols) - 1
    if lastIdx > m.items.Count() - 1 then lastIdx = m.items.Count() - 1

    navId = m.NAV[m.navIdx].id
    sig = navId + "|" + m.catIdx.ToStr() + "|" + SafeStr(m.vodFilter) + "|" + m.seriesMode.ToStr() + "|" + m.seriesContentId + "|" + m.rowOffset.ToStr() + "|" + m.items.Count().ToStr() + "|" + isPoster.ToStr()
    sig += "|" + tileH.ToStr() + "|" + stepX.ToStr() + "|" + inset.ToStr()
    if navId = "search"
        ' La tarjeta visible debe pertenecer al resultado que OK abre,
        ' incluso cuando los filtros conservan la misma cantidad de filas.
        visibleSearchRows = []
        for i = firstIdx to lastIdx
            result = m.items[i]
            visibleSearchRows.Push([result._searchResultKind,SafeStr(result.contentId)])
        end for
        sig += "|" + FormatJson([m.searchQuery,m.searchTypeFilter,visibleSearchRows])
    end if
    if m.renderedTiles <> invalid and m.renderedTiles.Count() > 0 and m.tileGridSignature = sig
        for each rt in m.renderedTiles
            focused = (m.region = "grid") and (rt.idx = m.gridIdx)
            rt.ring.visible = focused
            rt.wrap.blendColor = Tern(focused, "0x174D76F2", "0x101F38E6")
            if rt.nameLbl <> invalid then rt.nameLbl.color = Tern(focused, "0xFFFFFFFF", "0xCBD5E1FF")
        end for
        if isPoster then ScheduleGridCodecProbe()
        return
    end if

    if m.gridArtworkOwners <> invalid then RetireGridPosterArtwork()
    m.gridArea.RemoveChildren(m.gridArea.GetChildren(-1, 0))
    m.renderedTiles = []
    m.tileGridSignature = sig

    for i = firstIdx to lastIdx
        it = m.items[i]
        col = i mod cols
        row = Int(i / cols) - m.rowOffset
        focused = (m.region = "grid") and (i = m.gridIdx)
        tile = m.gridArea.CreateChild("Group")
        tile.translation = [inset + col * stepX, inset + row * stepY]

        wrap = tile.CreateChild("Poster")
        wrap.uri = "pkg:/images/ui/card_white.9.png"
        wrap.width = TILE_W()
        wrap.height = tileH + labelH
        wrap.blendColor = Tern(focused, "0x174D76F2", "0x101F38E6")

        ph = tile.CreateChild("Poster")
        ph.uri = "pkg:/images/ui/poster_placeholder.png"
        ph.width = 76
        ph.height = 76
        ph.loadWidth = 76
        ph.loadHeight = 76
        ph.translation = [Int((TILE_W() - 76) / 2), Int((tileH - 76) / 2)]
        ph.loadDisplayMode = "scaleToFit"

        img = tile.CreateChild("Poster")
        if isPoster
            SetupGridPoster(img, it, TILE_W(), tileH, "scaleToFill")
        else
            SetupGridPoster(img, it, TILE_W(), tileH, "scaleToFit")
        end if

        codecBg = invalid
        codecLbl = invalid
        if isPoster
            codecBg = tile.CreateChild("Poster")
            codecBg.uri = "pkg:/images/ui/badge_pill.9.png"
            codecBg.width = 128
            codecBg.height = 26
            codecBg.translation = [TILE_W() - 136, 10]
            codecLbl = tile.CreateChild("Label")
            codecLbl.font = ThemeFont(12, true)
            codecLbl.translation = [TILE_W() - 136, 10]
            codecLbl.width = 128
            codecLbl.height = 26
            codecLbl.horizAlign = "center"
            codecLbl.vertAlign = "center"
            ApplyTileCodecBadge(codecBg, codecLbl, VodCodecForItem(it))
        end if
        if isPoster and navId = "home" and IsHomeShelf() and it._homeContinueScope <> invalid
            progress = tile.CreateChild("Label")
            seconds = it._homeWatchPosition
            elapsed = Int(seconds / 60).ToStr() + " min"
            if seconds < 60 then elapsed = seconds.ToStr() + " s"
            progress.text = "Continuar · " + elapsed
            progress.font = ThemeFont(16, true)
            progress.color = "0xFFFFFFFF"
            progress.translation = [12, tileH - 42]
            progress.width = TILE_W() - 24
            progress.height = 38
        end if
        if not isPoster
            liveBg = tile.CreateChild("Poster")
            liveBg.uri = "pkg:/images/ui/badge_pill.9.png"
            liveBg.width = 76
            liveBg.height = 24
            liveBg.translation = [10, 10]
            liveBg.blendColor = THEME_LIVE()
            liveLbl = tile.CreateChild("Label")
            liveLbl.text = "EN VIVO"
            liveLbl.font = ThemeFont(10, true)
            liveLbl.color = "0xFFFFFFFF"
            liveLbl.translation = [10, 10]
            liveLbl.width = 76
            liveLbl.height = 24
            liveLbl.horizAlign = "center"
            liveLbl.vertAlign  = "center"
            if IsLocked(it)
                lockBg = tile.CreateChild("Poster")
                lockBg.uri = "pkg:/images/ui/badge_pill.9.png"
                lockBg.width = 40
                lockBg.height = 24
                lockBg.translation = [TILE_W() - 50, 10]
                lockBg.blendColor = "0x081321CC"
                lockLbl = tile.CreateChild("Label")
                lockLbl.text = "+18"
                lockLbl.font = ThemeFont(10, true)
                lockLbl.color = THEME_GOLD()
                lockLbl.translation = [TILE_W() - 50, 10]
                lockLbl.width = 40
                lockLbl.height = 24
                lockLbl.horizAlign = "center"
                lockLbl.vertAlign  = "center"
            end if
        end if
        code = ItemCode(it)
        isFav = (code <> "" and m.favs[code] <> invalid)
        if isPoster
            isFav = false
            if m.vodFavs <> invalid
                favKey = VodFavoriteKey(it)
                isFav = favKey <> "" and m.vodFavs[favKey] <> invalid
            end if
        end if
        name = tile.CreateChild("Label")
        name.text = SafeStr(it.name)
        name.font = ThemeFont(20, true)
        name.color = Tern(focused, "0xFFFFFFFF", "0xCBD5E1FF")
        name.translation = [12, tileH]
        name.width  = TILE_W() - Tern(isFav, 42, 24)
        name.height = labelH
        name.vertAlign = "center"
        name.ellipsisText = "..."
        if isFav
            favPic = tile.CreateChild("Poster")
            favPic.uri = "pkg:/images/ui/star_gold.png"
            favPic.width = 20
            favPic.height = 20
            favPic.loadWidth = 20
            favPic.loadHeight = 20
            favPic.translation = [TILE_W() - 32, tileH + 17]
            favPic.loadDisplayMode = "scaleToFit"
        end if
        ring = tile.CreateChild("FocusFrame")
        ring.translation = [-4,-4]
        ring.frameWidth = TILE_W() + 8
        ring.frameHeight = tileH + labelH + 8
        ring.visible = focused
        m.renderedTiles.Push({
            idx: i,
            code: code,
            key: VodCodecKey(it),
            ring: ring,
            wrap: wrap,
            nameLbl: name,
            codecBg: codecBg,
            codecLbl: codecLbl
        })
    end for
    if isPoster then ScheduleGridCodecProbe()
end sub

sub ApplyTileCodecBadge(bg as Object, lbl as Object, codecText as String)
    if bg = invalid or lbl = invalid then return
    if codecText = ""
        bg.visible = false
        lbl.visible = false
        return
    end if
    ' La etiqueta declara un códec, no una reproducción ni resolución comprobada.
    bg.blendColor = "0x081321EB"
    lbl.color = "0xE4E7EDFF"
    if codecText = "H.264/AVC"
        lbl.text = "H.264"
    else if codecText = "H.265/HEVC"
        lbl.text = "HEVC"
        if m.top.hardwareInfo <> invalid and m.top.hardwareInfo.hevc = false
            bg.blendColor = "0x45121CEB"
            lbl.color = "0xFF6B7DFF"
        end if
    else
        lbl.text = codecText.Replace("H.264/", "").Replace("H.265/", "")
    end if
    bg.visible = true
    lbl.visible = true
end sub

function IsLocked(it as Object) as Boolean
    if it.isLock = true then return true
    if SafeStr(it.restricted) = "1" then return true
    return false
end function
function ItemCode(it as Object) as String
    if it.channelCode <> invalid then return SafeStr(it.channelCode)
    if it.contentId <> invalid then return SafeStr(it.contentId)
    if it.id <> invalid then return SafeStr(it.id)
    return ""
end function
function VodContentVersion(it as Object) as String
    for each key in ["contentVersion", "mediaVersion", "assetVersion", "updateTime", "modifyTime", "version"]
        value = SafeStr(it[key])
        if value <> "" then return value
    end for
    return ""
end function
function VodCodecScopePrefix(itemId as String) as String
    scope = CurrentWatchScope()
    if not IsWatchScope(scope) or itemId = "" then return ""
    context = CurrentPortalCatalogContext()
    if Type(context) <> "String" and Type(context) <> "roString" then return ""
    if context = "" then return ""
    ' La configuración técnica puede cambiar sin cambiar el contexto persistente.
    binding = WatchScopeDigest(FormatJson(["codec-cache-v1", scope, context, itemId]))
    if not IsWatchScope(binding) then return ""
    return binding + "|"
end function
function VodCodecKey(it as Object) as String
    id = ItemCode(it)
    if id = "" then return ""
    prefix = VodCodecScopePrefix(id)
    ' El aviso de UI conserva la identidad lógica si falta contexto;
    ' ninguna entrada no verificada se admite en el caché.
    if prefix = "" then return id + "|" + VodContentVersion(it)
    return prefix + VodContentVersion(it)
end function
sub EnsureVodCodecCache()
    if m.codecCacheLoaded = false
        m.vodCodecCache = CodecCache_Load(true)
        m.codecCacheLoaded = true
    end if
end sub
function VodCodecForItem(it as Object) as String
    if it = invalid then return ""
    fromApi = Hardware_CodecFromMetadata(it)
    if fromApi <> "" then return fromApi
    id = ItemCode(it)
    prefix = VodCodecScopePrefix(id)
    if prefix = "" then return ""
    EnsureVodCodecCache()
    key = prefix + VodContentVersion(it)
    if m.vodCodecCache[key] <> invalid then return SafeStr(m.vodCodecCache[key])
    if m.vodCodecCache[prefix] <> invalid then return SafeStr(m.vodCodecCache[prefix])
    return ""
end function
function VodCodecForPreflight(it as Object) as String
    if it = invalid then return ""
    fromApi = Hardware_CodecFromMetadata(it)
    if fromApi <> "" then return fromApi
    prefix = VodCodecScopePrefix(ItemCode(it))
    version = VodContentVersion(it)
    if prefix = "" or version = "" then return ""
    ' La pista sin versión sólo orienta la presentación del catálogo.
    EnsureVodCodecCache()
    return SafeStr(m.vodCodecCache[prefix + version])
end function
function SaveVodCodec(key as String, itemId as String, codec as String) as Boolean
    if codec = "" then return false
    prefix = VodCodecScopePrefix(itemId)
    ' La clave de la tarea o reproducción captura el contexto de origen.
    if prefix = "" or Left(key, Len(prefix)) <> prefix then return false
    EnsureVodCodecCache()
    m.vodCodecCache[key] = codec
    m.vodCodecCache[prefix] = codec
    CodecCache_Save(prefix, codec, true)
    return true
end function
sub OnDetectedVideoCodec(event as Object)
    ' Sólo la reproducción VOD vigente puede publicar en el caché del título.
    if m.player = invalid or m.player.visible <> true or LivePreviewSnapshot() <> invalid then return
    if m.lastVodPlaybackItem = invalid or SafeStr(m.activeVodCodecKey) = "" then return
    if m.vodPlaybackScope = invalid or m.vodPlaybackScope <> CurrentWatchScope() then return
    if m.player.vodPlaybackState <> "PLAYBACK_LOADING" and m.player.vodPlaybackState <> "PLAYBACK_PLAYING" then return
    sender = event.GetRoSGNode()
    if sender = invalid or not sender.IsSameNode(m.player) then return
    itemId = ItemCode(m.lastVodPlaybackItem)
    if itemId = "" or SafeStr(m.player.vodContentId) <> itemId then return
    expectedSeries = ""
    if m.lastVodPlaybackSeriesMode = true then expectedSeries = SafeStr(m.lastVodPlaybackSeriesId)
    if SafeStr(m.player.vodSeriesContentId) <> expectedSeries then return
    if VodCodecKey(m.lastVodPlaybackItem) <> m.activeVodCodecKey then return
    ' La declaración de la licencia no acredita el formato informado por Video.
    codec = Hardware_CodecLabel(event.GetData())
    if codec = "" or codec <> Hardware_CodecLabel(m.player.detectedVideoCodec) then return
    if codec <> Hardware_CodecLabel(m.player.detectedVideoFormat) then return
    SaveVodCodec(m.activeVodCodecKey, itemId, codec)
end sub

function IsVodFilterContext() as Boolean
    if m.NAV = invalid or m.navIdx < 0 or m.navIdx >= m.NAV.Count() then return false
    navId = m.NAV[m.navIdx].id
    if navId = "home" and (IsHomeShelf("recent-live") or IsHomeShelf("overview")) then return false
    return (IsVodSection(navId) or navId = "home" or navId = "search" or navId = "history")
end function

function VodFilterLabel() as String
    if m.vodFilter = "hide_hevc" then return "Ocultar HEVC"
    if m.vodFilter = "only_h264" then return "Solo H.264"
    return "Todas"
end function

function CanRecoverFilteredSearch() as Boolean
    if m.NAV = invalid or m.navIdx < 0 or m.navIdx >= m.NAV.Count() then return false
    if m.NAV[m.navIdx].id <> "search" or m.gridState <> "empty" then return false
    if m.vodFilter <> "hide_hevc" and m.vodFilter <> "only_h264" then return false
    if m.rawItems = invalid or m.rawItems.Count() = 0 then return false
    ' No ofrecer quitar el códec si el tipo seleccionado no tiene resultados.
    for each row in m.rawItems
        if m.searchTypeFilter = "movies"
            if row._searchResultKind = "resourceList" then return true
        else if m.searchTypeFilter = "series"
            if row._searchResultKind = "seriesList" then return true
        else
            return true
        end if
    end for
    return false
end function

sub RecoverFilteredSearch()
    if not CanRecoverFilteredSearch() then return
    ' El usuario solicitó ver los resultados ocultos; no se repite la consulta.
    m.vodFilter = "all"
    VodFilterPref_Save(m.vodFilter)
    ApplyVodFilter(true)
    RenderHeader() : RenderGrid()
end sub

sub CycleVodFilter()
    if m.vodFilter = "all"
        m.vodFilter = "hide_hevc"
    else if m.vodFilter = "hide_hevc"
        m.vodFilter = "only_h264"
    else
        m.vodFilter = "all"
    end if
    VodFilterPref_Save(m.vodFilter)
    m.vodAutoFetchCount = 0
    firstPageUnresolved = IsVodSection(m.NAV[m.navIdx].id) and not m.seriesMode and m.pendingVodPage = 1 and m.rawItems.Count() = 0
    firstPagePending = firstPageUnresolved and m.vodLoadingMore = true and m.vodPageRequestOwner <> invalid
    firstPageError = firstPageUnresolved and m.vodPage = 0 and m.gridState = "error"
    searchPending = m.NAV[m.navIdx].id = "search" and m.searchTask <> invalid and m.gridState = "loading"
    searchError = m.NAV[m.navIdx].id = "search" and m.gridState = "error" and m.gridErrorScope = "search"
    ApplyVodFilter(true)
    retryPending = IsVodSection(m.NAV[m.navIdx].id) and not m.seriesMode and m.vodRetryInFlight = true and m.vodLoadingMore = true and m.vodPageRequestOwner <> invalid
    if firstPagePending or searchPending or (retryPending and m.items.Count() = 0) then m.gridState = "loading"
    if firstPageError or searchError then m.gridState = "error"
    ShowUiNotice("Filtro: " + VodFilterLabel() + " (" + m.items.Count().ToStr() + " títulos)")
    RenderHeader() : RenderGrid()
    if m.vodTotal <> invalid then MaybeLoadMoreVod()
end sub

sub ApplyVodFilter(keepSelection as Boolean)
    if not IsVodFilterContext()
        m.items = m.rawItems
        m.gridState = Tern(m.items.Count() > 0, "ready", "empty")
        return
    end if
    previousRow = invalid
    if keepSelection and m.gridIdx >= 0 and m.gridIdx < m.items.Count() then previousRow = m.items[m.gridIdx]
    previousIndex = m.gridIdx
    isHistory = m.NAV[m.navIdx].id = "history"
    isSearch = m.NAV[m.navIdx].id = "search"
    if m.NAV[m.navIdx].id = "home" and IsHomeShelf("history") then isHistory = true
    filtered = []
    for each it in m.rawItems
        keep = true
        ' El filtro de códec es VOD; el historial también contiene TV en vivo.
        ' No ocultar esos canales ni iniciar el sondeo de códec de un título.
        if not (isHistory and it._historyKind = "live")
            c = VodCodecForItem(it)
            if m.vodFilter = "hide_hevc"
                if c = "H.265/HEVC" then keep = false
            else if m.vodFilter = "only_h264"
                if c <> "H.264/AVC" then keep = false
            end if
        end if
        if isSearch
            if m.searchTypeFilter = "movies" and it._searchResultKind <> "resourceList" then keep = false
            if m.searchTypeFilter = "series" and it._searchResultKind <> "seriesList" then keep = false
        end if
        if keep then filtered.Push(it)
    end for
    m.items = filtered
    if m.items.Count() = 0
        m.gridIdx = 0
        m.rowOffset = 0
        m.gridState = "empty"
    else
        m.gridState = "ready"
        if isSearch
            m.gridIdx = 0
            if previousRow <> invalid and SafeStr(previousRow.contentId) <> ""
                oldKey = FormatJson([previousRow._searchResultKind, SafeStr(previousRow.contentId)])
                rawMatches = 0 : visibleMatches = 0 : candidate = 0
                for each row in m.rawItems
                    if FormatJson([row._searchResultKind, SafeStr(row.contentId)]) = oldKey then rawMatches++
                end for
                for i = 0 to filtered.Count() - 1
                    row = filtered[i]
                    if FormatJson([row._searchResultKind, SafeStr(row.contentId)]) = oldKey
                        visibleMatches++
                        candidate = i
                    end if
                end for
                if rawMatches = 1 and visibleMatches = 1 then m.gridIdx = candidate
            end if
        else
            m.gridIdx = ResolveCatalogSelection(filtered, previousRow, previousIndex, keepSelection, isHistory, ItemCode)
        end if
        EnsureRowVisible()
    end if
end sub

sub ScheduleGridCodecProbe()
    if m.codecProbeTimer <> invalid then m.codecProbeTimer.control = "stop"
    m.codecProbeTimer = CreateObject("roSGNode", "Timer")
    m.codecProbeTimer.duration = 0.65
    m.codecProbeTimer.repeat = false
    m.codecProbeTimer.ObserveField("fire", "OnGridCodecProbeTimer")
    m.codecProbeTimer.control = "start"
end sub

sub SyncGridCodecProbeScope()
    scope = SafeStr(m.navIdx) + "|" + SafeStr(m.catIdx) + "|"
    if m.seriesMode = true then scope = scope + SafeStr(m.seriesContentId)
    if m.NAV <> invalid and m.navIdx >= 0 and m.navIdx < m.NAV.Count()
        if m.NAV[m.navIdx].id = "search" then scope = scope + "|" + SafeStr(m.searchQuery)
    end if
    if m.codecGridScope <> scope or m.codecGridAttempted = invalid
        m.codecGridScope = scope
        m.codecGridAttempted = {}
    end if
end sub

function GridCodecProbeEligible(item as Object) as Boolean
    if SafeStr(item._historyKind) = "live" then return false
    if SafeStr(item.contentId) = "" or VodCodecForItem(item) <> "" then return false
    key = VodCodecKey(item)
    return key <> "" and m.codecGridAttempted[key] = invalid
end function

sub OnGridCodecProbeTimer(event as Object)
    timer = event.GetRoSGNode()
    if timer = invalid or m.codecProbeTimer = invalid then return
    if not timer.IsSameNode(m.codecProbeTimer) then return
    m.codecProbeTimer = invalid
    timer.control = "stop"
    if not IsVodFilterContext() or m.items.Count() = 0 then return
    SyncGridCodecProbeScope()
    if m.codecProbeTask <> invalid and m.codecProbeTaskScope = m.codecGridScope then return
    cols = GRID_COLS()
    firstIdx = m.rowOffset * cols
    lastIdx = firstIdx + (VisRows() * cols) - 1
    if lastIdx > m.items.Count() - 1 then lastIdx = m.items.Count() - 1
    queue = []
    seenQ = {}
    ' 1) Prioridad: los visibles en pantalla ahora
    for i = firstIdx to lastIdx
        it = m.items[i]
        if GridCodecProbeEligible(it)
            cid = SafeStr(it.contentId)
            if cid <> "" and seenQ[cid] = invalid
                seenQ[cid] = true
                queue.Push({
                    key: VodCodecKey(it),
                    id: ItemCode(it),
                    contentId: cid,
                    seriesContentId: Tern(m.seriesMode, m.seriesContentId, ""),
                    columnId: Tern(m.seriesMode, 0, 87026),
                    isSeries: (not m.seriesMode and IsSeries(it))
                })
            end if
        end if
    end for
    ' 2) Segundo plano: hasta 20 titulos adicionales desconocidos de la lista cargada
    bgList = m.rawItems
    if bgList = invalid or bgList.Count() = 0 then bgList = m.items
    for each it in bgList
        if queue.Count() >= 30 then exit for
        if GridCodecProbeEligible(it)
            cid = SafeStr(it.contentId)
            if cid <> "" and seenQ[cid] = invalid
                seenQ[cid] = true
                queue.Push({
                    key: VodCodecKey(it),
                    id: ItemCode(it),
                    contentId: cid,
                    seriesContentId: Tern(m.seriesMode, m.seriesContentId, ""),
                    columnId: Tern(m.seriesMode, 0, 87026),
                    isSeries: (not m.seriesMode and IsSeries(it))
                })
            end if
        end if
    end for
    if queue.Count() > 0 then StartGridCodecProbe(queue)
end sub

sub StartGridCodecProbe(queue as Object)
    m.codecResultOwner = invalid
    m.codecProbeGen = m.codecProbeGen + 1
    if m.codecProbeTask <> invalid
        m.codecProbeTask.UnobserveField("probeResult")
        m.codecProbeTask.UnobserveField("done")
        m.codecProbeTask.control = "STOP"
    end if
    t = CreateObject("roSGNode", "CodecProbeTask")
    if t = invalid then return
    t.generation = m.codecProbeGen
    t.items = queue
    t.ObserveField("probeResult", "OnCodecProbeResult")
    t.ObserveField("done", "OnGridCodecProbeDone")
    m.codecProbeTask = t
    m.codecProbeTaskScope = m.codecGridScope
    m.codecResultOwner = t
    t.control = "RUN"
end sub

sub OnGridCodecProbeDone(event as Object)
    src = event.GetRoSGNode()
    if src = invalid or m.codecProbeTask = invalid then return
    if not src.IsSameNode(m.codecProbeTask) then return
    if src.generation <> m.codecProbeGen or event.GetData() <> true then return
    m.codecProbeTask = invalid
    if not IsVodFilterContext() then return
    SyncGridCodecProbeScope()
    if m.codecProbeTaskScope <> m.codecGridScope then return
    if src.items <> invalid
        for each entry in src.items
            if entry.key <> "" then m.codecGridAttempted[entry.key] = true
        end for
    end if
    if m.gridState = "loading" or m.gridState = "error" then return
    if m.vodFilter <> "all"
        ApplyVodFilter(true)
        RenderHeader() : RenderGrid()
    end if
    bgList = m.rawItems
    if bgList = invalid or bgList.Count() = 0 then bgList = m.items
    hasPending = false
    for each it in bgList
        if GridCodecProbeEligible(it)
            hasPending = true
            exit for
        end if
    end for
    if hasPending
        ScheduleGridCodecProbe()
    end if
end sub

sub RetireVodDetailProbe()
    previousProbe = m.detailProbeTask
    m.detailProbeTask = invalid
    if previousProbe <> invalid
        previousProbe.UnobserveField("probeResult")
        previousProbe.control = "STOP"
    end if
end sub

sub ProbeDetailItemCodec(item as Object, seriesMode = false as Boolean, seriesId = "" as String)
    RetireVodDetailProbe()
    if item = invalid then return
    if VodCodecForItem(item) <> "" then return
    cid = SafeStr(item.contentId)
    if cid = "" then return
    m.detailProbeGen = m.detailProbeGen + 1
    t = CreateObject("roSGNode", "CodecProbeTask")
    if t = invalid then return
    t.generation = m.detailProbeGen
    t.traceEvidence = true
    t.items = [{
        key: VodCodecKey(item),
        id: ItemCode(item),
        contentId: cid,
        seriesContentId: Tern(seriesMode, seriesId, ""),
        columnId: Tern(seriesMode, 0, 87026),
        isSeries: (not seriesMode and IsSeries(item))
    }]
    t.ObserveField("probeResult", "OnDetailCodecProbeResult")
    m.detailProbeTask = t
    t.control = "RUN"
end sub

sub OnCodecProbeResult(event as Object)
    src = event.GetRoSGNode()
    if src = invalid or m.codecResultOwner = invalid then return
    if not src.IsSameNode(m.codecResultOwner) then return
    if not IsVodFilterContext() then return
    SyncGridCodecProbeScope()
    if m.codecProbeTaskScope <> m.codecGridScope then return
    res = event.GetData()
    if res = invalid or res.generation <> m.codecProbeGen then return
    codec = SafeStr(res.codec)
    if codec = "" then return
    resultKey = SafeStr(res.key)
    if not SaveVodCodec(resultKey, SafeStr(res.id), codec) then return
    if resultKey <> "" and m.renderedTiles <> invalid
        for each rt in m.renderedTiles
            if rt.key = resultKey
                ApplyTileCodecBadge(rt.codecBg, rt.codecLbl, codec)
            end if
        end for
    end if
    if m.vodDetailMode <> "" and m.vodDetailItem <> invalid and ItemCode(m.vodDetailItem) = SafeStr(res.id)
        RenderVodDetail()
    end if
end sub

sub OnDetailCodecProbeResult(event as Object)
    src = event.GetRoSGNode()
    if src = invalid or m.detailProbeTask = invalid then return
    if not src.IsSameNode(m.detailProbeTask) then return
    res = event.GetData()
    if res = invalid or res.generation <> m.detailProbeGen then return
    codec = SafeStr(res.codec)
    if codec = "" then return
    resultKey = SafeStr(res.key)
    if not SaveVodCodec(resultKey, SafeStr(res.id), codec) then return
    if resultKey <> "" and m.renderedTiles <> invalid
        for each rt in m.renderedTiles
            if rt.key = resultKey
                ApplyTileCodecBadge(rt.codecBg, rt.codecLbl, codec)
            end if
        end for
    end if
    if m.vodDetailMode <> ""
        RenderVodDetail()
    end if
end sub
sub OnDetectedAudioFormat(event as Object)
    audio = SafeStr(event.GetData())
    if audio = "" or m.activeVodCodecKey = "" then return
    m.vodAudioCache[m.activeVodCodecKey] = audio
end sub
function VodAudioForItem(it as Object, data as Dynamic) as String
    fromApi = VodTextValue(data, it, ["audioCodec", "audioFormat", "audio_codec", "soundFormat"])
    if fromApi <> "" then return fromApi
    key = VodCodecKey(it)
    if key <> "" and m.vodAudioCache[key] <> invalid then return SafeStr(m.vodAudioCache[key])
    return ""
end function
function VodSynopsis(item as Object, data as Dynamic) as String
    provenance = {}
    text = BuildVodSynopsis(item, data, m.vodDetailMode = "episode", m.vodDetailSeries, m.vodDetailSeriesData, provenance)
    if provenance.fromSeries then return "Sinopsis de la serie: " + text
    return text
end function
sub AddVodTechnicalTags(root as Object, item as Object, data as Dynamic, x as Integer, y as Integer)
    codec = Hardware_CodecFromMetadata(data)
    if codec = "" then codec = VodCodecForItem(item)
    resolution = VodTextValue(data, item, ["resolution", "videoResolution", "definition", "quality"])
    audio = VodAudioForItem(item, data)
    duration = VodTextValue(data, item, ["duration", "timeLen", "totalTime", "playTime", "length"])
    if codec <> ""
        supported = Hardware_CodecSupported(m.top.hardwareInfo, codec)
        if supported = false
            x = AddVodTag(root, codec + " · No admitido en este Roku", x, y, "0x45121CFF", "0xFF6B7DFF", 430)
        else
            x = AddVodTag(root, codec + " · Códec indicado", x, y, "0x174D76EA", "0xA4DEFFFF", 430)
        end if
    else if m.vodDetailMode = "movie" or m.vodDetailMode = "episode"
        x = AddVodTag(root, "Verificando códec...", x, y, "0x101F38E8", "0x9CA3B8FF", 430)
    end if
    x = AddVodTag(root, resolution, x, y, "0x1A2033E8", "0xE8EAF0FF", 230)
    x = AddVodTag(root, audio, x, y, "0x1A2033E8", "0xE8EAF0FF", 230)
    if m.vodDetailMode <> "movie" then x = AddVodTag(root, duration, x, y, "0x1A2033E8", "0xE8EAF0FF", 230)
end sub
function EpisodeSeasonKey(ep as Object) as String
    return VodTextValue(ep, invalid, ["seasonNumber", "season", "seasonNum", "seasonNo", "seriesNo"])
end function
function EpisodeNumberText(ep as Object) as String
    return VodTextValue(ep, invalid, ["episodeNumber", "episode", "episodeNum", "episodeNo", "seriesEpisode", "seriesNumber"])
end function
sub BuildVodSeasons(episodes as Object)
    groups = BuildVodSeasonGroups(episodes, EpisodeSeasonKey)
    m.vodDetailSeasons = groups
    if m.vodDetailSeasonIdx >= groups.Count() then m.vodDetailSeasonIdx = 0
    m.vodDetailEpisodeIdx = 0
end sub
function TakeVodDetailTask(event as Object) as Boolean
    owner = m.vodDetailRequestOwner
    source = event.GetRoSGNode()
    if owner = invalid or source = invalid or not source.IsSameNode(owner) then return false
    ticket = CurrentVodDetailTicket()
    generation = m.vodDetailRequestGeneration
    RetireVodDetailTask()
    if m.vodDetailRequestOwner <> invalid or generation <> m.vodDetailRequestGeneration then return false
    if ticket = invalid or ticket.scope <> CurrentWatchScope() or ticket.catalogContext = invalid or ticket.catalogContext <> CurrentPortalCatalogContext()
        m.vodSeasonRequest = invalid
        m.vodDetailLoading = false
        m.vodDetailContextRetired = true
        if m.vodDetailOverlay <> invalid and m.vodDetailOverlay.visible = true then CloseVodDetail()
        return false
    end if
    if m.vodSeasonRequest <> invalid
        matches = ticket.contentId = m.vodSeasonRequest.seasonId and ticket.itemType = "0"
    else
        matches = m.vodDetailItem <> invalid
        if matches then matches = ticket.contentId = SafeStr(m.vodDetailItem.contentId) and ticket.itemType = SafeStr(m.vodDetailReqType)
    end if
    if not matches
        m.vodSeasonRequest = invalid
        m.vodDetailLoading = false
        m.vodDetailContextRetired = true
        if m.vodDetailOverlay <> invalid and m.vodDetailOverlay.visible = true then CloseVodDetail()
        return false
    end if
    return true
end function
sub RetireVodDetailTask()
    owner = m.vodDetailRequestOwner
    m.vodDetailRequestOwner = invalid
    if owner = invalid then return
    owner.UnobserveField("rawResp")
    owner.UnobserveField("error")
    ReleaseVodDetailRequestOwner(owner)
end sub
sub OpenVodDetail(item as Object, titlePinOwner = invalid as Dynamic)
    if m.vodResumeSeasonRequest <> invalid or m.vodResumeSeasonSnapshot <> invalid then RetireVodResumeSeason()
    if not HasVodSeasonRestrictionShape(item) then return
    if not HasPlayableEpisodeId(item.contentId) then return
    if not WatchContextId(SafeStr(item.contentId)) then return
    scope = CurrentWatchScope()
    catalogContext = CurrentPortalCatalogContext()
    for each field in ["_historyScope","_homeContinueScope"]
        owner = item[field]
        if owner <> invalid
            if not IsWatchScope(owner) or owner <> scope then return
        end if
    end for
    if titlePinOwner <> invalid
        if titlePinOwner.scope <> scope or titlePinOwner.contentId <> SafeStr(item.contentId) or titlePinOwner.series <> IsSeries(item) then return
        if not IsLocked(item) then return
    end if
    if IsLocked(item) and m.adultUnlocked <> true and titlePinOwner = invalid then return
    selectedMode = Tern(IsSeries(item), "series", "movie")
    if m.NAV[m.navIdx].id = "home" and IsHomeShelf("history") then selectedMode = "movie"
    selectedType = Tern(selectedMode = "series", "0", "1")
    if SafeStr(item.type) = "0" or SafeStr(item.type) = "1"
        if selectedMode = "series" then selectedType = "0" else selectedType = SafeStr(item.type)
    end if
    requestKey = VodDetailOpenRequestKey(item,selectedMode,selectedType)
    activeTicket = CurrentVodDetailTicket()
    if activeTicket <> invalid and requestKey <> invalid and requestKey = activeTicket.requestKey and activeTicket.scope = CurrentWatchScope() and activeTicket.catalogContext = CurrentPortalCatalogContext()
        if m.vodDetailRequestOwner <> invalid and m.vodDetailLoading = true and m.vodSeasonRequest = invalid and m.vodEpisodeSeasonRequest = invalid and m.vodRetainedDetail = invalid and m.vodErrorActive <> true
            if m.vodDetailOverlay <> invalid and m.vodDetailOverlay.visible = true then return
        end if
    end if
    if m.vodEpisodeSeasonRequest <> invalid then RetireVodEpisodeSeasonRequest()
    if m.vodRetainedDetail <> invalid then ClosePlayer(false)
    m.vodSynopsisExpanded = false
    m.vodSynopsisReader = invalid
    m.vodSynopsisText = ""
    m.vodErrorActive = false
    RetireVodDetailTask()
    m.vodSeasonRequest = invalid
    m.vodEpisodeParentId = ""
    m.vodDetailItem = item
    m.vodMovieResumeOffer = invalid
    m.vodMovieResumeFocusInitialized = false
    m.vodDetailRailFocused = false
    ' Una ficha conserva su procedencia aun cuando su transporte termine.
    m.vodDetailViewContext = {scope:scope,catalogContext:catalogContext}
    m.vodDetailContextRetired = false
    m.vodDetailPinGrant = titlePinOwner
    m.vodDetailData = invalid
    m.vodDetailSeries = invalid
    m.vodDetailSeriesData = invalid
    m.vodDetailEpisodes = []
    m.vodDetailSeasons = []
    m.vodDetailSeasonIdx = 0
    m.vodDetailEpisodeIdx = 0
    m.vodDetailRetried = false
    m.vodDetailTypeFlipped = false
    m.vodDetailMode = selectedMode
    m.vodDetailReqType = selectedType
    if m.vodDetailMode = "series" then m.vodDetailSeries = item
    m.vodDetailRegion = Tern(m.vodDetailMode = "series", "seasons", "play")
    m.vodDetailLoading = true
    m.content.visible = false
    m.rail.visible = false
    m.vodDetailOverlay.visible = true
    if scope <> CurrentWatchScope() or catalogContext = invalid or catalogContext <> CurrentPortalCatalogContext()
        m.vodDetailContextRetired = true
        m.vodDetailLoading = false
        CloseVodDetail()
        return
    end if
    RenderVodDetail()
    ProbeDetailItemCodec(item, false, "")
    key = VodMetadataCacheKey("detail", item, SafeStr(item.contentId), m.vodDetailReqType)
    cached = ReadVodMetadataCache(key)
    if cached <> invalid
        ApplyVodDetailData(cached, invalid, true)
        return
    end if
    if StartVodDetailRequest(SafeStr(item.contentId), m.vodDetailReqType, requestKey) then return
    m.vodDetailLoading = false
    RenderVodDetail()
end sub
function StartVodDetailRequest(contentId as String, itemType as String, requestKey = invalid as Dynamic) as Boolean
    catalogContext = CurrentPortalCatalogContext()
    if catalogContext = invalid or m.vodDetailRequestOwner <> invalid then return false
    owner = CreateVodDetailRequestOwner(contentId,itemType,requestKey,CurrentWatchScope(),catalogContext)
    if owner = invalid then return false
    m.vodDetailRequestOwner = owner
    responseObserved = owner.ObserveField("rawResp","OnVodDetailResp")
    errorObserved = owner.ObserveField("error","OnVodDetailError")
    if responseObserved <> true or errorObserved <> true or owner.CallFunc("StartDetailRequest") <> true
        RetireVodDetailTask()
        return false
    end if
    return true
end function
function HasPlayableEpisodeId(contentId as Dynamic) as Boolean
    identityType = LCase(Type(contentId))
    if identityType = "string" or identityType = "rostring" then return contentId.Trim() <> ""
    return identityType = "integer" or identityType = "roint" or identityType = "rointeger" or identityType = "longinteger" or identityType = "rolonginteger"
end function

sub LogVodDetailTrace(trace as Object, data as Dynamic)
    ' Sólo se proyectan enumeraciones y conteos propios; nunca el contenido.
    trace.description = false
    trace.synopsis = false
    trace.chosen = "none"
    trace.source = "none"
    if Type(data) = "roAssociativeArray"
        trace.description = VodSynopsisText(data.description) <> ""
        trace.synopsis = VodSynopsisText(data.synopsis) <> ""
    end if
    ignored = ChooseVodSynopsis(data, m.vodDetailItem, m.vodDetailMode = "episode", trace)
    print "XPR_VOD_TRACE " + FormatJson(trace)
end sub

sub OnVodDetailResp(event as Object)
    if not TakeVodDetailTask(event) then return
    if m.vodSeasonRequest <> invalid
        FinishVodSeasonResponse(event, true)
        return
    end if
    generation = m.vodDetailRequestGeneration
    data = Api_ParseOp(event.GetData())
    if m.vodDetailRequestOwner <> invalid or generation <> m.vodDetailRequestGeneration then return
    if m.vodDetailContextRetired = true then return
    origin = m.vodDetailViewContext
    if origin <> invalid
        if origin.catalogContext = invalid or origin.scope <> CurrentWatchScope() or origin.catalogContext <> CurrentPortalCatalogContext()
            m.vodDetailContextRetired = true
            CloseVodDetail()
            return
        end if
    end if
    trace = {stage:"detail", result:"invalid_response", directory_received:0, directory_admitted:0, episodes_received:0, episodes_admitted:0}
    ad = invalid
    if data = invalid and m.vodDetailTypeFlipped <> true and m.vodDetailItem <> invalid and m.vodDetailMode <> ""
        m.vodDetailTypeFlipped = true
        m.vodDetailReqType = Tern(m.vodDetailReqType = "0", "1", "0")
        retryKey = VodDetailOpenRequestKey(m.vodDetailItem,m.vodDetailMode,m.vodDetailReqType)
        if StartVodDetailRequest(SafeStr(m.vodDetailItem.contentId), m.vodDetailReqType,retryKey)
            trace.result = "retry"
            LogVodDetailTrace(trace, invalid)
            return
        end if
    end if
    key = invalid
    if m.vodDetailItem <> invalid and m.vodDetailTypeFlipped <> true
        key = VodMetadataCacheKey("detail", m.vodDetailItem, SafeStr(m.vodDetailItem.contentId), SafeStr(m.vodDetailReqType))
    end if
    ApplyVodDetailData(data, key)
end sub
sub ApplyVodDetailData(data as Dynamic, cacheKey as Dynamic, fromCache = false as Boolean)
    trace = {stage:"detail", result:"invalid_response", directory_received:0, directory_admitted:0, episodes_received:0, episodes_admitted:0}
    ad = invalid
    if Type(data) = "roAssociativeArray"
        ad = data.assetData
        if ad = invalid then ad = data
        if Type(ad) = "roAssociativeArray"
            admitted = HasVodSeasonRestrictionShape(ad)
            if admitted and ad.contentId <> invalid
                admitted = HasPlayableEpisodeId(ad.contentId) and m.vodDetailItem <> invalid
                if admitted then admitted = SafeStr(ad.contentId) = SafeStr(m.vodDetailItem.contentId)
            end if
            scope = CurrentWatchScope()
            for each field in ["_historyScope","_homeContinueScope"]
                explicitScope = ad[field]
                if explicitScope <> invalid
                    if not IsWatchScope(explicitScope) or explicitScope <> scope then admitted = false
                end if
            end for
            if admitted and IsLocked(ad) and m.adultUnlocked <> true
                grant = m.vodDetailPinGrant
                admitted = false
                if grant <> invalid and m.vodDetailItem <> invalid
                    admitted = grant.scope = scope and grant.contentId = SafeStr(m.vodDetailItem.contentId) and grant.series = IsSeries(m.vodDetailItem)
                end if
            end if
            if not admitted
                m.vodDetailData = invalid
                m.vodDetailSeriesData = invalid
                m.vodDetailEpisodes = []
                m.vodDetailSeasons = []
                m.vodDetailLoading = false
                m.vodDetailContextRetired = true
                if not fromCache then LogVodDetailTrace(trace, invalid)
                CloseVodDetail()
                ShowUiNotice("No se pudo verificar el contenido")
                return
            end if
            trace.result = "accepted"
            if cacheKey <> invalid and m.vodDetailItem <> invalid and IsAvailableVodSeasonRow(ad) and (ad.contentId = invalid or (HasPlayableEpisodeId(ad.contentId) and SafeStr(ad.contentId) = SafeStr(m.vodDetailItem.contentId)))
                if m.vodDetailMode <> "series" or Type(ad.simpleProgramList) = "roArray" or Type(ad.sameSeasonSeriesList) = "roArray" then RememberVodMetadataCache(cacheKey, ad)
            end if
            m.vodDetailData = ad
            if m.vodDetailMode = "series" and (Type(ad.simpleProgramList) = "roArray" or Type(ad.sameSeasonSeriesList) = "roArray")
                m.vodDetailSeriesData = ad
                list = ad.simpleProgramList
                if Type(list) <> "roArray" then list = []
                trace.episodes_received = list.Count()
                episodes = AdmitVodEpisodes(list, m.vodDetailSeries, HasPlayableEpisodeId, IsAvailableVodSeasonRow, FirstImageUrl, ad)
                trace.episodes_admitted = episodes.Count()
                m.vodDetailEpisodes = episodes
                BuildVodSeasons(episodes)
                if Type(ad.sameSeasonSeriesList) = "roArray" and m.vodDetailSeries <> invalid
                    trace.directory_received = ad.sameSeasonSeriesList.Count()
                    MergeVodSeasonDirectory(m.vodDetailSeasons, ad.sameSeasonSeriesList, SafeStr(m.vodDetailSeries.contentId), HasPlayableEpisodeId, IsAvailableVodSeasonRow)
                    for each season in m.vodDetailSeasons
                        if season.seasonId <> invalid then trace.directory_admitted += 1
                    end for
                end if
                OrderVisibleVodSeasons(m.vodDetailSeasons)
            end if
        end if
    end if
    if not fromCache then LogVodDetailTrace(trace, ad)
    m.vodDetailLoading = false
    RenderVodDetail()
end sub
sub OnVodDetailError(event as Object)
    if not TakeVodDetailTask(event) then return
    if m.vodSeasonRequest <> invalid
        FinishVodSeasonResponse(event, false)
        return
    end if
    trace = {stage:"detail", result:"request_error", directory_received:0, directory_admitted:0, episodes_received:0, episodes_admitted:0}
    if m.vodDetailRetried <> true and m.vodDetailItem <> invalid and m.vodDetailMode <> ""
        m.vodDetailRetried = true
        retryKey = VodDetailOpenRequestKey(m.vodDetailItem,m.vodDetailMode,SafeStr(m.vodDetailReqType))
        if StartVodDetailRequest(SafeStr(m.vodDetailItem.contentId), SafeStr(m.vodDetailReqType),retryKey)
            trace.result = "retry"
            LogVodDetailTrace(trace, invalid)
            return
        end if
    end if
    LogVodDetailTrace(trace, invalid)
    m.vodDetailLoading = false
    RenderVodDetail()
end sub
sub CloseVodDetail(restoreFocus = true as Boolean)
    if m.vodResumeSeasonRequest <> invalid or m.vodResumeSeasonSnapshot <> invalid then RetireVodResumeSeason()
    m.vodDetailPinGrant = invalid
    if m.vodRetainedDetail <> invalid then ClosePlayer(false)
    m.vodSynopsisExpanded = false
    m.vodSynopsisReader = invalid
    m.vodSynopsisText = ""
    if m.episodeArtworkOwners <> invalid then RetireEpisodePosterArtwork()
    RetireVodDetailPoster()
    RetireVodDetailWarning()
    RetireVodDetailTask()
    m.vodSeasonRequest = invalid
    m.vodEpisodeParentId = ""
    RetireVodDetailProbe()
    m.vodDetailMode = ""
    if m.vodDetailRailFocused = true then m.navCursor = m.navIdx
    m.vodDetailRailFocused = false
    m.vodDetailViewContext = invalid
    m.vodDetailContextRetired = true
    m.vodResumeHint = invalid
    m.vodDetailOverlay.visible = false
    m.vodDetailOverlay.translation = [0,0]
    m.vodDetailOverlay.scale = [1,1]
    m.vodDetailOverlay.RemoveChildren(m.vodDetailOverlay.GetChildren(-1, 0))
    m.seriesMode = false
    m.seriesContentId = ""
    m.content.visible = true
    m.rail.visible = true
    if restoreFocus then m.top.SetFocus(true)
    if m.vodRelatedGridFocusPending <> invalid
        relatedKey = m.vodRelatedGridFocusPending
        m.vodRelatedGridFocusPending = invalid
        if restoreFocus and relatedKey = CurrentVodPageCacheKey() then RenderGrid()
    end if
    if restoreFocus and m.homeOverviewReturn <> invalid
        if RestoreHomeOverview() then return
    end if
    if m.NAV <> invalid
        if m.NAV[m.navIdx].id = "home" and IsHomeShelf() then LoadHomeContinueShelf()
        if m.NAV[m.navIdx].id = "home" and IsHomeShelf("recent") then LoadHomeRecentShelf()
        if m.NAV[m.navIdx].id = "home" and IsHomeShelf("favorites") then LoadHomeFavoriteShelf()
    end if
end sub
sub RenderVodDetail()
    m.vodMovieResumeOffer = invalid
    if m.episodeArtworkOwners <> invalid then RetireEpisodePosterArtwork()
    g = m.vodDetailOverlay
    miniRect = invalid
    if m.vodRetainedDetail <> invalid
        if m.vodRetainedDetail.phase = "paused" then miniRect = m.vodRetainedDetail.previewRect
    end if
    if m.rail <> invalid
        showRail = m.vodDetailMode <> "" and m.vodRetainedDetail = invalid and miniRect = invalid and (m.player = invalid or not m.player.visible)
        m.rail.visible = showRail
        if showRail
            ' Conservar proporciones del lienzo interno de ficha dentro de
            ' los 1620 px disponibles, sin recortar ni mover Video nativo.
            g.translation = [300,84]
            g.scale = [0.84375,0.84375]
        else
            g.translation = [0,0]
            g.scale = [1,1]
            m.vodDetailRailFocused = false
        end if
        if m.navBgs <> invalid then RenderRail()
    end if
    if m.player <> invalid and m.player.visible and miniRect = invalid
        RetireVodDetailPoster()
        m.vodSynopsisExpanded = false
        m.vodSynopsisReader = invalid
        g.visible = false
        return
    end if
    wasExpanded = m.vodSynopsisExpanded = true
    canRead = wasExpanded and m.vodDetailMode <> "" and not m.vodErrorActive and not m.vodDetailLoading and m.vodSeasonRequest = invalid
    if canRead
        item = m.vodDetailItem
        if m.vodDetailMode = "series" then item = m.vodDetailSeries
        currentSynopsis = VodSynopsis(item, m.vodDetailData)
        canRead = currentSynopsis <> ""
        if canRead
            m.vodSynopsisText = currentSynopsis
            if m.vodSynopsisReader <> invalid
                if m.vodSynopsisReader.text <> currentSynopsis then m.vodSynopsisReader.text = currentSynopsis
                return
            end if
        end if
    end if
    if canRead or miniRect <> invalid or m.vodDetailMode = "" or m.vodDetailPoster = invalid then RetireVodDetailPoster()
    m.vodResumeHint = invalid
    m.vodSynopsisReader = invalid
    g.RemoveChildren(g.GetChildren(-1, 0))
    if m.vodDetailMode = "" then g.visible = false : return
    g.visible = true
    if canRead
        bg = g.CreateChild("Rectangle")
        bg.width = 1920 : bg.height = 1080 : bg.color = THEME_BG()
        heading = g.CreateChild("Label")
        heading.translation = [150, 100] : heading.width = 1620 : heading.height = 80
        heading.text = "Sinopsis" : heading.font = ThemeFont(38, true) : heading.color = THEME_TEXT()
        reader = g.CreateChild("ScrollableText")
        reader.translation = [150, 200] : reader.width = 1620 : reader.height = 690
        reader.text = m.vodSynopsisText : reader.font = ThemeFont(24, false) : reader.color = THEME_TEXT()
        m.vodSynopsisReader = reader
        reader.SetFocus(true)
        footer = g.CreateChild("Label")
        footer.translation = [150, 920] : footer.width = 1620 : footer.height = 54
        footer.text = "↑ ↓ Desplazar  ·  Atrás Cerrar" : footer.font = ThemeFont(20, false) : footer.color = THEME_MUTED()
        return
    end if
    m.vodSynopsisExpanded = false
    m.vodSynopsisText = ""
    if wasExpanded then m.top.SetFocus(true)
    if miniRect <> invalid
        ' Sólo la apertura de la vista pequeña queda libre.
        RenderVodMiniBackdrop(g, miniRect)
    else
        bg = g.CreateChild("Rectangle")
        bg.width = 1920 : bg.height = 1080 : bg.color = THEME_BG()
        cardBorder = g.CreateChild("Poster")
        cardBorder.uri = "pkg:/images/ui/card_white.9.png"
        cardBorder.translation = [62, 52] : cardBorder.width = 1796 : cardBorder.height = 976 : cardBorder.blendColor = "0xFFFFFF36"
        card = g.CreateChild("Poster")
        card.uri = "pkg:/images/ui/card_white.9.png"
        card.translation = [64, 54] : card.width = 1792 : card.height = 972 : card.blendColor = "0x101F38EB"
    end if
    if m.vodDetailMode = "series"
        RenderVodSeriesDetail(g)
    else
        RenderVodPlayableDetail(g)
    end if
    if m.vodErrorActive
        RenderVodErrorPanel(g)
    else if m.vodDetailLoading
        indicator = g.CreateChild("LoadingIndicator")
        ' Banda libre de acciones: centrar en el lienzo de ficha, que
        ' conserva su escala lógica al coexistir con el menú principal.
        indicator.translation = [160, 710]
        indicator.spinnerSize = 48 : indicator.centerWidth = 1600 : indicator.centerHeight = 48
        indicator.control = "start"
        loading = g.CreateChild("Label")
        loading.translation = [160, 762] : loading.width = 1600 : loading.height = 44
        loading.horizAlign = "center" : loading.vertAlign = "center"
        loading.text = "Cargando información..." : loading.font = ThemeFont(18, false) : loading.color = THEME_TEXT()
    end if
end sub
sub RenderVodMiniBackdrop(g as Object, rect as Object)
    ' Los rectángulos opacos cubren la pantalla excepto la apertura 16:9.
    pieces = [[0, 0, 1920, rect[1]], [0, rect[1] + rect[3], 1920, 1080 - rect[1] - rect[3]], [0, rect[1], rect[0], rect[3]], [rect[0] + rect[2], rect[1], 1920 - rect[0] - rect[2], rect[3]]]
    for each piece in pieces
        surface = g.CreateChild("Rectangle")
        surface.translation = [piece[0], piece[1]]
        surface.width = piece[2]
        surface.height = piece[3]
        surface.color = "0x101F38FF"
    end for
end sub

sub RenderVodErrorPanel(g as Object)
    dialog = g.CreateChild("PlaybackErrorDialog")
    if dialog = invalid then return
    dialog.CallFunc("SetPlaybackError", m.vodErrorCode, SafeStr(m.vodErrorDetail), m.vodErrorChoice)
end sub
sub RenderVodPlayableDetail(g as Object)
    item = m.vodDetailItem
    data = m.vodDetailData
    miniRect = invalid
    if m.vodRetainedDetail <> invalid then miniRect = m.vodRetainedDetail.previewRect
    leftInformation = m.vodDetailMode = "movie"
    if miniRect <> invalid
        leftInformation = miniRect[0] >= 900
    end if
    textX=560 : textWidth=1190 : technicalY=552 : resumeWidth=1100 : progressWidth=800 : hintWidth=900
    if leftInformation
        textX=104 : textWidth=780 : technicalY=640 : resumeWidth=780 : progressWidth=760 : hintWidth=780
    end if
    if m.vodDetailMode = "movie" and Type(item) = "roAssociativeArray" and Type(data) = "roAssociativeArray"
        if item.contentId <> invalid and data.contentId <> invalid
            if FormatJson(item.contentId) <> FormatJson(data.contentId) then data=invalid
        end if
    end if
    if miniRect = invalid
        artworkLayout=ResolveVodDetailLayout(item,data,false)
        if leftInformation
            artworkLayout.x=936 : artworkLayout.y=104
            artworkLayout.width=832 : artworkLayout.height=468
        end if
        RenderVodDetailArtwork(g,artworkLayout)
    else
        paused = g.CreateChild("Label")
        paused.translation = [miniRect[0],miniRect[1]+miniRect[3]+16] : paused.width = miniRect[2] : paused.height = 42
        paused.text = "En pausa" : paused.font = ThemeFont(20, true) : paused.color = THEME_ACCENT_LT()
        paused.horizAlign = "center"
    end if
    title = g.CreateChild("Label")
    title.id = "vodDetailTitle"
    title.translation = [textX, 104] : title.width = textWidth : title.height = 100
    title.wrap = true : title.maxLines = 2
    fallback = "Sin título"
    seriesHeading = "" : selectedSeason = "" : declaredEpisode = ""
    if m.vodDetailMode = "episode"
        number = VodVisibleNumber(EpisodeNumberText(item), item.contentId)
        declaredEpisode = number
        if m.vodDetailSeasons.Count() > 0 and m.vodDetailSeasonIdx >= 0 and m.vodDetailSeasonIdx < m.vodDetailSeasons.Count()
            selectedSeason = VodVisibleNumber(SafeStr(m.vodDetailSeasons[m.vodDetailSeasonIdx].key))
            if m.vodDetailSeries <> invalid then seriesHeading = VodSeriesHeading(m.vodDetailSeries, m.vodDetailSeriesData)
        end if
        fallback = "Episodio"
        if number <> "" then fallback = fallback + " " + number
    end if
    title.text = VodDetailTitle(item, data, fallback, seriesHeading, selectedSeason, declaredEpisode) : title.font = ThemeFont(36, true) : title.color = THEME_TEXT()
    title.ellipsisText = "..."
    meta = g.CreateChild("Label")
    meta.id = "vodDetailMetadata"
    meta.translation = [textX, 214] : meta.width = textWidth : meta.height = 38
    meta.text = VodSecondaryLine(item, data)
    if m.vodDetailMode = "movie"
        durationText = VodExplicitDurationLabel(data,item)
        if durationText <> ""
            if meta.text <> "" then meta.text += "  ·  "
            meta.text += "Duración: " + durationText
        end if
    end if
    if leftInformation
        meta.wrap = true : meta.maxLines = 2 : meta.height = 48
    end if
    meta.font = ThemeFont(19, false) : meta.color = THEME_ACCENT_LT()
    synopsis = g.CreateChild("Label")
    synopsis.id = "vodDetailSynopsis"
    synopsis.translation = [textX, 264] : synopsis.width = textWidth : synopsis.height = 246
    synText = VodSynopsis(item, data)
    m.vodSynopsisText = synText
    if synText = "" and m.vodDetailLoading = true then synText = "Cargando sinopsis..."
    if synText = "" then synText = "Sin sinopsis disponible."
    synopsis.text = synText
    synopsis.font = ThemeFont(20, false) : synopsis.color = "0xE2E8F0FF"
    synopsis.wrap = true : synopsis.maxLines = 8
    if m.vodSynopsisText <> "" and not m.vodDetailLoading
        readHint = g.CreateChild("Label")
        readHint.translation = [textX, 514] : readHint.width = textWidth : readHint.height = 28
        readHint.text = "* Leer sinopsis" : readHint.font = ThemeFont(16, true) : readHint.color = THEME_ACCENT_LT()
    end if
    AddVodTechnicalTags(g, item, data, textX, technicalY)
    if m.vodDetailMode = "episode"
        ep = VodVisibleNumber(EpisodeNumberText(item), item.contentId) : season = VodVisibleNumber(EpisodeSeasonKey(item))
        episodeLine = ""
        if season <> "" then episodeLine = "Temporada " + season
        if ep <> ""
            if episodeLine <> "" then episodeLine = episodeLine + "  ·  "
            episodeLine = episodeLine + "Episodio " + ep
        end if
        info = g.CreateChild("Label")
        info.translation = [textX, 650] : info.width = textWidth : info.height = 42
        if leftInformation then info.translation = [textX, 700]
        info.text = episodeLine : info.font = ThemeFont(20, true) : info.color = THEME_MUTED()
    end if
    resume = invalid
    if m.vodDetailMode = "movie" and m.vodRetainedDetail = invalid and not m.vodDetailLoading and not m.vodErrorActive
        resume = MovieDetailResume(item)
    end if
    m.vodMovieResumeOffer = resume
    relatedRows = invalid
    if m.vodDetailMode = "movie" and (m.vodCacheActiveKey <> invalid or m.vodDetailRegion = "related")
        relatedRows = CurrentVodRelatedMovies()
        if m.vodDetailRegion = "related"
            if RelatedMovieFocusIndex(relatedRows) < 0 then ReturnFromRelatedMovieFocus()
        end if
    end if
    if m.vodDetailRegion = "favorite" and CurrentVodDetailFavorite() = invalid
        m.vodDetailRegion = "play"
        if resume <> invalid then m.vodDetailRegion = "restart"
    end if
    if resume = invalid and m.vodDetailRegion = "restart" then m.vodDetailRegion = "play"
    if resume <> invalid
        if m.vodMovieResumeFocusInitialized <> true
            m.vodMovieResumeFocusInitialized = true
            if m.vodDetailRegion = "play" and VodResumePreference() = "start" then m.vodDetailRegion = "restart"
        end if
        minutes% = Int(resume.position/60)
        seconds% = resume.position mod 60
        resumeLabel = g.CreateChild("Label")
        resumeLabel.id = "vodMovieResumeLabel"
        resumeLabel.translation = [textX,700] : resumeLabel.width = resumeWidth : resumeLabel.height = 50
        resumeLabel.text = "Continuar desde " + Str(minutes%).Trim() + " min " + Str(seconds%).Trim() + " s"
        if resume.duration <> invalid and resume.duration > 0
            totalMinutes%=Int(resume.duration/60)
            totalSeconds%=resume.duration mod 60
            resumeLabel.text += " / " + Str(totalMinutes%).Trim() + " min " + Str(totalSeconds%).Trim() + " s"
        end if

        resumeLabel.wrap = true : resumeLabel.maxLines = 2
        resumeLabel.font = ThemeFont(20,true) : resumeLabel.color = THEME_ACCENT_LT()
        if resume.duration <> invalid and resume.duration > 0
            track = g.CreateChild("Rectangle")
            track.translation = [textX,766] : track.width = progressWidth : track.height = 8
            track.color = "0xCBD5E155"
            progress = g.CreateChild("Rectangle")
            progress.id = "vodMovieProgress"
            progress.translation = [textX,766] : progress.width = Int(progressWidth*resume.position/resume.duration) : progress.height = 8
            progress.color = THEME_ACCENT()
        end if
    end if
    playBg = g.CreateChild("Rectangle")
    playBg.translation = [textX, 820] : playBg.width = 340 : playBg.height = 72
    playBg.color = Tern(m.vodDetailRegion = "play" and m.vodDetailRailFocused <> true, THEME_ACCENT(), "0x101F38E8")
    if m.vodDetailRegion = "play" and m.vodDetailRailFocused <> true
        playRing = g.CreateChild("FocusFrame")
        playRing.translation = [textX, 820] : playRing.frameWidth = 340 : playRing.frameHeight = 72
    end if
    playIc = g.CreateChild("Poster")
    playIc.uri = "pkg:/images/ui/play.png"
    playIc.translation = [textX+72, 842] : playIc.width = 28 : playIc.height = 28
    playIc.loadWidth = 28 : playIc.loadHeight = 28 : playIc.loadDisplayMode = "scaleToFit"
    play = g.CreateChild("Label")
    play.translation = [textX+104, 820] : play.width = 210 : play.height = 72
    play.text = "Reproducir" : play.font = ThemeFont(24, true) : play.color = "0xFFFFFFFF"
    if m.vodRetainedDetail <> invalid then play.text = "Continuar"
    if resume <> invalid
        play.text = "Continuar viendo" : play.font = ThemeFont(20,true)
    end if
    play.horizAlign = "center" : play.vertAlign = "center"
    favoriteX = textX+360
    if resume <> invalid
        restartBg = g.CreateChild("Rectangle")
        restartBg.translation = [textX+360,820] : restartBg.width = 340 : restartBg.height = 72
        restartBg.color = Tern(m.vodDetailRegion = "restart" and m.vodDetailRailFocused <> true, THEME_ACCENT(), "0x101F38E8")
        if m.vodDetailRegion = "restart" and m.vodDetailRailFocused <> true
            restartRing = g.CreateChild("FocusFrame")
            restartRing.translation = [textX+360,820] : restartRing.frameWidth = 340 : restartRing.frameHeight = 72
        end if
        restart = g.CreateChild("Label")
        restart.id = "vodMovieRestartAction"
        restart.translation = [textX+370,820] : restart.width = 320 : restart.height = 72
        restart.text = "Reproducir desde el principio" : restart.font = ThemeFont(20,true) : restart.color = THEME_TEXT()
        restart.wrap = true : restart.maxLines = 2 : restart.horizAlign = "center" : restart.vertAlign = "center"
        favoriteX = textX+720
    end if
    favoriteShown = false
    if m.favoritesScope <> invalid then favoriteShown = RenderVodDetailFavorite(g,favoriteX,820,72,72)
    hint = g.CreateChild("Label")
    hint.translation = [textX, 922] : hint.width = hintWidth : hint.height = 34
    if leftInformation then hint.wrap = true : hint.maxLines = 2 : hint.height = 52
    hint.text = "OK Reproducir  ·  Atrás Regresar" : hint.font = ThemeFont(16, false) : hint.color = THEME_MUTED()
    if resume <> invalid then hint.text = "← → Elegir acción · OK Confirmar · Atrás Regresar"
    if m.vodRetainedDetail <> invalid then hint.text = "En pausa · OK Continuar · Atrás Regresar"
    if favoriteShown
        hint.text += " · → Favoritos"
        if m.vodDetailRegion = "favorite" then hint.text = "OK Confirmar · ← Reproducir · Atrás Regresar"
    end if
    if m.rail <> invalid and m.rail.visible = true and m.vodRetainedDetail = invalid
        if m.vodDetailRegion <> "favorite" then hint.text = "← Menú · " + hint.text
        if m.vodDetailRailFocused = true then hint.text = "→ Volver a la ficha · OK Elegir sección"
    end if
    m.vodResumeHint = hint
    if relatedRows <> invalid then RenderRelatedMovieStrip(g, relatedRows)
end sub
sub RenderVodSeriesDetail(g as Object)
    item = m.vodDetailSeries
    data = m.vodDetailData
    layout = ResolveVodDetailLayout(item, data, true)
    RenderVodDetailArtwork(g, layout)
    textWidth = 1750 - layout.textX
    title = g.CreateChild("Label")
    title.id = "vodDetailTitle"
    title.translation = [layout.textX, 96] : title.width = textWidth : title.height = 100
    title.wrap = true : title.maxLines = 2 : title.ellipsisText = "..."
    title.text = VodSeriesHeading(item, data) : title.font = ThemeFont(36, true) : title.color = THEME_TEXT()
    meta = g.CreateChild("Label")
    meta.id = "vodDetailMetadata"
    meta.translation = [layout.textX, 206] : meta.width = textWidth : meta.height = 34
    meta.text = VodSecondaryLine(item, data) : meta.font = ThemeFont(18, false) : meta.color = THEME_ACCENT_LT()
    synopsis = g.CreateChild("Label")
    synopsis.id = "vodDetailSynopsis"
    synopsis.translation = [layout.textX, 252] : synopsis.width = textWidth : synopsis.height = 130
    synText = VodSynopsis(item, data)
    m.vodSynopsisText = synText
    if synText = "" and m.vodDetailLoading = true then synText = "Cargando sinopsis..."
    if synText = "" then synText = "Sin sinopsis disponible."
    synopsis.text = synText
    synopsis.font = ThemeFont(19, false) : synopsis.color = "0xE2E8F0FF"
    synopsis.wrap = true : synopsis.maxLines = 4
    if m.vodSynopsisText <> "" and not m.vodDetailLoading and m.vodSeasonRequest = invalid
        synopsis.height = 130
        readHint = g.CreateChild("Label")
        readHint.translation = [layout.textX, 386] : readHint.width = textWidth : readHint.height = 28
        readHint.text = "* Leer sinopsis" : readHint.font = ThemeFont(16, true) : readHint.color = THEME_ACCENT_LT()
    end if
    AddVodTechnicalTags(g, item, data, 410, 420)
    if m.vodDetailRegion = "favorite" and CurrentVodDetailFavorite() = invalid then m.vodDetailRegion = "seasons"
    favoriteShown = false
    if m.favoritesScope <> invalid then favoriteShown = RenderVodDetailFavorite(g,layout.textX,466,48,48)
    watchRecords = []
    m.vodSeriesResumeAction = invalid
    if not m.vodDetailLoading
        for each group in m.vodDetailSeasons
            if HasPlayableEpisodeId(group.seasonId)
                watchRecords = ReadVodWatchSnapshot()
                exit for
            end if
        end for
        m.vodSeriesResumeAction = CurrentSeriesResumeAction(watchRecords)
    end if
    if m.vodSeriesResumeAction = invalid and m.vodDetailRegion = "series_resume" then m.vodDetailRegion = "seasons"
    if m.vodSeriesResumeAction <> invalid
        actionX = layout.textX
        if favoriteShown then actionX += 66
        actionBg = g.CreateChild("Rectangle")
        actionBg.translation = [actionX,466] : actionBg.width = 310 : actionBg.height = 48
        actionFocused = m.vodDetailRegion = "series_resume" and m.vodDetailRailFocused <> true
        actionBg.color = Tern(actionFocused,THEME_ACCENT(),"0x101F38E8")
        if actionFocused
            actionRing = g.CreateChild("FocusFrame")
            actionRing.translation = actionBg.translation : actionRing.frameWidth = 310 : actionRing.frameHeight = 48
        end if
        action = g.CreateChild("Label")
        action.id = "vodSeriesResumeAction"
        action.translation = actionBg.translation : action.width = 310 : action.height = 48
        action.text = "Continuar episodio" : action.font = ThemeFont(22,true) : action.color = THEME_TEXT()
        action.horizAlign = "center" : action.vertAlign = "center"
    end if
    seasonsTitle = g.CreateChild("Label")
    seasonsTitle.translation = [104, 520] : seasonsTitle.width = 600 : seasonsTitle.height = 40
    seasonsTitle.text = "TEMPORADAS" : seasonsTitle.font = ThemeFont(20, true) : seasonsTitle.color = THEME_ACCENT_LT()
    if favoriteShown
        seasonsTitle.text += " · ↑ Favoritos"
        if m.vodDetailRegion = "favorite" then seasonsTitle.text = "TEMPORADAS · ↓ Volver"
    end if
    if m.vodSeriesResumeAction <> invalid
        seasonsTitle.text = "TEMPORADAS · ↑ Acciones"
        if m.vodDetailRegion = "series_resume" then seasonsTitle.text = "TEMPORADAS · ↓ Volver"
    end if
    episodesTitle = g.CreateChild("Label")
    episodesTitle.translation = [104, 632] : episodesTitle.width = 1606 : episodesTitle.height = 40
    episodesTitle.text = "EPISODIOS" : episodesTitle.font = ThemeFont(20, true) : episodesTitle.color = THEME_ACCENT_LT()
    if m.vodDetailLoading then return
    if m.vodDetailSeasons.Count() = 0
        empty = g.CreateChild("Label")
        empty.translation = [104, 590] : empty.width = 1100 : empty.height = 48
        empty.text = "No se recibieron episodios para esta serie." : empty.font = ThemeFont(20, false) : empty.color = THEME_MUTED()
        return
    end if
    seasonViewport = ResolveVodEpisodeCardViewport(m.vodDetailSeasons.Count(),m.vodDetailSeasonIdx,2)
    firstSeason = seasonViewport.first : lastSeason = seasonViewport.last
    ' Numerar opciones por identidad dentro de la lista completa, no sólo
    ' las filas visibles. Dos IDs distintos pueden declarar el mismo número.
    seasonOptions = {}
    for each candidate in m.vodDetailSeasons
        candidateNumber = CanonicalVodNumber(VodVisibleNumber(SafeStr(candidate.key),candidate.seasonId))
        if candidateNumber <> "" and HasPlayableEpisodeId(candidate.seasonId)
            if seasonOptions[candidateNumber] = invalid
                choices = {}
                choices.SetModeCaseSensitive()
                seasonOptions[candidateNumber] = choices
            end if
            choices = seasonOptions[candidateNumber]
            candidateId = SafeStr(candidate.seasonId)
            if not choices.DoesExist(candidateId) then choices[candidateId] = choices.Count()+1
        end if
    end for
    for i = firstSeason to lastSeason
        x = 104 + (i - firstSeason) * 322
        focused = (m.vodDetailRegion = "seasons" and i = m.vodDetailSeasonIdx and m.vodDetailRailFocused <> true)
        row = g.CreateChild("Rectangle")
        row.translation = [x, 570] : row.width = 310 : row.height = 50
        row.color = Tern(focused, THEME_ACCENT(), Tern(i = m.vodDetailSeasonIdx, "0x174D76E8", "0x101F38DC"))
        if focused
            sRing = g.CreateChild("FocusFrame")
            sRing.translation = [x, 570] : sRing.frameWidth = 310 : sRing.frameHeight = 50
        end if
        label = g.CreateChild("Label")
        label.translation = [x + 14, 570] : label.width = 282 : label.height = 50
        seasonLabel = "Temporada sin número"
        group = m.vodDetailSeasons[i]
        if group.key = "" and group.seasonId = invalid then seasonLabel = "Episodios"
        number = CanonicalVodNumber(VodVisibleNumber(SafeStr(group.key), group.seasonId))
        if number <> ""
            seasonLabel = "Temporada " + number
            choices = seasonOptions[number]
            if choices <> invalid and HasPlayableEpisodeId(group.seasonId)
                optionNumber = choices[SafeStr(group.seasonId)]
                if choices.Count() > 1 and optionNumber <> invalid
                    ordinal% = optionNumber
                    optionCount% = choices.Count()
                    seasonLabel += " · opción " + Str(ordinal%).Trim() + " de " + Str(optionCount%).Trim()
                    label.wrap = true : label.maxLines = 2
                end if
            end if
        end if
        label.text = seasonLabel : label.font = ThemeFont(17, focused) : label.color = "0xFFFFFFFF"
        label.vertAlign = "center" : label.ellipsisText = "..."
    end for
    season = m.vodDetailSeasons[m.vodDetailSeasonIdx]
    if season.ownerUnresolved = true
        status = g.CreateChild("Label")
        status.translation = [104, 676] : status.width = 1100 : status.height = 48
        status.font = ThemeFont(20, false) : status.color = THEME_MUTED()
        status.text = "No se pudo verificar esta temporada. Selecciona otra."
        return
    end if
    eps = season.episodes
    if eps.Count() = 0 and season.seasonId <> invalid
        status = g.CreateChild("Label")
        status.translation = [104, 676] : status.width = 1100 : status.height = 48
        status.font = ThemeFont(20, false) : status.color = THEME_MUTED()
        if m.vodSeasonRequest <> invalid
            status.text = "Cargando episodios…"
        else if season.failed = true
            status.text = "No se pudieron cargar los episodios. Presiona OK para reintentar."
        else if season.loaded = true
            status.text = "No se recibieron episodios para esta temporada."
        else
            status.text = "Presiona OK para cargar los episodios."
        end if
        return
    end if
    if m.vodDetailEpisodeIdx >= eps.Count() then m.vodDetailEpisodeIdx = 0
    viewport = ResolveVodEpisodeCardViewport(eps.Count(),m.vodDetailEpisodeIdx)
    firstEp = viewport.first : lastEp = viewport.last
    watchSeasonId = ""
    if HasPlayableEpisodeId(season.seasonId) then watchSeasonId = SafeStr(season.seasonId)
    for i = firstEp to lastEp
        ep = eps[i]
        card = VodEpisodeCardGeometry(i-firstEp)
        artwork = VodEpisodeOwnArtwork(ep,[item,data])
        hasArtwork = ImageUrlsForItem(artwork).Count() > 0
        titleY = 178 : trackY = 174 : markerY = 236
        if not hasArtwork
            card.height = 114
            titleY = 10 : trackY = 64 : markerY = 76
        end if
        x = card.x : y = card.y
        focused = (m.vodDetailRegion = "episodes" and i = m.vodDetailEpisodeIdx and m.vodDetailRailFocused <> true)
        row = g.CreateChild("Rectangle")
        row.translation = [x,y] : row.width = card.width : row.height = card.height
        row.color = Tern(focused, THEME_ACCENT(), "0x101F38DC")
        if focused
            eRing = g.CreateChild("FocusFrame")
            eRing.translation = [x,y] : eRing.frameWidth = card.width : eRing.frameHeight = card.height
        end if
        if hasArtwork
            thumb = g.CreateChild("Poster")
            thumb.translation = [x+10,y+10]
            panorama = VodPanoramicSources(artwork)
            if panorama.Count() > 0
                SetupEpisodePoster(thumb,panorama,card.artWidth,card.artHeight,"scaleToFit",artwork)
            else
                SetupEpisodePoster(thumb,artwork,card.artWidth,card.artHeight,"scaleToFit")
            end if
        end if
        epNo = VodVisibleNumber(EpisodeNumberText(ep), ep.contentId)
        epName = VodDetailTitle(ep, invalid, "", title.text, VodVisibleNumber(SafeStr(season.key)), epNo)
        if epName = ""
            epName = "Episodio"
            if epNo <> "" then epName = epName + " " + epNo
        else if epNo <> ""
            epName = "E" + epNo + "  ·  " + epName
        end if
        label = g.CreateChild("Label")
        label.translation = [x+10,y+titleY] : label.width = card.artWidth : label.height = 52
        label.text = epName : label.font = ThemeFont(17,focused) : label.color = "0xFFFFFFFF"
        label.wrap = true : label.maxLines = 2 : label.ellipsisText = "..."
        progress = invalid
        if watchSeasonId <> "" and HasPlayableEpisodeId(ep.contentId)
            progress = VodEpisodeWatchPresentation(watchRecords, SafeStr(ep.contentId), watchSeasonId)
            if progress <> invalid
                marker = g.CreateChild("Label")
                marker.translation = [x+10,y+markerY] : marker.width = 174 : marker.height = 24
                marker.text = progress.label : marker.font = ThemeFont(15, false) : marker.color = THEME_MUTED()
                if progress.fraction <> invalid
                    track = g.CreateChild("Rectangle")
                    track.id = "episodeProgressTrack" + i.ToStr()
                    track.translation = [x+10,y+trackY] : track.width = card.artWidth : track.height = 4
                    track.color = "0x334B66FF"
                    fill = g.CreateChild("Rectangle")
                    fill.id = "episodeProgressFill" + i.ToStr()
                    fill.translation = track.translation : fill.width = Int(card.artWidth * progress.fraction) : fill.height = 4
                    fill.color = THEME_ACCENT()
                end if
            end if
        end if
        detailLabel = VodEpisodeDurationLabel(ep,progress)
        if detailLabel = "" then detailLabel = VodCodecForItem(ep)
        if detailLabel <> ""
            tag = g.CreateChild("Label")
            tag.translation = [x+188,y+markerY] : tag.width = 110 : tag.height = 24
            tag.text = detailLabel : tag.font = ThemeFont(14, true) : tag.color = "0xD8DBE4FF"
            tag.horizAlign = "right" : tag.vertAlign = "center" : tag.ellipsisText = "..."
        end if
    end for
    if eps.Count() > 0
        hint = g.CreateChild("Label")
        hint.translation = [104,954] : hint.width = 1604 : hint.height = 32
        hint.font = ThemeFont(16,false) : hint.color = THEME_MUTED()
        if m.vodDetailRegion = "episodes"
            hint.text = "← → Episodios · ↑ Temporadas · OK Abrir ficha"
        else
            hint.text = "← → Temporadas · ↓ u OK Ver episodios"
        end if
        if m.rail <> invalid and m.rail.visible = true and m.vodRetainedDetail = invalid
            hint.text += " · ← al inicio: Menú"
            if m.vodDetailRailFocused = true then hint.text = "→ Volver a temporadas y episodios · OK Elegir sección"
        end if
    end if
    if m.episodeArtworkOwners <> invalid then FinishEpisodeArtworkBatch()
end sub
sub OpenVodEpisodeDetail(ep as Object)
    season = m.vodDetailSeasons[m.vodDetailSeasonIdx]
    if season.ownerUnresolved = true then return
    m.vodSynopsisExpanded = false
    m.vodSynopsisReader = invalid
    m.vodSynopsisText = ""
    m.vodDetailSeriesData = m.vodDetailData
    m.vodDetailItem = ep
    m.vodDetailData = ep
    m.vodDetailMode = "episode"
    m.vodDetailRegion = "play"
    RenderVodDetail()
    seriesId = ""
    if m.vodDetailSeries <> invalid then seriesId = SafeStr(m.vodDetailSeries.contentId)
    if HasPlayableEpisodeId(season.seasonId) then seriesId = SafeStr(season.seasonId)
    m.vodEpisodeParentId = seriesId
    ProbeDetailItemCodec(ep, true, seriesId)
end sub
sub ReturnToVodSeriesDetail()
    if m.vodRetainedDetail <> invalid then ClosePlayer(false)
    m.vodSynopsisExpanded = false
    m.vodSynopsisReader = invalid
    m.vodSynopsisText = ""
    RetireVodDetailProbe()
    m.vodDetailMode = "series"
    m.vodDetailItem = m.vodDetailSeries
    m.vodDetailData = m.vodDetailSeriesData
    m.vodDetailRegion = "episodes"
    RenderVodDetail()
end sub
sub StartVodDetailPlayback(choice = "start" as String, selectedResume = invalid as Dynamic)
    if m.vodDetailContextRetired = true then return
    origin = m.vodDetailViewContext
    if origin <> invalid
        if m.vodDetailLoading = true then return
        if origin.catalogContext = invalid or origin.scope <> CurrentWatchScope() or origin.catalogContext <> CurrentPortalCatalogContext()
            m.vodDetailContextRetired = true
            CloseVodDetail()
            return
        end if
    end if
    if IsHomeShelf("favorites")
        if not IsWatchScope(m.homeFavoriteScope) or m.homeFavoriteScope <> CurrentWatchScope() then return
    end if
    if m.vodRetainedDetail <> invalid
        if choice = "choose" and ResumeRetainedVodDetail() then return
        ClosePlayer(false)
    end if
    it = m.vodDetailItem
    homeContinue = false
    if it._homeContinueScope <> invalid and m.NAV <> invalid
        if m.NAV[m.navIdx].id = "home" then homeContinue = IsHomeShelf()
    end if
    if homeContinue and not IsCurrentHomeContinueItem(it) then return
    homeRecent = IsHomeShelf("recent")
    if homeRecent and not IsCurrentHomeRecentItem(it) then return
    seriesPlayback = (m.vodDetailMode = "episode")
    seriesId = ""
    if seriesPlayback and m.vodDetailSeries <> invalid then seriesId = SafeStr(m.vodDetailSeries.contentId)
    if seriesPlayback and SafeStr(m.vodEpisodeParentId) <> "" then seriesId = m.vodEpisodeParentId
    if not seriesPlayback and (m.NAV[m.navIdx].id = "history" or homeContinue or homeRecent) and it._historySeriesMode = true
        seriesPlayback = true
        seriesId = SafeStr(it._historySeriesContentId)
    end if
    if choice = "choose"
        if m.vodResumeHint <> invalid then m.vodResumeHint.text = "OK Reproducir  ·  Atrás Regresar"
        offered = OfferVodResumeChoice(SafeStr(it.contentId), seriesId)
        if offered = invalid
            if m.vodResumeHint <> invalid then m.vodResumeHint.text = "No se pudo mostrar la opción. OK: reintentar"
            m.top.SetFocus(true)
            return
        end if
        if offered then return
    end if
    if selectedResume <> invalid
        if selectedResume.scope = invalid or selectedResume.scope <> CurrentWatchScope() then return
        if selectedResume.contentId <> SafeStr(it.contentId) or selectedResume.seriesId <> seriesId then return
    end if
    if choice = "resume"
        if selectedResume = invalid then return
        m.vodDetailOverlay.visible = false
        StartVodPlayback(it, seriesPlayback, seriesId, selectedResume)
    else
        m.vodDetailOverlay.visible = false
        StartVodPlayback(it, seriesPlayback, seriesId)
    end if
end sub
function OfferVodResumeChoice(contentId as String, seriesId as String) as Dynamic
    scope = CurrentWatchScope()
    if scope = invalid then return false
    position = ReadVodWatchPosition(contentId, seriesId)
    if position = invalid then return false
    if scope <> CurrentWatchScope() then return invalid
    RetireVodDetailWarning()
    dlg = CreateObject("roSGNode", "StandardMessageDialog")
    if dlg = invalid then return invalid
    m.vodDetailWarning = dlg
    choices = ["resume","start","cancel"]
    labels = ["Continuar viendo", "Reproducir desde el principio", "Cancelar"]
    if VodResumePreference() = "start"
        choices = ["start","resume","cancel"]
        labels = ["Reproducir desde el principio", "Continuar viendo", "Cancelar"]
    end if
    ' Conservar el significado de la selección aunque cambie la preferencia.
    m.vodResumeChoice = {mode:"resume", scope:scope, contentId:contentId, seriesId:seriesId, position:position, choices:choices}
    dlg.title = "Continuar viendo"
    dlg.message = ["Tienes progreso guardado para este contenido."]
    dlg.buttons = labels
    if not dlg.ObserveField("buttonSelected", "OnVodResumeChoice") or not dlg.ObserveField("wasClosed", "OnVodResumeChoice")
        RetireVodDetailWarning()
        return invalid
    end if
    scene = m.top.GetScene()
    if scene = invalid
        RetireVodDetailWarning()
        return invalid
    end if
    scene.dialog = dlg
    return true
end function
sub OnVodResumeChoice(event as Object)
    dlg = event.GetRoSGNode()
    if dlg = invalid or m.vodDetailWarning = invalid then return
    if not dlg.IsSameNode(m.vodDetailWarning) then return
    request = m.vodResumeChoice
    RetireVodDetailWarning()
    if request = invalid or not m.vodDetailOverlay.visible then return
    if request.scope = invalid or request.scope <> CurrentWatchScope()
        m.top.SetFocus(true)
        return
    end if
    if event.GetField() = "buttonSelected"
        selected = event.GetData()
        if selected = 0 or selected = 1
            if request.choices <> invalid
                choice = request.choices[selected]
                if choice = "resume" or choice = "start"
                    StartVodDetailPlayback(choice, request)
                    return
                end if
            end if
        end if
    end if
    m.top.SetFocus(true)
end sub
sub PlayVodDetail(choice = "choose" as String, selectedResume = invalid as Dynamic)
    if m.vodDetailLoading = true then return
    if m.vodDetailContextRetired = true then return
    if choice <> "choose"
        if choice <> "start" and choice <> "resume" then return
        if not ValidateMovieDetailResume(selectedResume) then return
    end if
    origin = m.vodDetailViewContext
    if origin <> invalid
        if origin.catalogContext = invalid or origin.scope <> CurrentWatchScope() or origin.catalogContext <> CurrentPortalCatalogContext()
            m.vodDetailContextRetired = true
            CloseVodDetail()
            return
        end if
    end if
    if m.vodRetainedDetail <> invalid
        if ResumeRetainedVodDetail() then return
        ClosePlayer(false)
    end if
    ' El historial no identifica cuál fuente se resolverá en esta reproducción.
    codec = Hardware_CodecFromMetadata(m.vodDetailItem)
    supported = Hardware_CodecSupported(m.top.hardwareInfo, codec)
    if codec <> "" and supported = false and PcBridge_LoadHost() = ""
        dlg = CreateObject("roSGNode", "StandardMessageDialog")
        dlg.title = "Compatibilidad de video"
        dlg.message = ["El catálogo indica " + codec + ". Este Roku reporta que no lo admite. Podemos buscar otra fuente compatible."]
        dlg.buttons = ["Buscar variante compatible", "Cancelar"]
        RetireVodDetailWarning()
        m.vodDetailWarning = dlg
        if choice <> "choose" then m.vodResumeChoice = {mode:"movieDirect",choice:choice,selection:selectedResume}
        dlg.ObserveField("buttonSelected", "OnVodDetailWarning")
        dlg.ObserveField("wasClosed", "OnVodDetailWarning")
        m.top.GetScene().dialog = dlg
        return
    end if
    StartVodDetailPlayback(choice,selectedResume)
end sub
sub OnVodDetailWarning(event as Object)
    dlg = event.GetRoSGNode()
    if dlg = invalid or m.vodDetailWarning = invalid then return
    if not dlg.IsSameNode(m.vodDetailWarning) then return
    accepted = (event.GetField() = "buttonSelected" and event.GetData() = 0)
    request = m.vodResumeChoice
    if request <> invalid and request.mode = "movieDirect" and accepted
        scene = m.top.GetScene()
        if scene = invalid or scene.dialog = invalid then accepted = false
        if accepted then accepted = scene.dialog.IsSameNode(dlg)
    end if
    RetireVodDetailWarning()
    if accepted
        if request <> invalid and request.mode = "movieDirect"
            if ValidateMovieDetailResume(request.selection) then StartVodDetailPlayback(request.choice,request.selection)
        else
            StartVodDetailPlayback("choose")
        end if
    else
        m.top.SetFocus(true)
    end if
end sub
sub RetireVodDetailWarning()
    if m.vodEpisodeSeasonRequest <> invalid then RetireVodEpisodeSeasonRequest()
    m.vodResumeChoice = invalid
    dlg = m.vodDetailWarning
    m.vodDetailWarning = invalid
    if dlg = invalid then return
    dlg.UnobserveField("buttonSelected")
    dlg.UnobserveField("wasClosed")
    dlg.close = true
end sub
sub CancelVodSeasonRequest()
    if m.vodSeasonRequest = invalid then return
    m.vodSeasonRequest = invalid
    RetireVodDetailTask()
end sub

sub RememberVodEpisodeFocus()
    season = m.vodDetailSeasons[m.vodDetailSeasonIdx]
    idx = m.vodDetailEpisodeIdx
    if idx < 0 or idx >= season.episodes.Count() then return
    contentId = season.episodes[idx].contentId
    if HasPlayableEpisodeId(contentId) then season.selectedEpisodeId = SafeStr(contentId)
end sub

sub RestoreVodEpisodeFocus(season as Object)
    m.vodDetailEpisodeIdx = 0
    selectedId = season.selectedEpisodeId
    if selectedId = invalid then return
    for idx = 0 to season.episodes.Count() - 1
        contentId = season.episodes[idx].contentId
        if HasPlayableEpisodeId(contentId) and SafeStr(contentId) = selectedId
            m.vodDetailEpisodeIdx = idx
            return
        end if
    end for
end sub

sub EnterVodSeasonEpisodes()
    if m.vodSeasonRequest <> invalid or m.vodDetailLoading = true then return
    season = m.vodDetailSeasons[m.vodDetailSeasonIdx]
    if season.ownerUnresolved = true then return
    if season.seasonId = invalid or season.loaded = true
        if season.episodes.Count() = 0 then return
        if m.vodDetailRegion <> "episodes" then RestoreVodEpisodeFocus(season)
        m.vodDetailRegion = "episodes"
        return
    end if
    if m.vodDetailRequestOwner <> invalid or m.vodDetailSeries = invalid then return
    titleId = SafeStr(m.vodDetailSeries.contentId)
    if titleId = "" then return
    key = VodMetadataCacheKey("season", m.vodDetailSeries, season.seasonId, "0")
    if season.failed <> true
        cached = ReadVodMetadataCache(key)
        if cached <> invalid
            ApplyVodSeasonData(season, season.seasonId, cached, invalid, true, true)
            return
        end if
    end if
    season.failed = false
    m.vodSeasonRequest = {titleId:titleId, seasonId:season.seasonId, index:m.vodDetailSeasonIdx}
    if not StartVodDetailRequest(season.seasonId, "0")
        m.vodSeasonRequest = invalid
        season.failed = true
        return
    end if
end sub

function IsAvailableVodSeasonRow(row as Object) as Boolean
    return VodCatalogRowContextAllowed(row) and not IsLocked(row)
end function

sub FinishVodSeasonResponse(event as Object, hasResponse as Boolean)
    request = m.vodSeasonRequest
    m.vodSeasonRequest = invalid
    if request = invalid then return
    if m.vodDetailMode <> "series" or m.vodDetailSeries = invalid then return
    if SafeStr(m.vodDetailSeries.contentId) <> request.titleId or m.vodDetailSeasonIdx <> request.index then return
    if request.index < 0 or request.index >= m.vodDetailSeasons.Count() then return
    season = m.vodDetailSeasons[request.index]
    if season = invalid or season.seasonId <> request.seasonId then return
    data = invalid
    if hasResponse then data = Api_ParseOp(event.GetData())
    key = VodMetadataCacheKey("season", m.vodDetailSeries, request.seasonId, "0")
    ApplyVodSeasonData(season, request.seasonId, data, key, hasResponse)
end sub
sub ApplyVodSeasonData(season as Object, seasonId as String, data as Dynamic, cacheKey as Dynamic, hasResponse = true as Boolean, fromCache = false as Boolean)
    season.failed = true
    trace = {stage:"season", result:"request_error", received:0, admitted:0}
    if hasResponse
        trace.result = "invalid_response"
        if Type(data) = "roAssociativeArray"
            ad = data.assetData
            if ad = invalid then ad = data
            if Type(ad) = "roAssociativeArray" and Type(ad.simpleProgramList) = "roArray" then trace.received = ad.simpleProgramList.Count()
            admittedScope = Type(ad) = "roAssociativeArray"
            if admittedScope
                for each field in ["_historyScope","_homeContinueScope"]
                    explicitScope = ad[field]
                    if explicitScope <> invalid
                        if not IsWatchScope(explicitScope) or explicitScope <> CurrentWatchScope() then admittedScope = false
                    end if
                end for
            end if
            if admittedScope and (ad.contentId = invalid or (HasPlayableEpisodeId(ad.contentId) and SafeStr(ad.contentId) = seasonId)) and IsAvailableVodSeasonRow(ad) and Type(ad.simpleProgramList) = "roArray"
                episodes = AdmitVodEpisodes(ad.simpleProgramList, m.vodDetailSeries, HasPlayableEpisodeId, IsAvailableVodSeasonRow, FirstImageUrl, ad, m.vodDetailSeriesData)
                OrderVisibleVodEpisodes(episodes)
                if episodes.Count() > 0 or IsRecognizableVodEpisodeList(ad.simpleProgramList, HasPlayableEpisodeId, VodCatalogRowContextAllowed)
                    trace.result = "accepted"
                    RememberVodMetadataCache(cacheKey, ad)
                    trace.admitted = episodes.Count()
                    season.episodes = episodes
                    season.loaded = true
                    season.failed = false
                    if episodes.Count() > 0
                        RestoreVodEpisodeFocus(season)
                        m.vodDetailRegion = "episodes"
                    end if
                end if
            end if
        end if
    end if
    if not fromCache then print "XPR_VOD_TRACE " + FormatJson(trace)
    RenderVodDetail()
end sub

function HandleVodDetailKey(key as String) as Boolean
    if m.vodErrorActive then return HandleVodErrorKey(key)
    if m.vodSynopsisExpanded = true
        if key = "back" or key = "options"
            m.vodSynopsisExpanded = false
            RenderVodDetail()
            m.top.SetFocus(true)
            return true
        end if
        ' ScrollableText es el dueño nativo del desplazamiento.
        if key = "up" or key = "down" then return false
        return true
    end if
    if m.vodDetailRailFocused <> true
        if m.vodDetailMode = "movie" and (m.vodCacheActiveKey <> invalid or m.vodDetailRegion = "related")
            if m.vodDetailRegion = "related" or key = "down"
                if HandleRelatedMovieKey(key) then return true
            end if
        end if
        if m.vodDetailMode = "series" and m.vodDetailRegion = "series_resume"
            if key = "OK"
                ApplySeriesResumeAction()
            else if key = "down"
                m.vodDetailRegion = "seasons"
                RenderVodDetail()
            else if key = "left" and m.favoritesScope <> invalid
                if CurrentVodDetailFavorite() <> invalid
                    m.vodDetailRegion = "favorite"
                    RenderVodDetail()
                end if
            else if key = "back"
                CloseVodDetail()
            end if
            return true
        end if
        if m.vodDetailMode = "series" and m.vodSeriesResumeAction <> invalid
            if (m.vodDetailRegion = "seasons" and key = "up") or (m.vodDetailRegion = "favorite" and key = "right")
                m.vodDetailRegion = "series_resume"
                RenderVodDetail()
                return true
            end if
        end if
        if m.vodDetailRegion = "favorite"
            if key = "OK"
                if m.favoritesScope <> invalid
                    ApplyVodDetailFavorite()
                else
                    m.vodDetailRegion = Tern(m.vodDetailMode = "series","seasons","play")
                    RenderVodDetail()
                end if
            else if (key = "left" and m.vodDetailMode = "movie") or (key = "down" and m.vodDetailMode = "series")
                m.vodDetailRegion = Tern(m.vodDetailMode = "series","seasons","play")
                if m.vodDetailMode = "movie" and m.vodMovieResumeOffer <> invalid then m.vodDetailRegion = "restart"
                RenderVodDetail()
            else if key = "back"
                CloseVodDetail()
            end if
            return true
        end if
        if m.vodDetailMode = "movie" and m.vodMovieResumeOffer <> invalid
            if m.vodDetailRegion = "play" and key = "right"
                m.vodDetailRegion = "restart"
                RenderVodDetail()
                return true
            else if m.vodDetailRegion = "restart" and key = "left"
                m.vodDetailRegion = "play"
                RenderVodDetail()
                return true
            end if
        end if
        seekFavorite = (m.vodDetailMode = "movie" and (m.vodDetailRegion = "play" or m.vodDetailRegion = "restart") and key = "right") or (m.vodDetailMode = "series" and m.vodDetailRegion = "seasons" and key = "up")
        if seekFavorite and m.favoritesScope <> invalid
            favoriteOwner = CurrentVodDetailFavorite()
            if favoriteOwner <> invalid
                m.vodDetailRegion = "favorite"
                RenderVodDetail()
                AnnounceVodDetailFavorite(favoriteOwner.label)
                return true
            end if
        end if
    end if
    if m.rail <> invalid and m.rail.visible = true and m.NAV <> invalid and m.vodRetainedDetail = invalid
        if m.vodDetailRailFocused = true
            if key = "up" or key = "down"
                directionStep = Tern(key = "up",-1,1)
                nextIndex = m.navCursor + directionStep
                if nextIndex >= 0 and nextIndex < m.NAV.Count()
                    m.navCursor = nextIndex
                    RenderRail()
                end if
            else if key = "right" or key = "back"
                m.vodDetailRailFocused = false
                m.navCursor = m.navIdx
                RenderVodDetail()
            else if key = "OK"
                target = m.navCursor
                m.vodDetailRailFocused = false
                CloseVodDetail()
                m.region = "nav"
                m.navCursor = target
                RenderRail()
                if target <> m.navIdx
                    EnterContent()
                else
                    RenderGrid()
                end if
            end if
            return true
        end if
        leftEdge = m.vodDetailMode = "movie" or m.vodDetailMode = "episode"
        if m.vodDetailMode = "series"
            leftEdge = (m.vodDetailRegion = "seasons" and m.vodDetailSeasonIdx = 0) or (m.vodDetailRegion = "episodes" and m.vodDetailEpisodeIdx = 0)
        end if
        if key = "left" and leftEdge
            m.vodDetailRailFocused = true
            m.navCursor = m.navIdx
            RenderVodDetail()
            return true
        end if
    end if
    if key = "options"
        if m.vodSynopsisText <> invalid and m.vodSynopsisText <> "" and not m.vodDetailLoading and m.vodSeasonRequest = invalid
            m.vodSynopsisExpanded = true
            RenderVodDetail()
        end if
        return true
    end if
    if m.vodDetailMode = "movie" or m.vodDetailMode = "episode"
        if key = "OK" or key = "play"
            if m.vodDetailMode = "movie" and (m.vodMovieResumeOffer <> invalid or m.vodDetailRegion = "restart")
                offer = m.vodMovieResumeOffer
                if ValidateMovieDetailResume(offer)
                    choice = "resume"
                    if m.vodDetailRegion = "restart" then choice = "start"
                    PlayVodDetail(choice,offer)
                else
                    RenderVodDetail()
                end if
            else
                PlayVodDetail()
            end if
        else if key = "back"
            if m.vodDetailMode = "episode" then ReturnToVodSeriesDetail() else CloseVodDetail()
        end if
        return true
    end if
    if m.vodDetailMode <> "series" then return false
    if key = "back"
        CloseVodDetail()
        return true
    end if
    if m.vodDetailSeasons.Count() = 0 then return true
    if key = "left"
        if m.vodDetailRegion = "episodes"
            if m.vodDetailEpisodeIdx <= 0 then return true
            m.vodDetailEpisodeIdx--
            RememberVodEpisodeFocus()
        else if m.vodDetailSeasonIdx > 0
            CancelVodSeasonRequest()
            m.vodDetailSeasonIdx -= 1 : m.vodDetailEpisodeIdx = 0
        end if
    else if key = "right"
        if m.vodDetailRegion = "episodes"
            eps = m.vodDetailSeasons[m.vodDetailSeasonIdx].episodes
            if m.vodDetailEpisodeIdx >= eps.Count() - 1 then return true
            m.vodDetailEpisodeIdx++
            RememberVodEpisodeFocus()
        else if m.vodDetailRegion = "seasons" and m.vodDetailSeasonIdx < m.vodDetailSeasons.Count() - 1
            CancelVodSeasonRequest()
            m.vodDetailSeasonIdx += 1 : m.vodDetailEpisodeIdx = 0
        end if
    else if key = "up"
        if m.vodDetailRegion = "seasons"
            CancelVodSeasonRequest()
        else if m.vodDetailRegion = "episodes"
            RememberVodEpisodeFocus()
            m.vodDetailRegion = "seasons"
        end if
    else if key = "down"
        if m.vodDetailRegion = "seasons"
            EnterVodSeasonEpisodes()
        else if m.vodDetailRegion = "episodes"
            return true
        end if
    else if key = "OK"
        if m.vodDetailRegion = "seasons"
            EnterVodSeasonEpisodes()
        else
            eps = m.vodDetailSeasons[m.vodDetailSeasonIdx].episodes
            if m.vodDetailEpisodeIdx >= 0 and m.vodDetailEpisodeIdx < eps.Count()
                RememberVodEpisodeFocus()
                OpenVodEpisodeDetail(eps[m.vodDetailEpisodeIdx])
                return true
            end if
        end if
    end if
    RenderVodDetail()
    return true
end function
function HandleVodErrorKey(key as String) as Boolean
    if key = "left" or key = "right" or key = "up" or key = "down"
        m.vodErrorChoice = 1 - m.vodErrorChoice
        RenderVodDetail()
    else if key = "OK" or key = "play"
        if m.vodErrorChoice = 0
            ' El error no concede una nueva procedencia al título anterior.
            origin = m.vodDetailViewContext
            valid = m.vodDetailContextRetired <> true and Type(origin) = "roAssociativeArray"
            if valid
                valid = origin.DoesExist("scope") and origin.catalogContext <> invalid and origin.scope = CurrentWatchScope() and origin.catalogContext = CurrentPortalCatalogContext()
            end if
            if not valid or m.lastVodPlaybackItem = invalid
                m.vodErrorActive = false
                m.vodRetrySnapshot = invalid
                m.lastVodPlaybackItem = invalid
                m.vodDetailContextRetired = true
                CloseVodDetail()
                return true
            end if
            m.vodErrorActive = false
            retry = m.vodRetrySnapshot
            m.vodRetrySnapshot = invalid
            StartVodPlayback(m.lastVodPlaybackItem, m.lastVodPlaybackSeriesMode, m.lastVodPlaybackSeriesId, retry)
        else
            m.vodErrorActive = false
            m.vodRetrySnapshot = invalid
            CloseVodDetail()
        end if
    else if key = "back"
        m.vodErrorActive = false
        m.vodRetrySnapshot = invalid
        RenderVodDetail()
        m.top.SetFocus(true)
    end if
    return true
end function
function IsSeries(it as Object) as Boolean
    programType = LCase(SafeStr(it.programType).Trim())
    if programType <> "" then return programType = "teleplay"
    return SafeStr(it._searchResultKind) = "seriesList"
end function
sub OpenSeries(it as Object)
    if m.vodPageRequestOwner <> invalid then RetireCatalogItemTask()
    m.vodLoadingMore = false
    m.savedGrid = { items: m.items, rawItems: m.rawItems, gridIdx: m.gridIdx, rowOffset: m.rowOffset, title: m.sectionTitle.text }
    m.seriesContentId = SafeStr(it.contentId)
    m.seriesPoster    = FirstImageUrl(it)
    m.seriesMode      = true
    m.gridIdx   = 0
    m.rowOffset = 0
    m.gridState = "loading"
    m.sectionTitle.text = SafeStr(it.name)
    RenderHeader() : RenderGrid()
    previousTask = m.itemTask
    m.itemTask = invalid
    m.activeItemCacheKey = invalid
    m.activeItemCacheContext = invalid
    m.activeItemCatalogContext = invalid
    m.episodeErrorSeriesId = ""
    if previousTask <> invalid then previousTask.control = "STOP"
    candidate = Api_OpTask("itemData", { contentId: m.seriesContentId })
    if candidate <> invalid
        responseObserved = candidate.ObserveField("rawResp", "OnEpisodesResp")
        errorObserved = candidate.ObserveField("error", "OnItemsError")
        if responseObserved = true and errorObserved = true
            m.episodeErrorSeriesId = m.seriesContentId
            m.itemTask = candidate
            candidate.control = "RUN"
            return
        end if
        candidate.UnobserveField("rawResp")
        candidate.UnobserveField("error")
        candidate.control = "STOP"
    end if
    SetGridError("itemData", "operation_unavailable")
end sub
sub OnEpisodesResp(event as Object)
    sender = event.GetRoSGNode()
    if m.seriesMode <> true or sender = invalid or m.itemTask = invalid then return
    if not m.itemTask.IsSameNode(sender) then return
    if m.episodeErrorSeriesId = invalid or m.episodeErrorSeriesId = "" then return
    if m.episodeErrorSeriesId <> m.seriesContentId then return
    m.itemTask = invalid
    m.episodeErrorSeriesId = ""
    data = Api_ParseOp(event.GetData())
    eps = []
    if Type(data) = "roAssociativeArray"
        ad = data.assetData
        if ad = invalid then ad = data
        if Type(ad) = "roAssociativeArray" and Type(ad.simpleProgramList) = "roArray"
            for each episode in ad.simpleProgramList
                if Type(episode) = "roAssociativeArray"
                    if FirstImageUrl(episode) = "" then episode.posterUrl = m.seriesPoster
                    eps.Push(episode)
                end if
            end for
        end if
    end if
    m.rawItems  = eps
    m.gridIdx   = 0
    m.rowOffset = 0
    ApplyVodFilter(false)
    RenderHeader() : RenderGrid()
end sub
sub ExitSeries()
    previousTask = m.itemTask
    m.itemTask = invalid
    m.episodeErrorSeriesId = ""
    if previousTask <> invalid then previousTask.control = "STOP"
    m.seriesMode      = false
    m.seriesContentId = ""
    if m.savedGrid <> invalid
        m.rawItems  = m.savedGrid.rawItems
        m.items     = m.savedGrid.items
        m.gridIdx   = m.savedGrid.gridIdx
        m.rowOffset = m.savedGrid.rowOffset
        m.sectionTitle.text = m.savedGrid.title
        m.savedGrid = invalid
        ApplyVodFilter(true)
    end if
    m.gridState = Tern(m.items.Count() > 0, "ready", "empty")
    RenderHeader() : RenderGrid()
end sub
sub OpenItem(idx as Integer)
    if m.historyArtworkOwner <> invalid then RetireHistoryArtwork()
    if idx < 0 or idx >= m.items.Count() then return
    it = m.items[idx]
    nav = m.NAV[m.navIdx]
    if nav.id = "favs"
        if m.favoritesScope <> CurrentWatchScope()
            FavLoad(true)
            LoadFavoriteShelf()
            return
        end if
        if IsVodFavoriteShelf() and VodFavoriteKey(it) = ""
            LoadFavoriteShelf()
            return
        end if
    end if
    if nav.id = "home" and IsHomeShelf("overview")
        OpenHomeOverviewItem(idx)
        return
    end if
    if nav.id = "home" and IsHomeShelf("favorites")
        if not IsCurrentHomeFavoriteItem(it)
            LoadHomeFavoriteShelf()
            return
        end if
    end if
    if nav.id = "home" and IsHomeShelf("recent-live")
        OpenHomeRecentLiveItem(idx)
        return
    end if
    if nav.id = "home" and IsHomeShelf("recent")
        OpenHomeRecentItem(it)
        return
    end if
    if nav.id = "home" and IsHomeShelf()
        OpenHomeContinueItem(it)
        return
    end if
    if nav.id = "search" and m.searchViewScopeBound = true and SearchViewContextChanged()
        print "XPR_SEARCH_TRACE " + FormatJson({stage:"detail",result:"context_changed"})
        ClearRetiredSearchView()
        return
    end if
    vodContext = IsVodSection(nav.id) or nav.id = "search"
    if nav.id = "history" then vodContext = SafeStr(it._historyKind) = "vod"
    if vodContext and not HasVodSeasonRestrictionShape(it) then return
    if vodContext and not m.seriesMode
        if IsLocked(it) and m.adultUnlocked <> true
            if not HasPlayableEpisodeId(it.contentId) then return
            if not WatchContextId(SafeStr(it.contentId)) then return
            scope = CurrentWatchScope()
            for each field in ["_historyScope","_homeContinueScope"]
                explicitScope = it[field]
                if explicitScope <> invalid
                    if not IsWatchScope(explicitScope) or explicitScope <> scope then return
                end if
            end for
            m.adultPendingIdx = idx
            m.pinContext = "voddetail"
            m.pinVodDetailOwner = {scope:scope,navIdx:m.navIdx,catIdx:m.catIdx,contentId:SafeStr(it.contentId),series:IsSeries(it)}
            if not v4a10()
                PinShowCreate()
            else
                PinShowVerify()
            end if
            return
        end if
        if nav.id = "search"
            kind = "movie"
            if IsSeries(it) then kind = "series"
            print "XPR_SEARCH_TRACE " + FormatJson({stage:"detail",result:"dispatched",kind:kind})
        end if
        OpenVodDetail(it)
        return
    end if
    if vodContext
        codec = VodCodecForPreflight(it)
        codecKey = VodCodecKey(it)
        supported = Hardware_CodecSupported(m.top.hardwareInfo, codec)
        if codec <> "" and supported = false and m.codecWarningAcceptedKey <> codecKey and PcBridge_LoadHost() = ""
            ShowCodecWarning(idx, codec, codecKey)
            return
        end if
    end if
    if IsLocked(it) and not m.adultUnlocked
        if not vodContext
            pending = CaptureLivePinOwner(idx, false)
            if pending = invalid then return
            m.liveChannelPinOwner = pending
            m.pinContext = "channel"
        end if
        m.adultPendingIdx = idx
        if not v4a10()
            PinShowCreate()   ' primera vez: crear PIN
        else
            PinShowVerify()   ' ya tiene PIN: verificar
        end if
        return
    end if
    DoOpenItem(idx)
end sub
sub DoOpenItem(idx as Integer)
    if idx < 0 or idx >= m.items.Count() then return
    it = m.items[idx]
    nav = m.NAV[m.navIdx]
    vodContext = IsVodSection(nav.id) or nav.id = "search"
    if nav.id = "history" then vodContext = SafeStr(it._historyKind) = "vod"
    if vodContext
        if not HasVodSeasonRestrictionShape(it) then return
        if IsLocked(it) and m.adultUnlocked <> true then return
    end if
    if not vodContext
        if not IsLiveSection(nav.id)
            PlayLiveItem(idx, true)
            return
        end if
        samePlaying = (m.player.visible and not m.liveFullscreen and SafeStr(m.player.channelCode) <> "" and SafeStr(m.player.channelCode) = SafeStr(it.channelCode))
        if samePlaying
            playingIdx = LivePreviewRow()
            if playingIdx <> idx or not CanExpandLivePreview(playingIdx) then return
            m.liveFullscreen = true
            m.fullPanelMode = ""
            m.fullPanelFavFocus = false
            m.fullPanelWaiting = false
            m.content.visible = false
            m.rail.visible = false
            m.liveCatOverlay.visible = false
            m.player.displayMode = "fullscreen"
            m.player.poke = true
        else
            PlayLiveItem(idx, false)
            RenderGrid()
        end if
        return
    end if
    seriesMode = m.seriesMode
    seriesId = m.seriesContentId
    if nav.id = "history"
        seriesMode = (it._historySeriesMode = true)
        seriesId = SafeStr(it._historySeriesContentId)
    end if
    StartVodPlayback(it, seriesMode, seriesId)
end sub
sub StartVodPlayback(it as Object, seriesMode as Boolean, seriesId as String, retry = invalid as Dynamic)
    if m.player.menuActionOwnerEpoch = invalid then m.player.menuActionOwnerEpoch = 0
    m.player.menuActionOwnerEpoch++
    if m.vodResumeSeasonRequest <> invalid or m.vodResumeSeasonSnapshot <> invalid then RetireVodResumeSeason()
    m.player.liveNavigationAvailable = false
    if m.vodNearEndPanel <> invalid then RetireHomeVodNearEndNotice()
    m.vodNearEndCancelled = invalid
    if m.vodEpisodeSeasonRequest <> invalid then RetireVodEpisodeSeasonRequest()
    if m.vodRetainedDetail <> invalid then ClosePlayer(false)
    if m.episodeArtworkOwners <> invalid then RetireEpisodePosterArtwork()
    RetireVodDetailPoster()
    m.vodRetrySnapshot = invalid
    m.vodPlaybackScope = CurrentWatchScope()
    m.vodPlaybackCatalogContext = invalid
    if m.vodDetailViewContext <> invalid
        if m.vodDetailViewContext.scope = m.vodPlaybackScope then m.vodPlaybackCatalogContext = m.vodDetailViewContext.catalogContext
    end if
    m.lastVodPlaybackItem = it
    m.lastVodPlaybackSeriesMode = seriesMode
    m.lastVodPlaybackSeriesId = seriesId
    m.vodErrorActive = false
    m.seriesMode = seriesMode
    m.seriesContentId = seriesId
    m.activeVodCodecKey = VodCodecKey(it)
    m.player.displayMode = "fullscreen"
    m.liveFullscreen = false
    m.content.visible = false
    m.rail.visible = false
    m.liveCatOverlay.visible = false
    m.vodDetailOverlay.visible = false
    m.player.visible = true
    m.player.channelName = SafeStr(it.name)
    rawUrls = ImageUrlsForItem(it)
    if rawUrls.Count() = 0 and m.vodDetailData <> invalid
        rawUrls = ImageUrlsForItem(m.vodDetailData)
    end if
    if rawUrls.Count() = 0 and seriesMode
        if m.vodDetailSeries <> invalid then rawUrls = ImageUrlsForItem(m.vodDetailSeries)
        if rawUrls.Count() = 0 and SafeStr(m.seriesPoster) <> "" then rawUrls.Push(SafeStr(m.seriesPoster))
    end if
    posterUrls = ExpandPosterFallbacks(rawUrls)
    posterUri = ""
    if posterUrls.Count() > 0 then posterUri = posterUrls[0]
    m.player.vodPosterUrls = posterUrls
    m.player.channelLogo = posterUri
    m.player.channelCategory = m.sectionTitle.text
    m.player.channelNumber = ""
    m.player.columnId = Tern(seriesMode, 0, 87026)
    m.player.vodSeriesContentId = Tern(seriesMode, seriesId, "")
    if m.vodEpisodeNavigationEpoch = invalid then m.vodEpisodeNavigationEpoch = 0
    m.vodEpisodeNavigationEpoch += 1
    m.player.episodeNavigation = {}
    if seriesMode and m.episodeActionObserved = true
        navigation = BuildVodEpisodeNavigation(SafeStr(it.contentId), seriesId, m.vodEpisodeNavigationEpoch)
        if navigation.epoch <> invalid and m.vodRetainedPauseObserver = true then navigation.listAvailable = BuildRetainedSeasonRows(SafeStr(it.contentId),seriesId).Count() > 0
        m.player.episodeNavigation = navigation
    end if
    if retry = invalid then retry = {}
    m.player.vodRetryRequest = retry
    m.player.vodContentId = SafeStr(it.contentId)
    resumeSeasonCandidate = seriesMode and m.vodDetailMode = "movie" and m.episodeActionObserved = true and it._historySeriesMode = true and it._historySeriesContentId = seriesId
    it["_historySeriesMode"] = seriesMode
    it["_historySeriesContentId"] = seriesId
    historyItem = {}
    historyItem.Append(it)
    ' No reasignar una fila a un contexto que cambió durante el arranque.
    if historyItem._historyScope = invalid then historyItem._historyScope = m.vodPlaybackScope
    if m.vodDetailMode <> "" and Type(m.vodDetailItem) = "roAssociativeArray" and Type(m.vodDetailData) = "roAssociativeArray"
        if HasPlayableEpisodeId(m.vodDetailItem.contentId) and SafeStr(m.vodDetailItem.contentId) = SafeStr(it.contentId)
            detail = m.vodDetailData
            exactDetail = detail.contentId = invalid
            if not exactDetail and HasPlayableEpisodeId(detail.contentId) then exactDetail = SafeStr(detail.contentId) = SafeStr(it.contentId)
            if detail._historyScope <> invalid and detail._historyScope <> m.vodPlaybackScope then exactDetail = false
            if detail._homeContinueScope <> invalid and detail._homeContinueScope <> m.vodPlaybackScope then exactDetail = false
            if exactDetail and HasVodSeasonRestrictionShape(detail) and not IsLocked(detail)
                ' Conservar alternativas sólo del título de la ficha vigente.
                ' HistoryAdd valida y proyecta una imagen pública, sin guardar
                ' la lista de candidatos ni rutas firmadas.
                candidates = ImageUrlsForItem(it)
                for each candidate in ImageUrlsForItem(detail)
                    if candidates.Count() >= 32 then exit for
                    candidates.Push(candidate)
                end for
                historyItem.posterList = []
                for each candidate in candidates
                    historyItem.posterList.Push({fileUrl:candidate})
                end for
            end if
        end if
    end if
    HistoryAdd(historyItem, "vod")
    if resumeSeasonCandidate and m.vodDetailItem <> invalid
        if SafeStr(m.vodDetailItem.contentId) = SafeStr(it.contentId) then StartVodResumeSeason(it, seriesId)
    end if
end sub
sub ShowCodecWarning(idx as Integer, codec as String, codecKey as String)
    dlg = CreateObject("roSGNode", "StandardMessageDialog")
    dlg.title = "Compatibilidad de video"
    dlg.message = [codec + " fue identificado para este contenido, pero este Roku informó que no puede decodificarlo."]
    dlg.buttons = ["Intentar reproducir", "Cancelar"]
    RetireCodecWarning()
    m.codecPendingIdx = idx
    m.codecPendingSection = m.navIdx
    m.codecPendingKey = codecKey
    m.codecWarningDlg = dlg
    dlg.ObserveField("buttonSelected", "OnCodecWarningButton")
    dlg.ObserveField("wasClosed", "OnCodecWarningClosed")
    m.top.GetScene().dialog = dlg
end sub
sub OnCodecWarningButton(event as Object)
    dlg = event.GetRoSGNode()
    if dlg = invalid or m.codecWarningDlg = invalid then return
    if not dlg.isSameNode(m.codecWarningDlg) then return
    idx = m.codecPendingIdx
    section = m.codecPendingSection
    key = m.codecPendingKey
    accepted = (event.GetData() = 0)
    RetireCodecWarning()
    if accepted and m.navIdx = section and idx >= 0 and idx < m.items.Count()
        if key <> "" and VodCodecKey(m.items[idx]) = key
            m.codecWarningAcceptedKey = key
            OpenItem(idx)
            m.codecWarningAcceptedKey = ""
            return
        end if
    end if
    m.top.SetFocus(true)
end sub
sub OnCodecWarningClosed(event as Object)
    dlg = event.GetRoSGNode()
    if dlg = invalid or m.codecWarningDlg = invalid then return
    if not dlg.isSameNode(m.codecWarningDlg) then return
    RetireCodecWarning()
    m.top.SetFocus(true)
end sub
sub RetireCodecWarning()
    dlg = m.codecWarningDlg
    m.codecWarningDlg = invalid
    m.codecPendingIdx = -1
    m.codecPendingSection = -1
    m.codecPendingKey = ""
    if dlg = invalid then return
    dlg.UnobserveField("buttonSelected")
    dlg.UnobserveField("wasClosed")
    dlg.close = true
end sub
sub PlayLiveItem(idx as Integer, fullscreen as Boolean)
    if idx < 0 or idx >= m.items.Count() then return
    it = m.items[idx]
    if not HasVodSeasonRestrictionShape(it) then return
    catName = "TV en vivo"
    columnId = 76182
    inFavContext = (m.NAV[m.navIdx].id = "favs")
    if m.catIdx >= 0 and m.catIdx < m.categories.Count()
        catName = SafeStr(m.categories[m.catIdx].name)
        columnId = GetCatId(m.categories[m.catIdx])
        if IsFavCat(m.categories[m.catIdx]) then inFavContext = true
    end if
    if columnId <= 0
        if it._favColumnId <> invalid and CoerceInteger(it._favColumnId) > 0
            columnId = CoerceInteger(it._favColumnId)
        else if it._historyColumnId <> invalid and CoerceInteger(it._historyColumnId) > 0
            columnId = CoerceInteger(it._historyColumnId)
        else
            columnId = 76182
        end if
        if IsValidStr(SafeStr(it._favCategoryName)) then catName = SafeStr(it._favCategoryName)
    end if
    protected = IsLocked(it)
    if m.catIdx >= 0 and m.catIdx < m.categories.Count()
        if IsCatAdult(m.categories[m.catIdx]) then protected = true
    end if
    scope = CurrentWatchScope()
    nextGeneration = m.recoveryGeneration + 1
    if not m.recoveryInternal then nextGeneration++
    directSelection = not IsLiveSection(m.NAV[m.navIdx].id)
    sourceColumn = LiveFavoriteColumn(it._favColumnId)
    if sourceColumn = invalid then sourceColumn = LiveFavoriteColumn(it._historyColumnId)
    favoriteColumnVerified = sourceColumn <> invalid and sourceColumn = LiveFavoriteColumn(columnId)
    if not directSelection and m.catIdx >= 0 and m.catIdx < m.categories.Count()
        if not IsFavCat(m.categories[m.catIdx]) and LiveFavoriteColumn(columnId) <> invalid then favoriteColumnVerified = true
    end if
    ticket = {item:it, protected:protected, columnId:columnId, categoryName:catName, scope:scope, generation:nextGeneration, directSelection:directSelection, navId:m.NAV[m.navIdx].id, originRegion:m.region, favoriteColumnVerified:favoriteColumnVerified}
    ' Retirar las acciones emitidas antes de reemplazar al dueño Live.
    if m.player.menuActionOwnerEpoch = invalid then m.player.menuActionOwnerEpoch = 0
    m.player.menuActionOwnerEpoch++
    if not PublishLivePreviewOwner(ticket) then return
    ' Sólo el catálogo Live posee los atajos de canal y guía.
    m.player.liveNavigationAvailable = IsLiveSection(m.NAV[m.navIdx].id)
    if not m.recoveryInternal
        RecoveryCancel()
        m.recoveryTried = {}
        m.recoveryRetryUsed = false
    end if
    if m.liveChannelPinGrant <> invalid
        if not LiveChannelPinGrantMatches(it) then m.liveChannelPinGrant = invalid
    end if
    m.gridIdx = idx
    m.player.displayMode = Tern(fullscreen, "fullscreen", "embedded")
    m.liveFullscreen = fullscreen
    m.content.visible = not fullscreen
    m.rail.visible = not fullscreen
    m.player.visible = true
    m.player.channelName = SafeStr(it.name)
    m.player.channelLogo = FirstImageUrl(it)
    m.player.isFavorite = IsChannelFav(it)
    ' El destino de reproducción puede ser un fallback; no lo persistir
    ' como columna histórica de una selección directa sin evidencia.
    historyItem = {}
    historyItem.Append(it)
    historyColumn = LiveFavoriteColumn(columnId)
    if directSelection
        historyColumn = LiveFavoriteColumn(it._historyColumnId)
        if historyColumn = invalid then historyColumn = LiveFavoriteColumn(it._favColumnId)
    end if
    if historyColumn = invalid
        historyItem.Delete("_historyColumnId")
    else
        historyItem["_historyColumnId"] = historyColumn
    end if
    if historyItem._historyScope = invalid and IsWatchScope(scope) then historyItem._historyScope = scope
    m.pendingLiveSave = invalid
    if not protected and IsWatchScope(scope)
        saveCatId = Tern(inFavContext, "-99", columnId.ToStr())
        m.pendingLiveSave = {
            scope:scope, channelId: LiveStableId(it), channelCode: SafeStr(it.channelCode), apiId: SafeStr(it.id),
            categoryId: saveCatId, categoryName: catName, provider: LiveProviderId(), protected: false, historyItem:historyItem
        }
    end if
    m.player.channelCategory = catName
    m.player.channelNumber = (idx + 1).ToStr()
    m.player.columnId = columnId
    m.recoveryGeneration = nextGeneration
    m.player.requestGeneration = m.recoveryGeneration
    m.recoveryState = "LOADING"
    m.recoveryWasPlaying = false
    m.switchingLive = true
    RecoveryWatch("startup", 15)
    m.player.channelCode = it.channelCode
    HistoryAdd(historyItem, "live")
    if fullscreen then m.player.poke = true
end sub
sub OnPlayerState(event as Object)
    sender = event.GetRoSGNode()
    if sender = invalid or m.player = invalid then return
    if not sender.IsSameNode(m.player) then return
    state = event.GetData()
    if m.vodNearEndPanel <> invalid and state <> "playing" and state = m.player.state then ClearHomeVodNearEndNotice()
    if m.vodRetainedDetail <> invalid and m.player.displayMode = "vod-mini"
        owner = m.vodRetainedDetail
        if owner.phase = "paused"
            ' El aviso de estado puede llegar antes que el de retención.
            if not RetainedVodContextCurrent(owner)
                CloseRetiredVodDetail()
                return
            end if
            if not m.player.CallFunc("CanPresentVodRetainedPause", owner.contentId, owner.seriesId) then ClosePlayer()
            return
        end if
    end if
    if state = "error" or state = "nocodec" or state = "playing"
        if m.player = invalid or not m.player.visible or state <> m.player.state then return
    end if
    liveSection = IsLiveSection(m.NAV[m.navIdx].id)
    directLive = m.liveFullscreen = true and not liveSection
    if directLive
        owner = LivePreviewSnapshot()
        if owner = invalid or owner.item = invalid or owner.directSelection <> true then return
        if owner.generation <> m.recoveryGeneration or LivePreviewScope() <> CurrentWatchScope() then return
        if SafeStr(owner.item.channelCode) = "" or SafeStr(owner.item.channelCode) <> SafeStr(m.player.channelCode) then return
        if state <> m.player.state then return
    end if
    liveActive = (liveSection or directLive) and m.player.visible
    if liveActive and ResolveLivePreviewSelection().state = "stale" then return
    liveFull = liveActive and m.liveFullscreen
    diagnosticScope = invalid
    if (state = "error" or state = "nocodec") and not liveActive
        if m.player.requestGeneration <> invalid and m.player.requestGeneration = m.player.stateGeneration
            if m.vodPlaybackScope <> invalid
                if m.vodPlaybackScope = CurrentWatchScope() then diagnosticScope = m.vodPlaybackScope
            end if
        end if
    end if
    ' La vista previa también pertenece a una solicitud Live concreta.
    if (liveActive or m.pendingLiveSave <> invalid) and m.player.stateGeneration <> m.recoveryGeneration then return
    if state = "playing"
        if m.watchTimer <> invalid then m.watchTimer.control = "stop"
        m.watchTimer = invalid
        m.recoveryState = "PLAYING"
        m.recoveryWasPlaying = true
        m.recoveryTried = {}
        m.player.statusMessage = ""
        m.switchingLive = false
        if m.pendingLiveSave <> invalid then SavePendingLive()
        m.startupPlayback = false
    else if state = "buffering" and liveFull
        if m.recoveryWasPlaying then RecoveryWatch("buffering", 20)
    else if state = "nocodec"
        m.switchingLive = false
        if liveFull then RecoveryQueue("codec") : return
        if IsLiveSection(m.NAV[m.navIdx].id)
            ClosePlayer()
            m.gridState = "nohevc"
            RenderGrid()
            return
        end if
        if m.vodErrorActive then return
        m.vodErrorActive = true
        m.vodRetrySnapshot = m.player.CallFunc("GetVodRetrySnapshot")
        detail = m.player.lastErrorDetail
        ClosePlayer()
        if detail = "vod_4k_not_supported" or detail = "vod_no_compatible_variant"
            ShowVodPlaybackError(true, detail, diagnosticScope)
        else
            ShowVodPlaybackError(true, invalid, diagnosticScope)
        end if
    else if state = "error"
        m.switchingLive = false
        m.pendingLiveSave = invalid
        if liveFull then RecoveryQueue("error") : return
        if m.startupPlayback and TryStartupFallback() then return
        m.startupPlayback = false
        if IsLiveSection(m.NAV[m.navIdx].id)
            ClosePlayer()
            return
        end if
        if m.vodErrorActive then return
        m.vodErrorActive = true
        m.vodRetrySnapshot = m.player.CallFunc("GetVodRetrySnapshot")
        detail = m.player.lastErrorDetail
        ClosePlayer()
        ShowVodPlaybackError(false, detail, diagnosticScope)
    else if (state = "stopped" or state = "closed" or state = "finished") and m.player.visible
        if state <> m.player.state and not IsLiveSection(m.NAV[m.navIdx].id) then return
        if liveFull and not m.switchingLive and m.recoveryState <> "FAILED"
            RecoveryQueue("interrupted")
            return
        end if
        if not m.switchingLive
            if state = "finished" and not liveActive and m.vodPlaybackScope <> invalid and m.vodPlaybackScope = CurrentWatchScope() and VodNextEpisodeOfferEnabled()
                navigation = m.player.episodeNavigation
                cancelledNearEnd = false
                if m.vodNearEndCancelled <> invalid then cancelledNearEnd = VodNearEndWasCancelled(navigation)
                if not cancelledNearEnd and Type(navigation) = "roAssociativeArray" and (navigation.nextPending = true or (navigation.nextId <> invalid and navigation.nextId <> ""))
                    completion = m.player.CallFunc("TakeVodCompletedEpisode")
                    if completion <> invalid
                        if OfferVodNextEpisode(completion) then return
                    end if
                end if
            end if
            ClosePlayer()
        end if
    end if
end sub
sub ShowVodPlaybackError(formatError as Boolean, detail = invalid as Dynamic, diagnosticScope = invalid as Dynamic)
    m.vodErrorDetail = detail
    m.vodErrorFormat = formatError
    m.vodErrorCode = Tern(formatError, "VOD-005", "VOD-002")
    if diagnosticScope <> invalid
        if diagnosticScope = CurrentWatchScope()
            if m.recentVodDiagnosticScope <> diagnosticScope then m.top.recentVodErrors = []
            m.recentVodDiagnosticScope = diagnosticScope
            m.top.recentVodErrors = AppendVodDiagnostic(m.top.recentVodErrors, formatError, detail)
        end if
    else if m.recentVodDiagnosticScope = invalid
        ' El historial sin propietario sigue siendo sanitario, pero no se presenta.
        m.top.recentVodErrors = AppendVodDiagnostic(m.top.recentVodErrors, formatError, detail)
    end if
    m.vodErrorChoice = 0
    if formatError and (detail = "vod_4k_not_supported" or detail = "vod_no_compatible_variant") then m.vodErrorChoice = 1
    if m.vodDetailMode <> ""
        m.vodDetailOverlay.visible = true
        m.content.visible = false
        m.rail.visible = false
        RenderVodDetail()
    else
        m.content.visible = true
        m.rail.visible = true
        RenderGrid()
    end if
    m.top.SetFocus(true)
end sub
function GetRecentVodDiagnostic() as Dynamic
    if m.recentVodDiagnosticScope = invalid then return invalid
    if m.recentVodDiagnosticScope <> CurrentWatchScope()
        m.recentVodDiagnosticScope = invalid
        m.top.recentVodErrors = []
        return invalid
    end if
    entries = m.top.recentVodErrors
    if Type(entries) <> "roArray" then return invalid
    if entries.Count() = 0 then return invalid
    return entries.Peek()
end function
sub ClosePlayer(restoreFocus = true as Boolean)
    if m.vodResumeSeasonRequest <> invalid or m.vodResumeSeasonSnapshot <> invalid then RetireVodResumeSeason()
    if m.vodRetainedEpisodeList <> invalid then RetireRetainedEpisodeList()
    if m.vodNearEndPanel <> invalid then RetireHomeVodNearEndNotice()
    m.vodNearEndCancelled = invalid
    if m.vodEpisodeSeasonRequest <> invalid then RetireVodEpisodeSeasonRequest()
    if (not m.player.visible and m.vodRetainedDetail = invalid) or m.closingPlayer then return
    m.closingPlayer = true
    if m.player.menuActionOwnerEpoch = invalid then m.player.menuActionOwnerEpoch = 0
    m.player.menuActionOwnerEpoch++
    m.player.liveNavigationAvailable = false
    m.vodPlaybackScope = invalid
    m.vodPlaybackCatalogContext = invalid
    if m.vodRetainedDetail <> invalid
        m.vodRetainedDetail = invalid
        RetireVodRetainedPauseTimer()
    end if
    if m.vodDetailMode <> "" and m.vodDetailItem <> invalid and m.lastVodPlaybackItem <> invalid
        originTitle = SafeStr(m.lastVodPlaybackItem.contentId)
        originSeries = ""
        if m.lastVodPlaybackSeriesMode then originSeries = SafeStr(m.lastVodPlaybackSeriesId)
        if originTitle <> "" and originTitle = SafeStr(m.vodDetailItem.contentId) and originTitle = m.player.vodContentId and originSeries = m.player.vodSeriesContentId
            m.player.CallFunc("CommitVodReturnProgress", originTitle, originSeries)
        end if
    end if
    RecoveryCancel()
    RetireLivePreviewOwner()
    m.liveChannelPinGrant = invalid
    m.switchingLive = false
    m.pendingLiveSave = invalid
    m.startupPlayback = false
    m.player.control = "stop"
    m.player.visible = false
    m.player.detectedVideoFormat = ""
    m.player.detectedVideoCodec = ""
    m.player.detectedAudioFormat = ""
    m.activeVodCodecKey = ""
    m.player.displayMode = "fullscreen"
    m.liveFullscreen = false
    m.fullPanelMode = ""
    m.fullPanelWaiting = false
    m.liveCatOverlay.visible = false
    if m.vodDetailMode <> ""
        m.vodDetailOverlay.visible = true
        m.content.visible = false
        m.rail.visible = false
    else
        m.content.visible = true
        m.rail.visible = true
    end if
    m.adultUnlocked = false   ' al cerrar el player se vuelve a pedir el PIN
    if m.catIdx >= 0 and m.catIdx < m.categories.Count() and IsCatAdult(m.categories[m.catIdx])
        m.gridState = "locked"
    end if
    if restoreFocus then m.top.SetFocus(true)
    if restoreFocus and m.homeOverviewReturn <> invalid and m.vodDetailMode = ""
        if RestoreHomeOverview()
            m.closingPlayer = false
            return
        end if
    end if
    if m.vodDetailMode <> "" then RenderVodDetail() else RenderGrid()
    m.closingPlayer = false
end sub
function PinLoad() as String
    if v4a10() then return "configured"
    return ""
end function
sub PinSave(pin as String)
    if v4a11(pin) then m.adultPin = "configured"
end sub
sub PinShowCreate()
    dlg = CreateObject("roSGNode", "PinDialog")
    dlg.title     = "Contenido +18 — Crear PIN"
    dlg.message   = "Escribe un PIN de 4 digitos para proteger este canal."
    dlg.buttons   = ["Aceptar", "Cancelar"]
    m.pinDlg      = dlg
    if m.pinMode <> "create_confirm" then m.pinMode = "create"
    dlg.ObserveField("buttonSelected", "OnPinCreateButton")
    dlg.ObserveField("wasClosed", "OnPinCreateClosed")
    m.top.GetScene().dialog = dlg
end sub
sub OnPinCreateChange(event as Object)
end sub
sub OnPinCreateButton(event as Object)
    dlg = event.GetRoSGNode()
    if dlg = invalid or m.pinDlg = invalid or not dlg.isSameNode(m.pinDlg) then return
    btn = event.GetData()
    if btn = 0 ' Aceptar
        pin = SafeStr(dlg.pin)
        if Len(pin) = 4
            if m.pinMode = "create"
                dlg.UnobserveField("buttonSelected")
                dlg.UnobserveField("wasClosed")
                dlg.close = true
                m.pinDlg = invalid
                m.pinEntry1 = pin
                m.pinMode = "create_confirm"
                PinShowCreate()
                if m.pinDlg <> invalid
                    m.pinDlg.title = "Contenido +18 — Confirmar PIN"
                    m.pinDlg.message = "Repite el PIN de 4 dígitos."
                end if
            else if pin = m.pinEntry1 and v4a11(pin)
                dlg.UnobserveField("buttonSelected")
                dlg.UnobserveField("wasClosed")
                dlg.close = true
                m.pinDlg = invalid
                m.adultPin = "configured"
                m.pinEntry1 = ""
                if v4a15()
                    UnlockAndOpenPending()
                else
                    PinCancel()
                    ShowUiNotice("PIN guardado; no se pudo verificar el control de intentos.")
                end if
            else
                PinScheduleReset(dlg, "Los PIN no coinciden. Repite el PIN de confirmación.")
            end if
        else
            PinScheduleReset(dlg, "El PIN debe tener 4 dígitos.")
        end if
    else ' Cancelar
        dlg.UnobserveField("pin")
        dlg.UnobserveField("buttonSelected")
        dlg.UnobserveField("wasClosed")
        dlg.close = true
        m.pinDlg = invalid
        PinCancel()
    end if
end sub
sub OnPinCreateClosed(event as Object)
    dlg = event.GetRoSGNode()
    if dlg <> invalid and m.pinDlg <> invalid and dlg.isSameNode(m.pinDlg)
        dlg.UnobserveField("pin")
        dlg.UnobserveField("buttonSelected")
        dlg.UnobserveField("wasClosed")
    else
        return
    end if
    m.pinDlg = invalid
    PinCancel()
end sub
sub PinShowVerify()
    remain = v4a13()
    if remain > 0
        PinShowError("Demasiados intentos. Espera " + remain.ToStr() + " segundos.")
        return
    end if
    dlg = CreateObject("roSGNode", "PinDialog")
    dlg.title     = "Contenido +18"
    dlg.message   = "Ingresa tu PIN de 4 digitos."
    dlg.buttons   = ["Aceptar", "Cancelar"]
    m.pinDlg      = dlg
    m.pinMode     = "verify"
    dlg.ObserveField("buttonSelected", "OnPinVerifyButton")
    dlg.ObserveField("wasClosed", "OnPinVerifyClosed")
    m.top.GetScene().dialog = dlg
end sub
sub OnPinVerifyChange(event as Object)
end sub
sub OnPinVerifyButton(event as Object)
    dlg = event.GetRoSGNode()
    if dlg = invalid or m.pinDlg = invalid or not dlg.isSameNode(m.pinDlg) then return
    btn = event.GetData()
    if btn = 0 ' Aceptar
        pin = SafeStr(dlg.pin)
        if Len(pin) = 4
            remain = v4a13()
            if remain > 0
                PinScheduleReset(dlg, "Demasiados intentos. Espera " + remain.ToStr() + " segundos.")
            else if v4a12(pin)
                if not v4a15()
                    PinScheduleReset(dlg, "No se pudo verificar el control de intentos.")
                    return
                end if
                dlg.UnobserveField("buttonSelected")
                dlg.UnobserveField("wasClosed")
                dlg.close = true
                m.pinDlg = invalid
                UnlockAndOpenPending()
            else
                remain = v4a14()
                if remain > 0
                    PinScheduleReset(dlg, "Demasiados intentos. Espera " + remain.ToStr() + " segundos.")
                else
                    PinScheduleReset(dlg, "PIN incorrecto. Inténtalo nuevamente.")
                end if
            end if
        else
            PinScheduleReset(dlg, "El PIN debe tener 4 dígitos.")
        end if
    else ' Cancelar
        dlg.UnobserveField("pin")
        dlg.UnobserveField("buttonSelected")
        dlg.UnobserveField("wasClosed")
        dlg.close = true
        m.pinDlg = invalid
        PinCancel()
    end if
end sub
sub OnPinVerifyClosed(event as Object)
    dlg = event.GetRoSGNode()
    if dlg <> invalid and m.pinDlg <> invalid and dlg.isSameNode(m.pinDlg)
        dlg.UnobserveField("pin")
        dlg.UnobserveField("buttonSelected")
        dlg.UnobserveField("wasClosed")
    else
        return
    end if
    m.pinDlg = invalid
    PinCancel()
end sub
sub PinScheduleReset(dlg as Object, message as String)
    if dlg = invalid or m.pinDlg = invalid or not dlg.isSameNode(m.pinDlg) then return
    if m.pinResetTimer <> invalid then m.pinResetTimer.control = "stop"
    m.pinResetDlg = dlg
    m.pinResetMessage = message
    timer = CreateObject("roSGNode", "Timer")
    timer.duration = 0.05
    timer.repeat = false
    timer.ObserveField("fire", "OnPinResetFire")
    m.pinResetTimer = timer
    timer.control = "start"
end sub
sub OnPinResetFire(event as Object)
    timer = event.GetRoSGNode()
    if timer = invalid or m.pinResetTimer = invalid then return
    if not timer.IsSameNode(m.pinResetTimer) then return
    m.pinResetTimer = invalid
    timer.UnobserveField("fire")
    dlg = m.pinResetDlg
    m.pinResetDlg = invalid
    if dlg = invalid or m.pinDlg = invalid or not dlg.isSameNode(m.pinDlg) then return
    dlg.message = m.pinResetMessage
    dlg.messageColor = "0xE96A72FF"
    dlg.pin = ""
    dlg.pinPadFocused = true
    if dlg.pinPad <> invalid then dlg.pinPad.SetFocus(true)
end sub
sub UnlockAndOpenPending()
    idx = m.adultPendingIdx
    cat = m.adultPendingCat
    context = m.pinContext
    liveOwner = m.liveChannelPinOwner
    categoryOwner = m.liveCategoryPinOwner
    m.liveChannelPinOwner = invalid
    m.liveCategoryPinOwner = invalid
    owner = m.pinVodDetailOwner
    m.pinVodDetailOwner = invalid
    m.pinContext = ""
    m.adultPendingIdx = -1
    m.adultPendingCat = -1
    m.pinMode = ""
    if context = "channel" or context = "fullchannel"
        row = ResolveLivePinOwner(liveOwner)
        if row < 0 then return
        m.liveChannelPinGrant = liveOwner
        m.top.SetFocus(true)
        if context = "fullchannel" or not IsLiveSection(m.NAV[m.navIdx].id)
            PlayLiveItem(row,true)
        else
            PlayLiveItem(row,false)
            RenderGrid()
        end if
        return
    end if
    if context = "fullcategory"
        target = ResolveFullLiveCategoryPin(categoryOwner)
        if target < 0 then return
        m.adultUnlocked = true
        m.top.SetFocus(true)
        RecoveryCancel()
        m.catIdx = target
        m.savedLiveCatIdx = target
        m.fullPanelMode = "loading"
        m.fullPanelWaiting = true
        RenderFullLivePanel()
        LoadItemsForCurrentCategory()
        return
    end if
    if context = "" and idx < 0 and cat < 0 then return
    if context <> "voddetail" then m.adultUnlocked = true
    m.top.SetFocus(true)
    if context = "voddetail"
        if owner = invalid or owner.scope <> CurrentWatchScope() or owner.navIdx <> m.navIdx or owner.catIdx <> m.catIdx then return
        if idx < 0 or idx >= m.items.Count() then return
        item = m.items[idx]
        if not HasVodSeasonRestrictionShape(item) or not IsLocked(item) then return
        if not HasPlayableEpisodeId(item.contentId) then return
        if SafeStr(item.contentId) <> owner.contentId or IsSeries(item) <> owner.series then return
        for each field in ["_historyScope","_homeContinueScope"]
            explicitScope = item[field]
            if explicitScope <> invalid
                if not IsWatchScope(explicitScope) or explicitScope <> owner.scope then return
            end if
        end for
        OpenVodDetail(item,owner)
        return
    end if
    if idx >= 0
        DoOpenItem(idx)
    else
        targetCat = cat
        if targetCat < 0 then targetCat = m.catIdx
        if targetCat >= 0 and targetCat < m.categories.Count()
            m.catIdx = targetCat
            m.savedLiveCatIdx = targetCat
        end if
        m.gridState = "loading"
        m.region    = "grid"
        m.gridIdx   = 0
        m.rowOffset = 0
        RenderRail()
        RenderCategories()
        RenderGrid()
        LoadItemsForCurrentCategory()
    end if
end sub
sub PinCancel()
    if m.pinResetTimer <> invalid then m.pinResetTimer.control = "stop"
    m.pinResetTimer = invalid
    m.pinResetDlg = invalid
    m.adultPendingIdx = -1
    m.adultPendingCat = -1
    m.pinMode         = ""
    m.pinVodDetailOwner = invalid
    m.liveChannelPinOwner = invalid
    m.liveCategoryPinOwner = invalid
    m.vodDetailPinGrant = invalid
    pinWasFullscreen = (m.pinContext = "fullchannel" or m.pinContext = "fullcategory")
    m.pinContext = ""
    if IsLiveSection(m.NAV[m.navIdx].id) and m.gridState = "locked"
        m.catIdx = m.savedLiveCatIdx
        m.liveCatCursor = m.catIdx
        m.gridState = Tern(m.items.Count() > 0, "ready", "empty")
    end if
    m.top.SetFocus(true)
    if pinWasFullscreen
        RenderFullLivePanel()
    else
        RenderCategories() : RenderGrid()
    end if
end sub
sub PinShowError(msg as String)
    dlg = CreateObject("roSGNode", "StandardMessageDialog")
    dlg.title   = "PIN incorrecto"
    dlg.message = msg
    dlg.buttons = ["OK"]
    m.pinErrorDlg = dlg
    dlg.ObserveField("wasClosed", "OnErrorDlgClosed")
    dlg.ObserveField("buttonSelected", "OnErrorDlgClosed")
    m.top.GetScene().dialog = dlg
end sub
sub OnErrorDlgClosed(event as Object)
    dlg = event.GetRoSGNode()
    if dlg = invalid or m.pinErrorDlg = invalid then return
    if not dlg.IsSameNode(m.pinErrorDlg) then return
    m.pinErrorDlg = invalid
    dlg.UnobserveField("wasClosed")
    dlg.UnobserveField("buttonSelected")
    dlg.close = true
    PinCancel()
end sub
sub ClearHistoryMemory()
    if m.homeContinueDialog <> invalid then RetireHomeContinueDialog()
    if m.NAV[m.navIdx].id = "home" and IsHomeShelf() then LoadHomeContinueShelf()
    if m.NAV[m.navIdx].id = "home" and IsHomeShelf("recent") then LoadHomeRecentShelf()
    if m.NAV[m.navIdx].id = "home" and IsHomeShelf("recent-live") then LoadHomeRecentLiveShelf()
    if m.NAV[m.navIdx].id = "home" and IsHomeShelf("overview") then LoadHomeOverviewShelf()
    if m.NAV[m.navIdx].id = "history"
        m.rawItems = []
        m.items = []
        m.gridIdx = 0 : m.rowOffset = 0 : m.gridState = "empty"
        if m.region = "grid" or m.region = "grid_fav" or m.region = "preview"
            m.region = "nav"
            m.navCursor = m.navIdx
        end if
        RenderRail() : RenderHeader() : RenderGrid()
    end if
    m.searchSnapshot = invalid
    m.lastSearch = invalid
    if m.NAV[m.navIdx].id = "search" then ClearRetiredSearchView()
end sub
function IsViewingFavorites(sectionId as String) as Boolean
    return (sectionId = "favs" or (sectionId = "home" and IsHomeShelf("favorites")) or (sectionId = "vivo" and m.catIdx >= 0 and m.catIdx < m.categories.Count() and IsFavCat(m.categories[m.catIdx])))
end function
sub ResetEmptyFavoritesView(clearVisibleItems as Boolean, restoreFocus = true as Boolean)
    if m.player.visible and not m.liveFullscreen then ClosePlayer(restoreFocus)
    if clearVisibleItems then m.items = []
    m.gridIdx = 0
    m.rowOffset = 0
    m.gridState = "empty"
end sub
sub ClearFavoritesMemory()
    m.vodFavList = []
    m.vodFavs = {}
    m.vodFavs.SetModeCaseSensitive()
    m.favList = []
    m.favs = {}
    m.favs.SetModeCaseSensitive()
    RefreshFavCategoryLabel()
    if m.player.visible then m.player.isFavorite = false
    inFavList = IsViewingFavorites(m.NAV[m.navIdx].id)
    if m.NAV[m.navIdx].id = "home"
        if IsHomeShelf("overview") then LoadHomeOverviewShelf()
    end if
    if inFavList
        m.rawItems = []
        ResetEmptyFavoritesView(true, false)
        if m.region = "grid" or m.region = "grid_fav" or m.region = "preview"
            m.region = "nav"
            m.navCursor = m.navIdx
        end if
    end if
    RenderRail() : RenderHeader() : RenderGrid()
end sub
sub ShowVodFavoriteOptions()
    if m.favoritesPersistenceSuspended = true or m.favoritesScope <> CurrentWatchScope() or m.gridState <> "ready" then return
    if m.gridIdx < 0 or m.gridIdx >= m.items.Count() then return
    if m.catIdx >= 0 and m.catIdx < m.categories.Count() and IsCatAdult(m.categories[m.catIdx]) then return
    item = m.items[m.gridIdx]
    key = VodFavoriteKey(item)
    if key = "" then return
    scene = m.top.GetScene()
    if scene = invalid or scene.dialog <> invalid then return
    dlg = CreateObject("roSGNode", "StandardMessageDialog")
    if dlg = invalid then return
    m.vodFavoriteDialog = dlg
    m.vodFavoriteChoice = {scope:m.favoritesScope,navIdx:m.navIdx,catIdx:m.catIdx,key:key}
    action = "Agregar a Favoritos"
    if m.vodFavs <> invalid and m.vodFavs[key] <> invalid then action = "Quitar de Favoritos"
    dlg.title = "Favoritos y filtro"
    dlg.message = ["Elige una acción para este título."]
    dlg.buttons = ["Cancelar",action,"Cambiar filtro"]
    if not dlg.ObserveField("buttonSelected", "OnVodFavoriteChoice") or not dlg.ObserveField("wasClosed", "OnVodFavoriteChoice")
        RetireVodFavoriteDialog()
        return
    end if
    scene.dialog = dlg
end sub

sub RetireVodFavoriteDialog()
    dlg = m.vodFavoriteDialog
    m.vodFavoriteDialog = invalid
    m.vodFavoriteChoice = invalid
    if dlg = invalid then return
    dlg.UnobserveField("buttonSelected") : dlg.UnobserveField("wasClosed")
    dlg.close = true
end sub

sub OnVodFavoriteChoice(event as Object)
    dlg = event.GetRoSGNode()
    if dlg = invalid or m.vodFavoriteDialog = invalid or not dlg.IsSameNode(m.vodFavoriteDialog) then return
    owner = m.vodFavoriteChoice
    RetireVodFavoriteDialog()
    ApplyVodFavoriteChoice(owner,event)
    RestoreHomeOverviewOptions()
end sub

sub ApplyVodFavoriteChoice(owner as Dynamic,event as Object)
    if owner = invalid or owner.scope <> CurrentWatchScope() or owner.scope <> m.favoritesScope then return
    if m.top.visible <> true or m.region <> "grid" or m.gridState <> "ready" then return
    if m.navIdx <> owner.navIdx or m.catIdx <> owner.catIdx or m.gridIdx < 0 or m.gridIdx >= m.items.Count() then return
    item = m.items[m.gridIdx]
    if VodFavoriteKey(item) <> owner.key or event.GetField() <> "buttonSelected" then return
    selected = event.GetData()
    if selected = 2
        CycleVodFilter()
    else if selected = 1
        outcome = ToggleVodFavorite(item)
        if outcome = "added"
            ShowUiNotice("Agregado a Favoritos")
        else if outcome = "removed"
            ShowUiNotice("Quitado de Favoritos")
        else
            ShowUiNotice("No se pudo guardar Favoritos")
        end if
        if outcome <> "error"
            if m.NAV[m.navIdx].id = "favs" then LoadFavoriteShelf()
            if IsHomeShelf("favorites") then LoadHomeFavoriteShelf()
        end if
        RefreshFavCategoryLabel()
        m.tileGridSignature = ""
        RenderRail() : RenderHeader() : RenderGrid()
    end if
end sub

sub ToggleFav()
    if m.favoritesPersistenceSuspended = true then return
    if m.gridState <> "ready" then return
    navId = m.NAV[m.navIdx].id
    if (m.region <> "grid" and m.region <> "grid_fav" and m.region <> "preview") or IsVodSection(navId) or navId = "search" then return
    previewFavorite = m.region = "preview" and IsLiveSection(navId) and HasActiveLivePreview()
    if previewFavorite
        if not CanFavoriteLivePreview() then return
        owner = LivePreviewSnapshot()
        it = {}
        it.Append(owner.item)
        if LiveFavoriteColumn(it._favColumnId) = invalid
            it["_favColumnId"] = owner.columnId
            it["_favCategoryName"] = owner.categoryName
        end if
    else
        if m.gridIdx < 0 or m.gridIdx >= m.items.Count() then return
        it = m.items[m.gridIdx]
        if m.catIdx >= 0 and m.catIdx < m.categories.Count() and IsCatAdult(m.categories[m.catIdx]) then return
    end if
    if navId = "history" and SafeStr(it._historyKind) = "vod" then return
    if not LiveFavoriteRestrictionAllowed(it) then return
    if ItemCode(it) = "" then return
    added = ToggleFavItem(it)
    if added = invalid
        ShowUiNotice("No se pudo guardar Favoritos")
        return
    end if
    if m.player.visible and SafeStr(m.player.channelCode) <> "" and SafeStr(m.player.channelCode) = SafeStr(it.channelCode)
        m.player.isFavorite = added
    end if
    ShowUiNotice(Tern(added, "Agregado a Favoritos: " + SafeStr(it.name), "Quitado de Favoritos: " + SafeStr(it.name)))
    viewingFavs = IsViewingFavorites(navId)
    if viewingFavs
        m.items = FavItems()
        if m.items.Count() = 0
            ResetEmptyFavoritesView(false)
            m.region = "nav"
        else
            if m.gridIdx >= m.items.Count() then m.gridIdx = m.items.Count() - 1
            EnsureLiveChannelVisible()
        end if
    end if
    RenderRail() : RenderCategories() : RenderGrid()
end sub
sub RetireCatalogItemTask()
    if m.historyArtworkOwner <> invalid then RetireHistoryArtwork()
    if m.vodPageRequestOwner <> invalid
        ticket = CurrentVodPageTicket()
        if m.vodPageCache <> invalid and ticket <> invalid and m.vodLoadingMore = true
            if ticket.cacheKey <> invalid then MarkVodCacheRetry(ticket.cacheKey, m.pendingVodPage)
        end if
        RetireVodPageOwner()
    end if
    m.vodFailedPage = invalid
    m.vodRetryInFlight = false
    previousTask = m.itemTask
    m.itemTask = invalid
    m.activeItemCacheKey = invalid
    m.activeItemCacheContext = invalid
    m.activeItemCatalogContext = invalid
    if previousTask <> invalid
        previousTask.UnobserveField("rawResp")
        previousTask.UnobserveField("error")
        previousTask.control = "STOP"
    end if
end sub
sub SuspendCatalogForSettings()
    sectionId = m.NAV[m.navIdx].id
    if not IsVodSection(sectionId) or m.seriesMode = true
        interruptedLiveList = sectionId = "vivo" and m.gridState = "loading" and m.itemTask <> invalid and m.activeItemCacheKey <> invalid
        RetireCatalogItemTask()
        if interruptedLiveList
            m.pendingEnter = false
            m.region = "grid"
            SetGridError("channelList", "settings_interrupted")
        end if
        return
    end if
    retryPage = m.vodFailedPage
    if m.vodLoadingMore = true then retryPage = m.pendingVodPage
    RetireCatalogItemTask()
    m.vodLoadingMore = false
    m.vodFailedPage = retryPage
    if retryPage <> invalid and m.gridState = "loading"
        if m.rawItems.Count() = 0
            m.pendingEnter = false
            m.region = "grid"
            SetGridError("filter", "settings_interrupted")
        else
            m.gridState = Tern(m.items.Count() > 0, "ready", "empty")
            RenderGrid()
        end if
    end if
end sub
sub SetSection(i as Integer)
    if i <> m.navIdx and m.historySearchDialog <> invalid then RetireHistorySearchSuggestions()
    if i <> m.navIdx and m.liveSearchDialog <> invalid then RetireLiveCategorySearchDialog()
    if i <> m.navIdx and m.homeContinueDialog <> invalid then RetireHomeContinueDialog()
    if i <> m.navIdx and m.vodFavoriteDialog <> invalid then RetireVodFavoriteDialog()
    if i <> m.navIdx and m.NAV[m.navIdx].id = "search" then RememberSearchNavigation()
    if i <> m.navIdx
        m.homeOverview = invalid
        m.homeOverviewReturn = invalid
        m.homeRecentScope = invalid
        m.homeFavoriteScope = invalid
        m.homeFavoriteKind = ""
        RetireCatalogItemTask()
        previousNoticeTimer = m.uiNoticeTimer
        m.uiNoticeTimer = invalid
        m.uiNotice = ""
        if previousNoticeTimer <> invalid then previousNoticeTimer.control = "stop"
    end if
    if m.NAV[i].id <> "search" then RetireSearchTask()
    leavingLive = (IsLiveSection(m.NAV[m.navIdx].id) and not IsLiveSection(m.NAV[i].id))
    if m.NAV[m.navIdx].id = "vivo" and m.catIdx >= 0 and m.catIdx < m.categories.Count()
        if not IsCatAdult(m.categories[m.catIdx]) then m.savedLiveCatIdx = m.catIdx
    end if
    if leavingLive and m.player.visible then ClosePlayer()
    m.navIdx     = i
    m.navCursor  = i
    m.section    = m.NAV[i].id
    m.catIdx     = Tern(m.NAV[i].id = "vivo", m.savedLiveCatIdx, 0)
    m.liveCatCursor = m.catIdx
    if m.NAV[i].id = "vivo" and not m.player.visible and m.liveSessionChannelId <> "" then m.resumeLiveOnLoad = true
    m.gridIdx    = 0
    m.region     = "nav"
    m.adultUnlocked   = false   ' al cambiar de sección se resetea el desbloqueo
    m.adultPendingCat = -1
    RenderRail()
    LoadCategoriesForSection()
end sub
function ResolveHomeSignalOwner(field as String) as Dynamic
    scene = m.top.GetScene()
    if scene = invalid then return invalid
    owner = scene
    if scene.HasField("librarySignalOwner")
        owner = scene.librarySignalOwner
        if owner = invalid or scene.IsSameNode(owner) then return invalid
    end if
    if not owner.HasField(field) then return invalid
    return owner
end function
sub EnterContent()
    if m.region = "nav" and m.navCursor <> m.navIdx
        target = m.NAV[m.navCursor]
        if target.id = "search"
            SetSection(m.navCursor)
            if m.region = "search_entry" then ShowSearchDialog()
            return
        else if target.id = "settings"
            settingsOwner = ResolveHomeSignalOwner("showSettings")
            if settingsOwner = invalid then return
            SuspendCatalogForSettings()
            searchInterrupted = m.NAV[m.navIdx].id = "search" and m.gridState = "loading" and m.searchTask <> invalid
            RetireSearchTask()
            if searchInterrupted
                m.region = "grid"
                SetGridError("search", "settings_interrupted")
            end if
            ' Ajustes abre una pantalla modal; no toma propiedad del catálogo.
            m.navCursor = m.navIdx
            RenderRail() : RenderHeader()
            settingsOwner.showSettings = true
            return
        end if
        m.pendingEnter = true
        SetSection(m.navCursor)
        return
    end if
    id = m.NAV[m.navIdx].id
    if id = "search"
        m.region = "search_entry"
        RenderRail() : RenderCategories() : RenderGrid()
        ShowSearchDialog()
        return
    else if id = "settings"
        settingsOwner = ResolveHomeSignalOwner("showSettings")
        if settingsOwner <> invalid then settingsOwner.showSettings = true
        return
    else if id = "home" or id = "history"
        if id = "home" and (m.gridState <> "ready" or m.items.Count() = 0)
            m.region = "cats"
            RenderRail() : RenderCategories() : RenderGrid()
            return
        end if
        if m.gridState <> "ready" or m.items.Count() = 0 then return
        m.region  = "grid"
        retainedCached = false
        if m.vodCacheActiveKey <> invalid then retainedCached = HasCurrentVodCacheFocus()
        if (id = "home" and not retainedCached and not IsHomeShelf("local")) or m.gridIdx < 0 or m.gridIdx >= m.items.Count()
            m.gridIdx = 0
            m.rowOffset = 0
        end if
    else if id = "favs" and m.categories.Count() > 1
        m.region = "cats"
    else if IsLiveSection(id)
        if m.gridState <> "ready" or m.items.Count() = 0 then return
        m.region = "grid"
        if m.gridIdx < 0 or m.gridIdx >= m.items.Count() then m.gridIdx = 0
        EnsureLiveChannelVisible()
    else
        if m.categories.Count() = 0 then return
        m.region = "cats"
    end if
    RenderRail()
    RenderCategories()
    RenderGrid()
end sub
sub MaybeEnterPending()
    if not m.pendingEnter then return
    if m.gridState = "loading" then return
    m.pendingEnter = false
    if m.gridState = "ready" and m.region = "nav" and m.navCursor = m.navIdx then EnterContent()
end sub
sub ShowSearchDialog()
    scene = m.top.GetScene()
    if scene = invalid
        print "XPR_SEARCH_TRACE " + FormatJson({stage:"keyboard",result:"scene_missing"})
        return
    end if
    oldDialog = m.searchDlg
    if oldDialog <> invalid
        if scene.dialog <> invalid and oldDialog.IsSameNode(scene.dialog) then return
        ' Una ventana no presentada o ya retirada no puede bloquear otro OK.
        m.searchDlg = invalid
        m.searchHasHistoryButton = false
        m.searchDecision = ""
        m.searchCancel = true
        m.searchHistoryRequested = false
        m.searchDialogScopeBound = false
        oldDialog.UnobserveField("text")
        oldDialog.UnobserveField("buttonSelected")
        oldDialog.UnobserveField("wasClosed")
    end if
    if scene.dialog <> invalid
        print "XPR_SEARCH_TRACE " + FormatJson({stage:"keyboard",result:"modal_busy"})
        return
    end if
    if m.searchViewScopeBound = true and SearchViewContextChanged()
        m.lastSearch = invalid
        m.searchSnapshot = invalid
    end if
    scope = CurrentWatchScope()
    catalogContext = CurrentPortalCatalogContext()
    ' Usar el teclado estándar del SDK; mantener sólo compatibilidad legada.
    dlg = CreateObject("roSGNode", "StandardKeyboardDialog")
    if dlg = invalid then dlg = CreateObject("roSGNode", "KeyboardDialog")
    if dlg = invalid
        print "XPR_SEARCH_TRACE " + FormatJson({stage:"keyboard",result:"allocation_failed"})
        ShowUiNotice("No se pudo abrir la búsqueda. Vuelve a intentarlo.")
        return
    end if
    dlg.title = "Buscar películas o series"
    dlg.buttons = ["Buscar", "Cancelar"]
    hasHistoryButton = HistorySearchSuggestions().Count() > 0
    if hasHistoryButton then dlg.buttons = ["Buscar", "Cancelar", "Desde tu historial"]
    m.searchHistoryRequested = false
    m.searchText = ""
    if m.lastSearch <> invalid
        dlg.text = m.lastSearch
        m.searchText = m.lastSearch
    end if
    m.searchCancel = true
    m.searchDecision = ""
    dlg.ObserveField("text", "OnSearchText")
    buttonObserved = dlg.ObserveField("buttonSelected", "OnSearchButton")
    closeObserved = dlg.ObserveField("wasClosed", "OnSearchClosed")
    if buttonObserved <> true or closeObserved <> true
        print "XPR_SEARCH_TRACE " + FormatJson({stage:"keyboard",result:"observer_failed"})
        dlg.UnobserveField("text")
        dlg.UnobserveField("buttonSelected")
        dlg.UnobserveField("wasClosed")
        m.searchTargetIdx = invalid
        m.top.SetFocus(true)
        ShowUiNotice("No se pudo abrir la búsqueda. Vuelve a intentarlo.")
        return
    end if
    if scope <> CurrentWatchScope() or catalogContext <> CurrentPortalCatalogContext()
        print "XPR_SEARCH_TRACE " + FormatJson({stage:"keyboard",result:"context_changed"})
        dlg.UnobserveField("text")
        dlg.UnobserveField("buttonSelected")
        dlg.UnobserveField("wasClosed")
        m.searchTargetIdx = invalid
        ShowUiNotice("La conexión cambió. Vuelve a buscar.")
        return
    end if
    m.searchDlg = dlg
    ' Dialog.buttons es WRITE_ONLY; la decisión pertenece a este dueño.
    m.searchHasHistoryButton = hasHistoryButton
    m.searchDialogScope = scope
    m.searchDialogCatalogContext = catalogContext
    m.searchDialogScopeBound = true
    scene.dialog = dlg
    if scene.dialog = invalid or not dlg.IsSameNode(scene.dialog)
        print "XPR_SEARCH_TRACE " + FormatJson({stage:"keyboard",result:"presentation_failed"})
        m.searchDlg = invalid
        m.searchHasHistoryButton = false
        m.searchDialogScopeBound = false
        m.searchDialogCatalogContext = invalid
        m.searchTargetIdx = invalid
        dlg.UnobserveField("text")
        dlg.UnobserveField("buttonSelected")
        dlg.UnobserveField("wasClosed")
        if scene.dialog = invalid then m.top.SetFocus(true)
        ShowUiNotice("No se pudo abrir la búsqueda. Vuelve a intentarlo.")
    else
        print "XPR_SEARCH_TRACE " + FormatJson({stage:"keyboard",result:"presented"})
    end if
end sub
sub OnSearchText(event as Object)
    dlg = event.GetRoSGNode()
    if dlg = invalid or m.searchDlg = invalid then return
    if not dlg.isSameNode(m.searchDlg) then return
    m.searchText = SafeStr(event.GetData())
end sub
sub OnSearchButton(event as Object)
    dlg = event.GetRoSGNode()
    if dlg = invalid or m.searchDlg = invalid then return
    if not dlg.isSameNode(m.searchDlg) then return
    if m.searchDecision <> invalid and m.searchDecision <> "" then return
    idx = NonnegativeVodCatalogInteger(event.GetData())
    if idx = 2
        if m.searchHasHistoryButton <> true
            print "XPR_SEARCH_TRACE " + FormatJson({stage:"confirmation",result:"invalid_button"})
            return
        end if
        m.searchHistoryRequested = true
        print "XPR_SEARCH_TRACE " + FormatJson({stage:"confirmation",result:"history"})
        m.searchDecision = "history"
        m.searchCancel = false
    else if idx = 0
        print "XPR_SEARCH_TRACE " + FormatJson({stage:"confirmation",result:"accepted"})
        m.searchDecision = "search"
        m.searchCancel = false
    else if idx = 1
        print "XPR_SEARCH_TRACE " + FormatJson({stage:"confirmation",result:"cancelled"})
        m.searchDecision = "cancel"
        m.searchCancel = true
    else
        print "XPR_SEARCH_TRACE " + FormatJson({stage:"confirmation",result:"invalid_button"})
        return
    end if
    dlg.close = true
end sub
sub OnSearchClosed(event as Object)
    if event.GetField() <> "wasClosed" then return
    dlg = event.GetRoSGNode()
    if dlg = invalid or m.searchDlg = invalid then return
    if not dlg.isSameNode(m.searchDlg) then return
    term = dlg.text
    decision = m.searchDecision
    cancel = m.searchCancel
    m.searchDecision = ""
    fromHistory = m.searchHistoryRequested = true
    m.searchHistoryRequested = false
    m.searchDlg = invalid
    m.searchHasHistoryButton = false
    dlg.UnobserveField("text")
    dlg.UnobserveField("buttonSelected")
    dlg.UnobserveField("wasClosed")
    target = m.searchTargetIdx
    m.searchTargetIdx = invalid
    contextChanged = m.searchDialogScopeBound = true and (m.searchDialogScope <> CurrentWatchScope() or m.searchDialogCatalogContext <> CurrentPortalCatalogContext())
    m.searchDialogScopeBound = false
    m.searchDialogCatalogContext = invalid
    scene = m.top.GetScene()
    if scene = invalid then return
    if scene.dialog <> invalid and not dlg.IsSameNode(scene.dialog) then return
    if scene.dialog <> invalid then scene.dialog = invalid
    if m.top.visible <> true then return
    m.top.SetFocus(true)
    if contextChanged
        print "XPR_SEARCH_TRACE " + FormatJson({stage:"submission",result:"context_changed"})
        ShowUiNotice("La conexión cambió. Vuelve a buscar.")
        return
    end if
    if decision = "history" and fromHistory and not cancel
        ShowHistorySearchSuggestions(target)
        return
    end if
    if decision = "search" and not cancel and term <> invalid and Len(term.Trim()) > 0
        print "XPR_SEARCH_TRACE " + FormatJson({stage:"submission",result:"submitted"})
        CommitSearchDialogTerm(term,target)
    else if decision = "search" and not cancel
        print "XPR_SEARCH_TRACE " + FormatJson({stage:"submission",result:"empty"})
    else
        print "XPR_SEARCH_TRACE " + FormatJson({stage:"submission",result:"cancelled"})
    end if
end sub

sub CommitSearchDialogTerm(term as String, target as Dynamic, preserveType = false as Boolean)
    if target <> invalid
        if target <> m.navIdx
            RetireCatalogItemTask()
            outgoingColumns = m.catTask
            m.catTask = invalid
            m.activeColumnCatalogContext = invalid
            if outgoingColumns <> invalid then outgoingColumns.control = "STOP"
            if IsLiveSection(m.NAV[m.navIdx].id) and m.player.visible then ClosePlayer()
        end if
        m.navIdx = target
        m.section = "search"
    end if
    RunSearch(term,preserveType)
end sub
function IsCatAdult(cat as Object) as Boolean
    name = LCase(SafeStr(cat.name))
    if InStr(name, "18") > 0 then return true
    if InStr(name, "adult") > 0 then return true
    if InStr(name, "xxx") > 0 then return true
    return false
end function
sub ChooseCat(i as Integer)
    if i < 0 or i >= m.categories.Count() then return
    if i <> m.catIdx and m.liveSearchDialog <> invalid then RetireLiveCategorySearchDialog()
    if i <> m.catIdx
        m.homeOverviewReturn = invalid
        m.homeRecentScope = invalid
        m.homeFavoriteScope = invalid
        m.homeFavoriteKind = ""
    end if
    if i <> m.catIdx and m.homeContinueDialog <> invalid then RetireHomeContinueDialog()
    if i <> m.catIdx and m.vodPageCache <> invalid and m.vodPageRequestOwner <> invalid and m.vodLoadingMore = true
        ticket = CurrentVodPageTicket()
        if ticket <> invalid and ticket.cacheKey <> invalid then MarkVodCacheRetry(ticket.cacheKey, m.pendingVodPage)
    end if
    cat = m.categories[i]
    if m.NAV[m.navIdx].id = "favs" and cat.favoriteKind <> invalid and i <> m.catIdx
        if m.player.visible then ClosePlayer(false)
    end if
    if m.catIdx >= 0 and m.catIdx < m.categories.Count()
        if IsCatAdult(m.categories[m.catIdx]) and i <> m.catIdx then m.adultUnlocked = false
    end if
    if IsCatAdult(cat) and not m.adultUnlocked
        RetireCatalogItemTask()
        m.vodLoadingMore = false
        if m.player.visible and not m.liveFullscreen then ClosePlayer()
        m.catIdx = i
        m.adultPendingCat = i
        m.adultPendingIdx = -1
        m.gridState = "locked"
        RenderCategories()
        RenderGrid()
        return
    end if
    m.catIdx = i
    ' La composición de Favoritos tipados recalcula el rail antes de pintar.
    if m.NAV[m.navIdx].id = "favs" and cat.favoriteKind <> invalid
        LoadItemsForCurrentCategory()
        return
    end if
    RenderCategories()
    LoadItemsForCurrentCategory()
end sub
function onKeyEvent(key as String, press as Boolean) as Boolean
    if not press then return false
    historyReturn = invalid
    if key = "back" then historyReturn = HistoryArtworkReturnContext()
    handled = HandleRemoteKey(key)
    if handled and historyReturn <> invalid then ResumeReturnedHistoryArtwork(historyReturn)
    return handled
end function

function BuildVodEpisodeNavigation(contentId as String, seriesId as String, epoch as Integer) as Object
    seasons = m.vodDetailSeasons
    seasonIndex = m.vodDetailSeasonIdx
    snapshot = m.vodResumeSeasonSnapshot
    if snapshot <> invalid
        if not VodResumeSeasonCurrent(snapshot) or snapshot.child <> contentId or snapshot.parent <> seriesId or snapshot.epoch <> epoch then return {}
        seasons = [snapshot.season]
        seasonIndex = 0
        if snapshot.seasons <> invalid then seasons = snapshot.seasons : seasonIndex = snapshot.seasonIndex
    else
        if m.vodDetailMode <> "episode" or m.vodDetailItem = invalid or m.vodDetailSeries = invalid then return {}
        if SafeStr(m.vodDetailItem.contentId) <> contentId or m.vodEpisodeParentId <> seriesId or m.vodDetailLoading = true or m.vodSeasonRequest <> invalid then return {}
    end if
    if seasonIndex < 0 or seasonIndex >= seasons.Count() then return {}
    if m.catIdx >= 0 and m.catIdx < m.categories.Count() and IsCatAdult(m.categories[m.catIdx]) then return {}
    result = {epoch:epoch,contentId:contentId,seriesId:seriesId,previousId:"",nextId:"",previousSeriesId:seriesId,nextSeriesId:seriesId,previousPending:false,nextPending:false}
    previous = ResolveVodSeriesNeighbor(seasons, seasonIndex, contentId, seriesId, -1, HasPlayableEpisodeId, IsAvailableVodSeasonRow)
    following = ResolveVodSeriesNeighbor(seasons, seasonIndex, contentId, seriesId, 1, HasPlayableEpisodeId, IsAvailableVodSeasonRow)
    if previous <> invalid
        if previous.pending <> true then result.previousId = SafeStr(previous.item.contentId)
        result.previousPending = previous.pending = true
        result.previousSeriesId = previous.seriesId
    end if
    if following <> invalid
        if following.pending <> true then result.nextId = SafeStr(following.item.contentId)
        result.nextPending = following.pending = true
        result.nextSeriesId = following.seriesId
    end if
    return result
end function

sub OnVodEpisodeAction(event as Object)
    if m.vodEpisodeSeasonRequest <> invalid then return
    if m.vodPlaybackScope = invalid or m.vodPlaybackScope <> CurrentWatchScope() then return
    sender = event.GetRoSGNode()
    if m.player = invalid or sender = invalid or not m.player.IsSameNode(sender) then return
    if not m.player.visible or (m.player.state <> "playing" and m.player.state <> "paused") then return
    request = event.GetData()
    if Type(request) = "roAssociativeArray" and request.direction = "list"
        BeginRetainedSeasonList(request)
        return
    end if
    ApplyVodEpisodeNavigation(request, false)
end sub

function OfferVodNextEpisode(request as Dynamic) as Boolean
    ' El recibo de finalización se consume por OnPlayerState; no pedir
    ' confirmación ni introducir otro plazo de espera tras el fin natural.
    if VodNextEpisodeMode() <> "auto" then return false
    if m.top.visible <> true or m.vodDetailWarning <> invalid then return false
    scene = m.top.GetScene()
    if scene = invalid or scene.dialog <> invalid then return false
    return ApplyVodEpisodeNavigation(request, true)
end function

function ResolveVodEpisodeNavigationTarget(request as Dynamic, automatic as Boolean) as Dynamic
    if m.vodPlaybackScope = invalid or m.vodPlaybackScope <> CurrentWatchScope() then return invalid
    if m.player = invalid or not m.player.visible then return invalid
    if automatic
        if m.player.state <> "loading" then return invalid
        if Type(request) <> "roAssociativeArray" or request.direction <> "next" then return invalid
    else if m.player.state <> "playing" and m.player.state <> "paused"
        return invalid
    end if
    navigation = m.player.episodeNavigation
    if Type(request) <> "roAssociativeArray" or Type(navigation) <> "roAssociativeArray" then return invalid
    if request.epoch = invalid or request.epoch <> m.vodEpisodeNavigationEpoch or request.epoch <> navigation.epoch or request.contentId <> navigation.contentId or request.seriesId <> navigation.seriesId then return invalid
    if request.contentId <> m.player.vodContentId or request.seriesId <> m.player.vodSeriesContentId then return invalid
    if m.lastVodPlaybackSeriesMode <> true or m.lastVodPlaybackItem = invalid or SafeStr(m.lastVodPlaybackItem.contentId) <> request.contentId or m.lastVodPlaybackSeriesId <> request.seriesId then return invalid
    current = BuildVodEpisodeNavigation(request.contentId, request.seriesId, request.epoch)
    direction = 0
    if request.direction = "previous" and request.targetId = navigation.previousId and request.targetId = current.previousId then direction = -1
    if request.direction = "next" and request.targetId = navigation.nextId and request.targetId = current.nextId then direction = 1
    if direction = 0 then return invalid
    pending = request.pending = true
    if pending
        if request.targetId <> "" then return invalid
        if direction = 1 and (navigation.nextPending <> true or current.nextPending <> true) then return invalid
        if direction = -1 and (navigation.previousPending <> true or current.previousPending <> true) then return invalid
    else if not HasPlayableEpisodeId(request.targetId)
        return invalid
    end if
    targetSeries = request.targetSeriesId
    if targetSeries = invalid then targetSeries = request.seriesId
    if direction = 1 and (targetSeries <> navigation.nextSeriesId or targetSeries <> current.nextSeriesId) then return invalid
    if direction = -1 and (targetSeries <> navigation.previousSeriesId or targetSeries <> current.previousSeriesId) then return invalid
    seasons = m.vodDetailSeasons
    seasonIndex = m.vodDetailSeasonIdx
    if m.vodResumeSeasonSnapshot <> invalid
        if not VodResumeSeasonCurrent(m.vodResumeSeasonSnapshot) then return invalid
        seasons = [m.vodResumeSeasonSnapshot.season]
        seasonIndex = 0
        if m.vodResumeSeasonSnapshot.seasons <> invalid then seasons = m.vodResumeSeasonSnapshot.seasons : seasonIndex = m.vodResumeSeasonSnapshot.seasonIndex
    end if
    target = ResolveVodSeriesNeighbor(seasons, seasonIndex, request.contentId, request.seriesId, direction, HasPlayableEpisodeId, IsAvailableVodSeasonRow)
    if target = invalid or target.seriesId <> targetSeries or (target.pending = true) <> pending then return invalid
    if not pending and SafeStr(target.item.contentId) <> request.targetId then return invalid
    return target
end function

function ApplyVodEpisodeNavigation(request as Dynamic, automatic as Boolean) as Boolean
    target = ResolveVodEpisodeNavigationTarget(request, automatic)
    if target = invalid or m.vodEpisodeSeasonRequest <> invalid then return false
    if target.pending = true then return StartVodEpisodeSeasonRequest(request, target, automatic)
    StartResolvedVodEpisode(request, target, automatic)
    return true
end function

sub StartResolvedVodEpisode(request as Object, target as Object, automatic as Boolean)
    m.player.episodeNavigation = {}
    if not automatic then m.player.CallFunc("CommitVodReturnProgress", request.contentId, request.seriesId)
    if m.vodResumeSeasonSnapshot <> invalid
        snapshot = m.vodResumeSeasonSnapshot
        m.vodResumeSeasonSnapshot = invalid
        m.vodDetailMode = "episode"
        m.vodDetailSeries = snapshot.detail
        m.vodDetailSeriesData = snapshot.detail
        m.vodDetailSeasons = [snapshot.season]
        if snapshot.seasons <> invalid then m.vodDetailSeasons = snapshot.seasons
        m.vodDetailLoading = false
        m.vodDetailRegion = "play"
    end if
    RetireVodDetailProbe()
    m.vodDetailSeasonIdx = target.seasonIndex
    m.vodDetailEpisodeIdx = target.index
    m.vodEpisodeParentId = target.seriesId
    m.vodDetailItem = target.item
    m.vodDetailData = target.item
    StartVodPlayback(target.item, true, target.seriesId)
end sub

function StartVodEpisodeSeasonRequest(request as Object, target as Object, automatic as Boolean) as Boolean
    scope = m.vodPlaybackScope
    catalogContext = CurrentPortalCatalogContext()
    if catalogContext = invalid or scope = invalid or scope <> CurrentWatchScope() then return false
    resume = m.vodResumeSeasonSnapshot
    titleId = ""
    resumeSerial = invalid
    if resume <> invalid
        if not VodResumeSeasonCurrent(resume) then return false
        titleId = resume.parent
        resumeSerial = resume.serial
    else
        if m.vodDetailSeries = invalid then return false
        titleId = SafeStr(m.vodDetailSeries.contentId)
    end if
    scene = m.top.GetScene()
    if scene = invalid or scene.dialog <> invalid then return false
    dlg = CreateObject("roSGNode", "StandardMessageDialog")
    if dlg = invalid then return false
    task = Api_OpTask("itemData", {contentId:target.seriesId,itemType:"0"})
    if task = invalid then return false
    m.vodEpisodeSeasonRequest = {task:task,dialog:dlg,scope:scope,catalogContext:catalogContext,titleId:titleId,resumeSerial:resumeSerial,request:request,target:target,automatic:automatic,mode:VodNextEpisodeMode()}
    if not task.ObserveField("rawResp", "OnVodEpisodeSeasonResponse") or not task.ObserveField("error", "OnVodEpisodeSeasonError") or not dlg.ObserveField("buttonSelected", "OnVodEpisodeSeasonCancel") or not dlg.ObserveField("wasClosed", "OnVodEpisodeSeasonCancel")
        RetireVodEpisodeSeasonRequest()
        return false
    end if
    dlg.title = "Cargando temporada"
    dlg.message = ["Buscando episodios de la temporada seleccionada."]
    dlg.buttons = ["Cancelar"]
    ' Configurar observadores y mostrar el diálogo pueden activar callbacks.
    ' No arrancar el transporte de una selección que dejó de pertenecer al contexto.
    owner = m.vodEpisodeSeasonRequest
    if owner = invalid or not owner.task.IsSameNode(task) then return false
    if resumeSerial <> invalid
        if m.vodResumeSeasonSnapshot = invalid or m.vodResumeSeasonSnapshot.serial <> resumeSerial
            RetireVodEpisodeSeasonRequest()
            return false
        end if
    end if
    if catalogContext <> CurrentPortalCatalogContext() or scope <> CurrentWatchScope() or scope <> m.vodPlaybackScope or ResolveVodEpisodeNavigationTarget(request, automatic) = invalid or scene.dialog <> invalid
        RetireVodEpisodeSeasonRequest()
        return false
    end if
    scene.dialog = dlg
    owner = m.vodEpisodeSeasonRequest
    if owner = invalid or not owner.task.IsSameNode(task) then return false
    if resumeSerial <> invalid
        if m.vodResumeSeasonSnapshot = invalid or m.vodResumeSeasonSnapshot.serial <> resumeSerial
            RetireVodEpisodeSeasonRequest()
            return false
        end if
    end if
    if catalogContext <> CurrentPortalCatalogContext() or scope <> CurrentWatchScope() or scope <> m.vodPlaybackScope or ResolveVodEpisodeNavigationTarget(request, automatic) = invalid or scene.dialog = invalid or not dlg.IsSameNode(scene.dialog) or dlg.wasClosed = true
        RetireVodEpisodeSeasonRequest()
        return false
    end if
    task.control = "RUN"
    return true
end function

sub RetireVodEpisodeSeasonRequest()
    owner = m.vodEpisodeSeasonRequest
    m.vodEpisodeSeasonRequest = invalid
    if owner = invalid then return
    owner.task.UnobserveField("rawResp")
    owner.task.UnobserveField("error")
    owner.task.control = "STOP"
    owner.dialog.UnobserveField("buttonSelected")
    owner.dialog.UnobserveField("wasClosed")
    owner.dialog.close = true
end sub

sub OnVodEpisodeSeasonCancel(event as Object)
    owner = m.vodEpisodeSeasonRequest
    sender = event.GetRoSGNode()
    if owner = invalid or sender = invalid then return
    if not owner.dialog.IsSameNode(sender) then return
    field = event.GetField()
    value = event.GetData()
    if field = "wasClosed"
        if value <> true then return
    else if field = "buttonSelected"
        if value <> 0 then return
    else
        return
    end if
    FinishVodEpisodeSeasonRequest(owner, invalid)
end sub

sub OnVodEpisodeSeasonResponse(event as Object)
    owner = m.vodEpisodeSeasonRequest
    sender = event.GetRoSGNode()
    if owner = invalid or sender = invalid then return
    if not owner.task.IsSameNode(sender) then return
    if owner.catalogContext = invalid or owner.catalogContext <> CurrentPortalCatalogContext() or owner.scope = invalid or owner.scope <> CurrentWatchScope() or owner.scope <> m.vodPlaybackScope
        RetireVodEpisodeSeasonRequest()
        return
    end if
    FinishVodEpisodeSeasonRequest(owner, Api_ParseOp(event.GetData()))
end sub

sub OnVodEpisodeSeasonError(event as Object)
    owner = m.vodEpisodeSeasonRequest
    sender = event.GetRoSGNode()
    if owner = invalid or sender = invalid then return
    if not owner.task.IsSameNode(sender) then return
    FinishVodEpisodeSeasonRequest(owner, invalid)
end sub

sub FinishVodEpisodeSeasonRequest(owner as Object, data as Dynamic)
    ' La respuesta sólo puede completar la intención aún visible y vigente.
    scene = m.top.GetScene()
    dialogOwned = false
    if scene <> invalid and scene.dialog <> invalid
        dialogOwned = owner.dialog.IsSameNode(scene.dialog) and owner.dialog.wasClosed <> true
    end if
    ' Api_ParseOp puede emitir una señal de renovación antes de regresar.
    ' Sólo el dueño que termina puede retirar la solicitud aún instalada.
    current = m.vodEpisodeSeasonRequest
    if current = invalid then return
    if not current.task.IsSameNode(owner.task) or not current.dialog.IsSameNode(owner.dialog) then return
    RetireVodEpisodeSeasonRequest()
    ' Un terminal o cancelación de otro contexto no controla el reproductor.
    if owner.catalogContext = invalid or owner.catalogContext <> CurrentPortalCatalogContext() or owner.scope = invalid or owner.scope <> CurrentWatchScope() or owner.scope <> m.vodPlaybackScope then return
    if m.player = invalid or not m.player.visible then return
    request = owner.request
    if request.epoch <> m.vodEpisodeNavigationEpoch or request.contentId <> m.player.vodContentId or request.seriesId <> m.player.vodSeriesContentId then return
    valid = m.top.visible = true and dialogOwned and owner.scope <> invalid and owner.scope = CurrentWatchScope() and owner.scope = m.vodPlaybackScope
    seasons = m.vodDetailSeasons
    seasonIndex = m.vodDetailSeasonIdx
    series = m.vodDetailSeries
    seriesData = m.vodDetailSeriesData
    if owner.resumeSerial <> invalid
        resume = m.vodResumeSeasonSnapshot
        if resume = invalid or not VodResumeSeasonCurrent(resume) then return
        if resume.serial <> owner.resumeSerial or resume.parent <> owner.titleId then return
        seasons = resume.seasons
        seasonIndex = resume.seasonIndex
        series = resume.detail
        seriesData = resume.detail
    else
        if series = invalid then return
        if valid then valid = owner.titleId = SafeStr(series.contentId)
    end if
    if valid and owner.automatic then valid = owner.mode = VodNextEpisodeMode()
    target = invalid
    if valid then target = ResolveVodEpisodeNavigationTarget(request, owner.automatic)
    if target <> invalid and target.pending = true and target.seriesId = owner.target.seriesId and target.seasonIndex = owner.target.seasonIndex and Type(data) = "roAssociativeArray"
        ad = data.assetData
        if ad = invalid then ad = data
        if Type(ad) = "roAssociativeArray" and (ad.contentId = invalid or (HasPlayableEpisodeId(ad.contentId) and SafeStr(ad.contentId) = target.seriesId)) and IsAvailableVodSeasonRow(ad) and Type(ad.simpleProgramList) = "roArray"
            if owner.resumeSerial <> invalid
                if not HasPlayableEpisodeId(ad.contentId) or SafeStr(ad.contentId) <> target.seriesId or ad.simpleProgramList.Count() > 500
                    ' El FINISHED automático ya consumió el recibo y dejó loading.
                    ' Cerrar ese intento sin afectar el Video de una elección manual.
                    if owner.automatic then ClosePlayer()
                    return
                end if
            end if
            season = seasons[target.seasonIndex]
            direction = 1
            if request.direction = "previous" then direction = -1
            rawEdge = invalid
            if VodExplicitSeasonNumberMatches(ad, season)
                rawEdge = ResolveVodRawSeasonBoundary(ad.simpleProgramList, season, direction, HasPlayableEpisodeId, IsAvailableVodSeasonRow)
            end if
            episodes = []
            if rawEdge <> invalid
                if owner.resumeSerial <> invalid
                    exact = BuildVodResumeSeasonSnapshot({child:rawEdge,parent:target.seriesId,epoch:request.epoch,serial:owner.resumeSerial,scope:owner.scope,catalogContext:owner.catalogContext},data)
                    if exact <> invalid then episodes = exact.season.episodes
                else
                    episodes = AdmitVodEpisodes(ad.simpleProgramList, series, HasPlayableEpisodeId, IsAvailableVodSeasonRow, FirstImageUrl, ad, seriesData)
                    OrderVisibleVodEpisodes(episodes)
                end if
            end if
            if episodes.Count() > 0
                candidate = {seasonId:season.seasonId,key:season.key,loaded:true,episodes:episodes}
                projection = []
                for i = 0 to seasons.Count() - 1
                    if i = target.seasonIndex then projection.Push(candidate) else projection.Push(seasons[i])
                end for
                admitted = ResolveVodSeriesNeighbor(projection, seasonIndex, request.contentId, request.seriesId, direction, HasPlayableEpisodeId, IsAvailableVodSeasonRow)
                if admitted <> invalid and admitted.pending <> true and admitted.seriesId = target.seriesId and SafeStr(admitted.item.contentId) = rawEdge
                    season.episodes = episodes
                    season.loaded = true
                    season.failed = false
                    StartResolvedVodEpisode(request, admitted, owner.automatic)
                    return
                end if
            end if
        end if
    end if
    if owner.automatic then ClosePlayer()
end sub

sub OnPlayerMenuAction(event as Object)
    sender = event.GetRoSGNode()
    if m.player = invalid or sender = invalid then return
    if not m.player.IsSameNode(sender) or m.player.visible <> true then return
    ' GetInfo captura la generación al emitir la acción, no al recibirla.
    notice = event.GetInfo()
    if Type(notice) <> "roAssociativeArray" then return
    generation = notice.menuActionGeneration
    if Type(generation) <> "Integer" and Type(generation) <> "roInt" then return
    if generation < 1 or generation <> m.player.menuActionGeneration then return
    ownerEpoch = notice.menuActionOwnerEpoch
    if Type(ownerEpoch) <> "Integer" and Type(ownerEpoch) <> "roInt" then return
    if ownerEpoch < 1 or ownerEpoch <> m.player.menuActionOwnerEpoch then return
    act = SafeStr(event.GetData())
    if act = "openGuide"
        if IsLiveSection(m.NAV[m.navIdx].id) and m.liveFullscreen
            OpenFullLivePanel(false)
        end if
    else if act = "toggleFav"
        if m.favoritesPersistenceSuspended = true or not CanFavoriteLivePreview() then return
        owner = LivePreviewSnapshot()
        if owner = invalid or owner.generation <> m.recoveryGeneration or owner.generation <> m.player.requestGeneration then return
        selection = ResolveLivePreviewSelection()
        if selection.state = "matched"
            playingIdx = selection.index
            if playingIdx < 0 or playingIdx >= m.items.Count() or IsLivePreviewCategoryProtected() then return
            cur = m.items[playingIdx]
        else if selection.state = "missing" and owner.directSelection = true
            ' Historial y Búsqueda pueden no conservar una fila del canal.
            ' Usar únicamente el descriptor del dueño Live admitido.
            cur = {}
            cur.Append(owner.item)
            favoriteColumn = LiveFavoriteColumn(cur._favColumnId)
            if favoriteColumn = invalid then favoriteColumn = LiveFavoriteColumn(cur._historyColumnId)
            if favoriteColumn = invalid and owner.favoriteColumnVerified = true then favoriteColumn = LiveFavoriteColumn(owner.columnId)
            if favoriteColumn <> invalid then cur["_favColumnId"] = favoriteColumn
            if LiveFavoriteText(cur._favCategoryName,128) = invalid and owner.favoriteColumnVerified = true
                if favoriteColumn <> invalid and favoriteColumn = LiveFavoriteColumn(owner.columnId)
                    category = LiveFavoriteText(owner.categoryName,128)
                    if category <> invalid then cur["_favCategoryName"] = category
                end if
            end if
        else
            return
        end if
        if not LiveFavoriteRestrictionAllowed(cur) then return
        added = ToggleFavItem(cur, selection.state = "matched" and owner.directSelection <> true)
        if added = invalid
            ShowFavToast("No se pudo guardar Favoritos")
            return
        end if
        m.player.isFavorite = added
        ShowFavToast(Tern(added, "Agregado a Favoritos: " + SafeStr(cur.name), "Quitado de Favoritos: " + SafeStr(cur.name)))
    else if act = "exitPlayer"
        if IsLiveSection(m.NAV[m.navIdx].id) and m.liveFullscreen
            ExitLiveFullscreen()
            RenderRail() : RenderHeader() : RenderGrid()
        else
            ClosePlayer()
        end if
    end if
end sub
function HandleRemoteKey(key as String) as Boolean
    if IsHomeShelf("overview")
        if m.homeOverview = invalid or m.homeOverview.scope <> CurrentWatchScope() then LoadHomeOverviewShelf() : return true
    end if
    if m.NAV[m.navIdx].id = "search" and m.searchViewScopeBound = true and SearchViewContextChanged()
        ClearRetiredSearchView()
        return true
    end if
    if IsHomeShelf("favorites") and m.homeFavoriteScope <> CurrentWatchScope()
        if m.vodFavoriteDialog <> invalid then RetireVodFavoriteDialog()
        m.lastVodPlaybackItem = invalid
        m.vodRetrySnapshot = invalid
        m.vodErrorActive = false
        if m.vodDetailMode <> "" or m.vodRetainedDetail <> invalid
            CloseVodDetail(false)
        else
            LoadHomeFavoriteShelf()
        end if
        if m.player.visible or m.vodRetainedDetail <> invalid then ClosePlayer(false)
        if m.top.visible then m.top.SetFocus(true)
        return true
    end if
    if IsHomeShelf("recent-live") and m.homeRecentLiveScope <> CurrentWatchScope()
        if m.player.visible then ClosePlayer(false)
        LoadHomeRecentLiveShelf()
        return true
    end if
    if IsHomeShelf("recent") and m.homeRecentScope <> CurrentWatchScope()
        m.lastVodPlaybackItem = invalid
        m.vodRetrySnapshot = invalid
        m.vodErrorActive = false
        if m.vodDetailMode <> "" or m.vodRetainedDetail <> invalid
            CloseVodDetail(false)
        else
            LoadHomeRecentShelf()
        end if
        if m.player.visible or m.vodRetainedDetail <> invalid then ClosePlayer(false)
        if m.top.visible then m.top.SetFocus(true)
        return true
    end if
    if m.NAV[m.navIdx].id = "home" and IsHomeShelf()
        if m.homeContinueScope <> CurrentWatchScope()
            if m.homeContinueDialog <> invalid then RetireHomeContinueDialog()
            if m.player.visible then ClosePlayer(false)
            if m.vodDetailMode <> "" then CloseVodDetail(false)
            LoadHomeContinueShelf()
            return true
        end if
    end if
    if m.NAV[m.navIdx].id = "history" and m.historyRenderScope <> CurrentWatchScope()
        RefreshHistoryScope()
        LoadCategoriesForSection()
        return true
    end if
    if m.vodRetainedDetail <> invalid
        if not RetainedVodContextCurrent(m.vodRetainedDetail)
            CloseRetiredVodDetail()
            return true
        end if
        if m.vodRetainedDetail.phase = "pending" then return true
        if m.vodRetainedDetail.phase = "paused" then return HandleVodDetailKey(key)
    end if
    if m.player.visible
        navId = m.NAV[m.navIdx].id
        if m.liveFullscreen = true and not IsLiveSection(navId)
            owner = LivePreviewSnapshot()
            valid = owner <> invalid
            if valid then valid = Type(owner.item) = "roAssociativeArray" and owner.directSelection = true and LivePreviewScope() <> invalid and LivePreviewScope() = CurrentWatchScope()
            if valid then valid = owner.generation = m.recoveryGeneration and owner.generation = m.player.requestGeneration
            if valid then valid = SafeStr(owner.item.channelCode) <> "" and SafeStr(owner.item.channelCode) = SafeStr(m.player.channelCode)
            if valid then valid = ResolveLivePreviewSelection().state <> "stale"
            if not valid
                if key = "back" then ClosePlayer()
                return true
            end if
            if m.player.menuOpen = true then return m.player.CallFunc("HandleMenuKey",key)
            if key = "back"
                ClosePlayer()
            else if key = "OK" or key = "options"
                m.player.CallFunc("OpenPlayerMenu","live-direct")
            else
                m.player.poke = true
            end if
            return true
        end if
        if m.vodNearEndPanel <> invalid
            if HandleVodNearEndKey(key) then return true
        end if
        if m.player.menuOpen = true
            return m.player.CallFunc("HandleMenuKey", key)
        end if
        navId = m.NAV[m.navIdx].id
        isVod = IsVodSection(navId) or navId = "search"
        if navId = "history" and m.gridIdx >= 0 and m.gridIdx < m.items.Count()
            isVod = SafeStr(m.items[m.gridIdx]._historyKind) = "vod"
        end if
        if IsLiveSection(navId) and m.liveFullscreen
            return HandleFullLiveKey(key)
        end if
        if isVod and m.player.CallFunc("HandleVodControlKey", key) = true then return true
        embeddedLive = (IsLiveSection(navId) and not m.liveFullscreen)
        if embeddedLive
            keepNavigating = true
        else if key = "back"
            if isVod and m.vodRetainedPauseObserver = true
                if TryReturnVodDetailPaused() then return true
            end if
            ClosePlayer()
        else if isVod and (key = "OK" or key = "options")
            m.player.CallFunc("OpenPlayerMenu", "vod")
        else if isVod and key = "play"
            m.player.transport = "playpause"
        else if isVod and key = "right"
            m.player.transport = "seekfwd"
        else if isVod and key = "left"
            m.player.transport = "seekback"
        else if isVod and (key = "up" or key = "down")
            m.player.poke = true
        else if isVod and key = "rewind"
            m.player.transport = "seekback"
        else if isVod and key = "fastforward"
            m.player.transport = "seekfwd"
        else if key = "OK"
            m.player.CallFunc("OpenPlayerMenu", "live")
        else if key = "play"
            m.player.poke = true
        end if
        if not embeddedLive then return true
    end if
    if m.vodDetailMode <> "" then return HandleVodDetailKey(key)
    if m.NAV[m.navIdx].id = "vivo" and m.gridState = "ready" and not m.liveFullscreen
        if HandleLiveCategorySearchKey(key) then return true
    end if
    if m.NAV[m.navIdx].id = "search"
        if HandleSearchTypeKey(key) then return true
    end if
    if key = "play" and (m.region = "grid" or m.region = "cats")
        if RetryFailedVodPage() then return true
    end if
    if key = "options"
        if m.NAV[m.navIdx].id = "home" and m.region = "grid"
            if IsHomeShelf("overview")
                ShowHomeOverviewOptions()
                return true
            end if
            if IsHomeShelf() and ShowHomeContinueOptions() then return true
        end if
        if m.region = "nav"
            if CountStarPress() then return true
        else if IsVodFilterContext()
            if m.region = "grid" and m.gridState = "ready" and m.gridIdx >= 0 and m.gridIdx < m.items.Count()
                row = m.items[m.gridIdx]
                if (m.NAV[m.navIdx].id <> "history" or row._historyKind = "vod") and VodFavoriteKey(row) <> "" and m.favoritesPersistenceSuspended <> true and m.favoritesScope <> invalid and m.favoritesScope = CurrentWatchScope()
                    ShowVodFavoriteOptions()
                    return true
                end if
            end if
            CycleVodFilter()
        else
            ToggleFav()
        end if
        return true
    else if key = "back"
        return MoveBack()
    else if key = "OK"
        Select_()
        return true
    else if key = "up"
        Move("up")
        return true
    else if key = "down"
        Move("down")
        return true
    else if key = "left"
        Move("left")
        return true
    else if key = "right"
        Move("right")
        return true
    end if
    return false
end function
sub Select_()
    if m.region = "nav" and m.navCursor = m.navIdx and m.NAV[m.navIdx].id = "vivo" and m.catTask <> invalid then return
    if m.gridState = "error" and m.gridErrorScope = "columns" and m.NAV[m.navIdx].id = "vivo"
        if m.region = "grid" or m.region = "cats" or (m.region = "nav" and m.navCursor = m.navIdx)
            LoadCategoriesForSection()
            return
        end if
    end if
    if m.region = "nav" and m.navCursor = m.navIdx and m.gridState = "error" and m.gridErrorScope = "filter"
        if IsVodSection(m.NAV[m.navIdx].id) and not m.seriesMode
            if m.vodLoadingMore <> true
                m.pendingEnter = true
                LoadItemsForCurrentCategory(false)
            end if
            return
        end if
    end if
    if m.region = "nav"
        if m.NAV[m.navIdx].id = "vivo" and m.navCursor = m.navIdx and m.categories.Count() > 0
            m.liveCatCursor = m.catIdx
            m.region = "cats"
            RenderRail() : RenderCategories() : RenderGrid()
        else
            EnterContent()
        end if
    else if m.region = "cats"
        if m.NAV[m.navIdx].id = "vivo"
            target = m.liveCatCursor
            ChooseCat(target)
            if m.gridState = "locked"
                m.adultPendingCat = target
                PinDispatch()
            else
                m.savedLiveCatIdx = target
                m.region = "grid"
                m.gridIdx = 0
                m.rowOffset = 0
                RenderRail() : RenderCategories() : RenderGrid()
            end if
            return
        end if
        if m.gridState = "locked"
            if m.adultUnlocked
                m.region    = "grid"
                m.gridState = "loading"
                RenderGrid()
                LoadItemsForCurrentCategory()
            else
                m.adultPendingCat = m.catIdx
                PinDispatch()
            end if
        else if m.gridState = "error" and IsVodSection(m.NAV[m.navIdx].id)
            LoadItemsForCurrentCategory(false)
        else if m.gridState = "empty" and m.vodFilter <> "all" and m.rawItems.Count() > 0
            MaybeLoadMoreVod()
            RenderHeader()
        else if m.gridState = "ready" and m.items.Count() > 0
            m.region  = "grid"
            retainedPartial = IsVodSection(m.NAV[m.navIdx].id) and m.vodFailedPage <> invalid
            retainedCached = false
            if m.vodCacheActiveKey <> invalid then retainedCached = HasCurrentVodCacheFocus()
            if (not retainedPartial and not retainedCached) or m.gridIdx < 0 or m.gridIdx >= m.items.Count()
                m.gridIdx = 0
                m.rowOffset = 0
            end if
            RenderRail()
            RenderCategories()
            RenderGrid()
        end if
    else if m.region = "grid_fav"
        ToggleFav()
    else if m.region = "preview"
        if IsLiveSection(m.NAV[m.navIdx].id)
            if m.gridState <> "ready" then return
            if m.previewBtnIdx = 1
                ToggleFav()
            else if m.previewBtnIdx = 2 and m.NAV[m.navIdx].id = "vivo" and m.categories.Count() > 0
                m.liveCatCursor = m.catIdx
                m.region = "cats"
                RenderRail() : RenderCategories() : RenderGrid()
            else if HasActiveLivePreview()
                playingIdx = LivePreviewRow()
                if not CanExpandLivePreview(playingIdx) then return
                m.gridIdx = playingIdx
                m.liveFullscreen = true
                m.fullPanelMode = ""
                m.fullPanelFavFocus = false
                m.fullPanelWaiting = false
                m.content.visible = false
                m.rail.visible = false
                m.liveCatOverlay.visible = false
                m.player.displayMode = "fullscreen"
                m.player.poke = true
            else if m.gridState = "ready"
                OpenItem(m.gridIdx)
            end if
        end if
    else if m.region = "grid"
        if m.gridState = "locked"
            if m.adultUnlocked
                m.gridState = "loading"
                RenderGrid()
                LoadItemsForCurrentCategory()
            else
                m.adultPendingCat = m.catIdx
                PinDispatch()
            end if
        else if m.gridState = "error"
            if m.NAV[m.navIdx].id = "search"
                if SafeStr(m.lastSearch).Trim() <> ""
                    RunSearch(m.lastSearch, true)
                else
                    ShowSearchDialog()
                end if
            else
                LoadItemsForCurrentCategory()
            end if
        else if m.gridState = "empty" and m.NAV[m.navIdx].id = "search"
            if CanRecoverFilteredSearch()
                RecoverFilteredSearch()
            else
                RequestMoreSearchResults()
            end if
        else if m.gridState = "empty" and m.vodFilter <> "all" and m.rawItems.Count() > 0
            MaybeLoadMoreVod()
            RenderHeader()
        else if m.gridState = "ready"
            OpenItem(m.gridIdx)
        end if
    end if
end sub
sub PinDispatch()
    if m.adultPendingCat < 0
        m.adultPendingCat = m.catIdx
    end if
    if not v4a10()
        PinShowCreate()
    else
        PinShowVerify()
    end if
end sub
function MoveBack() as Boolean
    if m.region = "grid_fav"
        m.region = "grid"
        RenderGrid()
        return true
    else if m.region = "grid"
        if m.seriesMode
            ExitSeries()
            return true
        end if
        sectionId = m.NAV[m.navIdx].id
        if HasRetainedLiveCategoryStatus() and m.catIdx >= 0 and m.catIdx < m.categories.Count()
            m.liveCatCursor = m.catIdx
            m.region = "cats"
        else if sectionId = "home" or sectionId = "favs"
            m.region = "cats"
        else
            m.region = CatalogGridBackRegion(sectionId, IsLiveSection(sectionId))
        end if
    else if m.region = "cats"
        if HasRetainedLiveCategoryStatus()
            m.region = "nav"
        else if m.NAV[m.navIdx].id = "vivo"
            m.liveCatCursor = m.catIdx
            m.region = "grid"
        else
            m.region = "nav"
        end if
    else if m.region = "preview"
        m.region = "nav"
        if m.NAV[m.navIdx].id = "favs" then m.region = "cats"
    else
        return false ' ya estamos en "nav": dejar que suba (salir de la app)
    end if
    RenderRail()
    RenderCategories()
    RenderGrid()
    return true
end function
sub Move(d as String)
    r = m.region
    if r = "nav"
        if d = "up"
            if m.navCursor > 0
                m.navCursor = m.navCursor - 1
                m.pendingEnter = false
                RenderRail()
            end if
        else if d = "down"
            if m.navCursor < m.NAV.Count() - 1
                m.navCursor = m.navCursor + 1
                m.pendingEnter = false
                RenderRail()
            end if
        else if d = "right"
            if m.NAV[m.navIdx].id <> "favs" and IsLiveSection(m.NAV[m.navIdx].id) and m.navCursor = m.navIdx and m.gridState = "ready" and m.items.Count() > 0
                m.region = "preview"
                m.previewBtnIdx = 0
                RenderRail() : RenderCategories() : RenderGrid()
            else
                EnterContent()
            end if
        end if
        return
    end if
    if r = "cats"
        maxI = m.categories.Count() - 1
        if m.NAV[m.navIdx].id = "vivo"
            if d = "up" and m.liveCatCursor > 0
                m.liveCatCursor = m.liveCatCursor - 1
                RenderCategories()
            else if d = "down" and m.liveCatCursor < maxI
                m.liveCatCursor = m.liveCatCursor + 1
                RenderCategories()
            else if d = "right"
                Select_()
            end if
            return
        else if d = "left"
            if m.catIdx > 0
                ChooseCat(m.catIdx - 1)
            else
                MoveBack()
            end if
        else if d = "right"
            if m.catIdx < maxI then ChooseCat(m.catIdx + 1)
        else if d = "down"
            if m.gridState = "locked"
                PinDispatch()
            else if m.gridState = "ready"
                m.region = "grid"
                retainedPartial = IsVodSection(m.NAV[m.navIdx].id) and m.vodFailedPage <> invalid
                if IsHomeShelf("overview") and m.homeOverview <> invalid
                    ' El índice lógico debe coincidir con la tarjeta del renglón enfocado.
                    SetHomeOverviewFocus(m.homeOverview.rowIndex,m.homeOverview.cardIndex)
                else if not retainedPartial or m.gridIdx < 0 or m.gridIdx >= m.items.Count()
                    m.gridIdx = 0
                    m.rowOffset = 0
                end if
                RenderRail()
                RenderCategories()
                RenderGrid()
            end if
        end if
        return
    end if
    if r = "grid_fav"
        n = m.items.Count()
        if d = "left"
            m.region = "grid"
            RenderGrid()
        else if d = "up" and m.gridIdx > 0
            m.gridIdx = m.gridIdx - 1
            EnsureLiveChannelVisible()
            RenderGrid()
        else if d = "down" and m.gridIdx < n - 1
            m.gridIdx = m.gridIdx + 1
            EnsureLiveChannelVisible()
            RenderGrid()
        end if
        return
    end if
    if r = "grid"
        if IsHomeShelf("overview") and m.gridState = "ready" then MoveHomeOverview(d) : return
        if m.gridState <> "ready"
            if d = "down" and m.gridState = "empty" and m.NAV[m.navIdx].id = "search"
                RequestMoreSearchResults()
                return
            end if
            if d = "left"
                m.region = "nav"
                RenderRail()
                RenderCategories()
                RenderGrid()
            end if
            return
        end if
        n = m.items.Count()
        if IsLiveSection(m.NAV[m.navIdx].id)
            if d = "left"
                m.region = "preview"
                m.previewBtnIdx = PreviewBtnCount() - 1
                RenderRail() : RenderCategories() : RenderGrid()
            else if d = "right"
                m.region = "grid_fav"
                RenderGrid()
            else if d = "up" and m.gridIdx > 0
                m.gridIdx = m.gridIdx - 1
                EnsureLiveChannelVisible()
                RenderGrid()
            else if d = "down" and m.gridIdx < n - 1
                m.gridIdx = m.gridIdx + 1
                EnsureLiveChannelVisible()
                RenderGrid()
            end if
            return
        end if
        cols = GRID_COLS()
        if d = "up" and m.NAV[m.navIdx].id = "home" and m.gridIdx < cols
            m.region = "cats"
            RenderCategories() : RenderGrid()
            return
        end if
        if d = "left" and m.gridIdx mod cols = 0
            MoveBack()
            return
        end if
        nextIndex = NextCatalogGridIndex(m.gridIdx, n, cols, d)
        if nextIndex <> m.gridIdx
            m.gridIdx = nextIndex
            EnsureRowVisible()
            RenderGrid()
        else if d = "down" and m.NAV[m.navIdx].id = "search"
            RequestMoreSearchResults()
        else if d = "down" and IsVodSection(m.NAV[m.navIdx].id)
            MaybeLoadMoreVod()
        end if
        return
    end if
    if r = "preview"
        if d = "up" or d = "down" then return
        maxBtn = PreviewBtnCount() - 1
        if d = "left"
            if m.previewBtnIdx > 0
                m.previewBtnIdx = m.previewBtnIdx - 1
            else
                m.region = "nav"
            end if
        else if d = "right"
            if m.previewBtnIdx < maxBtn
                m.previewBtnIdx = m.previewBtnIdx + 1
            else
                m.region = "grid"
            end if
        end if
        RenderRail() : RenderCategories() : RenderGrid()
        return
    end if
end sub
function Max(a as Integer, b as Integer) as Integer
    if a > b then return a
    return b
end function
function Min(a as Integer, b as Integer) as Integer
    if a < b then return a
    return b
end function

function RetainedVodContextCurrent(owner as Object) as Boolean
    ' El ámbito local puede no existir; el contexto técnico debe seguir vigente.
    if owner.scope <> CurrentWatchScope() or owner.catalogContext = invalid then return false
    return owner.catalogContext = CurrentPortalCatalogContext()
end function

sub CloseRetiredVodDetail()
    ' Retirar la proyección antes de detener el renderer para que el cierre
    ' normal no vuelva a dibujar ni confirme la ficha de otro contexto.
    m.vodDetailContextRetired = true
    m.vodDetailMode = ""
    CloseVodDetail()
end sub

' La ficha sólo recupera control cuando Video confirma la pausa de su dueño.
function RetainedVodDetailMatches(owner as Dynamic) as Boolean
    if owner = invalid or m.vodDetailItem = invalid then return false
    ' Retener un renderer no exige persistencia local. Sí exige el mismo
    ' intento, ámbito observado y contexto técnico de la ficha original.
    if not RetainedVodContextCurrent(owner) then return false
    if owner.scope <> m.vodPlaybackScope then return false
    if m.vodPlaybackCatalogContext = invalid or owner.catalogContext <> m.vodPlaybackCatalogContext then return false
    origin = m.vodDetailViewContext
    if origin = invalid or origin.scope <> owner.scope or origin.catalogContext <> owner.catalogContext then return false
    if m.vodDetailContextRetired = true then return false
    if m.vodDetailMode <> "movie" and m.vodDetailMode <> "episode" then return false
    if m.vodDetailMode <> owner.mode then return false
    detailSeries = ""
    if m.vodDetailMode = "episode"
        if m.vodDetailSeries <> invalid then detailSeries = SafeStr(m.vodDetailSeries.contentId)
        if SafeStr(m.vodEpisodeParentId) <> "" then detailSeries = SafeStr(m.vodEpisodeParentId)
    else if (m.NAV[m.navIdx].id = "history" or (m.NAV[m.navIdx].id = "home" and IsHomeShelf("history"))) and m.vodDetailItem._historySeriesMode = true
        detailSeries = SafeStr(m.vodDetailItem._historySeriesContentId)
    end if
    if detailSeries <> owner.seriesId then return false
    return SafeStr(m.vodDetailItem.contentId) = owner.contentId and m.player.vodContentId = owner.contentId and m.player.vodSeriesContentId = owner.seriesId
end function

function TryReturnVodDetailPaused(episodeList = invalid as Dynamic) as Boolean
    if m.vodRetainedDetail <> invalid then return true
    if m.lastVodPlaybackItem = invalid then return false
    title = SafeStr(m.lastVodPlaybackItem.contentId)
    series = ""
    if m.lastVodPlaybackSeriesMode then series = SafeStr(m.lastVodPlaybackSeriesId)
    owner = {contentId:title,seriesId:series,mode:m.vodDetailMode,phase:"pending",episodeList:episodeList,scope:m.vodPlaybackScope,catalogContext:m.vodPlaybackCatalogContext}
    if title = "" or not RetainedVodDetailMatches(owner) then return false
    timer = CreateObject("roSGNode", "Timer")
    if timer = invalid then return false
    timer.duration = 3
    timer.repeat = false
    if not timer.ObserveField("fire", "OnVodRetainedPauseTimeout") then return false
    m.vodRetainedPauseTimer = timer
    m.vodRetainedDetail = owner
    timer.control = "start"
    if m.vodRetainedDetail = invalid then return true
    admitted = false
    if episodeList = invalid
        admitted = m.player.CallFunc("RequestVodRetainedPause", title, series)
    else
        admitted = m.player.CallFunc("RequestVodRetainedPause", title, series, episodeList)
    end if
    if not admitted
        m.vodRetainedDetail = invalid
        RetireVodRetainedPauseTimer()
        return false
    end if
    return true
end function

sub RetireVodRetainedPauseTimer()
    timer = m.vodRetainedPauseTimer
    m.vodRetainedPauseTimer = invalid
    if timer = invalid then return
    timer.UnobserveField("fire")
    timer.control = "stop"
end sub

sub OnVodRetainedPauseTimeout(event as Object)
    timer = event.GetRoSGNode()
    if timer = invalid or m.vodRetainedPauseTimer = invalid then return
    if not timer.IsSameNode(m.vodRetainedPauseTimer) then return
    if m.vodRetainedDetail = invalid or m.vodRetainedDetail.phase <> "pending" then return
    if not RetainedVodContextCurrent(m.vodRetainedDetail)
        CloseRetiredVodDetail()
        return
    end if
    if m.vodRetainedDetail.episodeList <> invalid
        m.vodRetainedDetail = invalid
        RetireVodRetainedPauseTimer()
        m.player.CallFunc("CancelVodRetainedPause")
        return
    end if
    ClosePlayer()
end sub

sub OnVodRetainedPauseStatus(event as Object)
    sender = event.GetRoSGNode()
    if sender = invalid or not sender.IsSameNode(m.player) then return
    owner = m.vodRetainedDetail
    if owner = invalid then return
    status = event.GetData()
    if status <> m.player.vodRetainedPauseStatus then return
    if not RetainedVodContextCurrent(owner)
        CloseRetiredVodDetail()
        return
    end if
    if status = "paused" and owner.phase = "pending"
        if not RetainedVodDetailMatches(owner) or not m.player.CallFunc("CanPresentVodRetainedPause", owner.contentId, owner.seriesId)
            if owner.episodeList <> invalid
                m.vodRetainedDetail = invalid
                RetireVodRetainedPauseTimer()
                m.player.CallFunc("CancelVodRetainedPause")
                return
            end if
            ClosePlayer()
            return
        end if
        RetireVodRetainedPauseTimer()
        owner.phase = "paused"
        rect = m.player.CallFunc("PresentVodRetainedViewport", owner.contentId, owner.seriesId)
        owner.previewRect = invalid
        if Type(rect) = "roArray"
            if rect.Count() = 4 then owner.previewRect = rect
        end if
        m.player.visible = owner.previewRect <> invalid
        m.vodDetailOverlay.visible = true
        m.content.visible = false
        m.rail.visible = false
        RenderVodDetail()
        m.top.SetFocus(true)
        if owner.episodeList <> invalid
            if not ShowRetainedSeasonList(owner.episodeList,0) then ResumeRetainedVodDetail()
        end if
    else if status = "idle"
        if owner.episodeList <> invalid and owner.phase = "pending"
            m.vodRetainedDetail = invalid
            RetireVodRetainedPauseTimer()
            return
        end if
        ClosePlayer()
    end if
end sub

function ResumeRetainedVodDetail() as Boolean
    if m.vodRetainedEpisodeList <> invalid then RetireRetainedEpisodeList()
    owner = m.vodRetainedDetail
    if owner = invalid then return false
    if not RetainedVodContextCurrent(owner)
        CloseRetiredVodDetail()
        return false
    end if
    if owner.phase <> "paused" or not RetainedVodDetailMatches(owner)
        ClosePlayer(false)
        return false
    end if
    if not m.player.CallFunc("CanPresentVodRetainedPause", owner.contentId, owner.seriesId) then return false
    if owner.previewRect <> invalid
        if not m.player.CallFunc("RestoreVodRetainedViewport", owner.contentId, owner.seriesId)
            ClosePlayer()
            return false
        end if
    end if
    m.vodRetainedDetail = invalid
    RetireVodRetainedPauseTimer()
    m.vodDetailOverlay.visible = false
    m.player.visible = true
    if not m.player.CallFunc("ResumeVodRetainedPause", owner.contentId, owner.seriesId)
        ClosePlayer()
        return false
    end if
    m.top.SetFocus(true)
    return true
end function

sub RetireCatalogContext()
    if m.vodResumeSeasonRequest <> invalid or m.vodResumeSeasonSnapshot <> invalid then RetireVodResumeSeason()
    m.liveColumnsPartial = false
    m.liveItemsPartial = false
    if m.gridArtworkOwners <> invalid then RetireGridPosterArtwork()
    if m.historySearchDialog <> invalid then RetireHistorySearchSuggestions()
    m.searchHistoryRequested = false
    if m.homeContinueDialog <> invalid then RetireHomeContinueDialog()
    if m.vodFavoriteDialog <> invalid then RetireVodFavoriteDialog()
    ' Desvincular primero; los callbacks en cola no pueden consumir un propietario nuevo.
    columns = m.catTask
    m.catTask = invalid
    m.activeColumnCatalogContext = invalid
    if columns <> invalid
        columns.UnobserveField("rawResp")
        columns.UnobserveField("error")
        columns.control = "STOP"
    end if
    RetireCatalogItemTask()
    RetireSearchTask()
    dlg = m.searchDlg
    m.searchDlg = invalid
    m.searchHasHistoryButton = false
    if dlg <> invalid
        dlg.UnobserveField("text")
        dlg.UnobserveField("buttonSelected")
        dlg.UnobserveField("wasClosed")
        dlg.close = true
    end if
    probe = m.codecProbeTask
    m.codecProbeTask = invalid
    m.codecResultOwner = invalid
    if probe <> invalid
        probe.UnobserveField("probeResult")
        probe.UnobserveField("done")
        probe.control = "STOP"
    end if
    timer = m.codecProbeTimer
    m.codecProbeTimer = invalid
    if timer <> invalid
        timer.UnobserveField("fire")
        timer.control = "stop"
    end if
    m.codecProbeGen = m.codecProbeGen + 1
    m.codecGridScope = invalid
    m.codecProbeTaskScope = invalid
    m.codecGridAttempted = {}
    m.catCache = {}
    m.itemCache = {}
    m.liveCatalogCacheStamps = invalid
    m.liveSearch = invalid
    if m.liveSearchDialog <> invalid then RetireLiveCategorySearchDialog()
    m.catCacheOrder = []
    m.itemCacheOrder = []
    m.vodPageCache = invalid
    m.vodMetadataCache = invalid
    m.vodMetadataScope = invalid
    m.vodPageCacheOrder = []
    m.vodCacheActiveKey = invalid
    m.vodCacheFocusRestoring = false
    m.categories = []
    m.rawItems = []
    m.items = []
    m.savedGrid = invalid
    m.gridState = "empty"
    m.gridIdx = 0
    m.rowOffset = 0
    m.catIdx = 0
    m.savedLiveCatIdx = 1
    m.liveCatCursor = 0
    m.pendingEnter = false
    m.vodLoadingMore = false
    m.vodPage = 0
    m.vodTotal = invalid
    m.pendingVodPage = invalid
    m.searchSnapshot = invalid
    m.searchViewScope = invalid
    m.searchViewCatalogContext = invalid
    m.searchViewScopeBound = false
    m.searchDialogScopeBound = false
    m.searchDialogCatalogContext = invalid
    m.searchQuery = ""
    m.searchText = ""
    m.searchTargetIdx = invalid
    m.lastSearch = invalid
    m.searchPendingPage = invalid
    m.searchPage = 0
    m.searchPageFailed = false
    m.searchPartialPageAdvanced = false
    m.searchExhausted = true
    m.liveSessionChannelId = ""
    m.liveSessionCatId = ""
    m.startupRecord = invalid
    m.lastSavedSignature = ""
    m.resumeLiveOnLoad = false
    m.startupActive = false
    m.startupPlayback = false
    m.startupTriedCats = {}
    m.pendingLiveSave = invalid
    RetireLivePreviewOwner()
    m.switchingLive = false
    m.fullPanelWaiting = false
    m.fullPanelPositions = {}
    m.homeContinueScope = invalid
    m.homeRecentScope = invalid
    m.homeRecentLiveScope = invalid
    m.homeOverview = invalid
    m.homeOverviewReturn = invalid
    m.homeFavoriteScope = invalid
    m.homeFavoriteKind = ""
    m.historyRenderScope = invalid
    m.historyScopeNeedsReload = false
    m.catalogContextNeedsReload = true
    m.vodCodecCache = {}
    m.codecCacheLoaded = false
    m.vodAudioCache = {}
    m.favList = []
    m.favs = {}
    m.favs.SetModeCaseSensitive()
    m.favoriteShelfScope = invalid
    m.favoriteShelfIndex = invalid
    m.vodFavList = []
    m.vodFavs = {}
    m.vodFavs.SetModeCaseSensitive()
    m.favoritesScope = invalid
    m.favoritesPersistenceSuspended = true
    if m.started
        m.workingImageHosts = []
        m.workingImageHostSet = {}
        m.deadImageHosts = {}
        m.deadImageHostOrder = []
        m.navIdx = 0
        m.navCursor = 0
        m.section = "home"
        m.region = "nav"
    end if
end sub

sub RetirePinContext()
    ' No ejecutar PinCancel: la transición de cuenta no autoriza una ruta ni foco.
    pin = m.pinDlg
    errorDlg = m.pinErrorDlg
    timer = m.pinResetTimer
    m.pinDlg = invalid
    m.pinErrorDlg = invalid
    m.pinResetTimer = invalid
    m.pinResetDlg = invalid
    m.pinResetMessage = ""
    m.pinEntry1 = ""
    m.pinEntry2 = ""
    m.pinMode = ""
    m.pinContext = ""
    m.pinVodDetailOwner = invalid
    m.liveChannelPinOwner = invalid
    m.liveCategoryPinOwner = invalid
    m.liveChannelPinGrant = invalid
    m.vodDetailPinGrant = invalid
    m.adultPendingIdx = -1
    m.adultPendingCat = -1
    m.adultUnlocked = false
    if timer <> invalid
        timer.UnobserveField("fire")
        timer.control = "stop"
    end if
    if pin <> invalid
        pin.UnobserveField("buttonSelected")
        pin.UnobserveField("wasClosed")
        pin.close = true
    end if
    if errorDlg <> invalid
        errorDlg.UnobserveField("buttonSelected")
        errorDlg.UnobserveField("wasClosed")
        errorDlg.close = true
    end if
end sub

sub RetirePlaybackContext()
    m.recentVodDiagnosticScope = invalid
    m.top.recentVodErrors = []
    if m.vodNearEndPanel <> invalid then RetireHomeVodNearEndNotice()
    m.vodNearEndCancelled = invalid
    ' Retirar antes de instalar otro contexto o volver a mostrar Home.
    RetireCatalogContext()
    RetirePinContext()
    m.vodPlaybackScope = invalid
    m.vodPlaybackCatalogContext = invalid
    if m.player <> invalid then m.player.episodeNavigation = {}
    RetireVodDetailWarning()
    RetireCodecWarning()
    RetireVodDetailTask()
    RetireVodDetailProbe()
    if m.episodeArtworkOwners <> invalid then RetireEpisodePosterArtwork()
    RetireVodDetailPoster()
    m.vodSeasonRequest = invalid
    m.vodDetailMode = ""
    if m.vodDetailRailFocused = true then m.navCursor = m.navIdx
    m.vodDetailRailFocused = false
    m.vodDetailViewContext = invalid
    m.vodDetailContextRetired = true
    m.vodDetailItem = invalid
    m.vodDetailSeries = invalid
    m.vodDetailData = invalid
    m.vodDetailSeriesData = invalid
    m.vodDetailSeasons = []
    m.vodRetrySnapshot = invalid
    m.lastVodPlaybackItem = invalid
    m.vodEpisodeParentId = ""
    m.vodDetailLoading = false
    m.vodErrorActive = false
    m.vodErrorDetail = invalid
    m.adultUnlocked = false
    ClosePlayer(false)
    if m.vodDetailOverlay <> invalid
        m.vodDetailOverlay.visible = false
        m.vodDetailOverlay.RemoveChildren(m.vodDetailOverlay.GetChildren(-1, 0))
    end if
    if m.gridArea <> invalid
        RenderRail() : RenderHeader() : RenderCategories() : RenderGrid()
    end if
end sub
