' Rehidratar únicamente arte transitorio del Historial. No modificar registro.
function HistoryArtworkNow() as Integer
    return CreateObject("roDateTime").AsSeconds()
end function

function HistoryArtworkColumnAllowed(column as Integer, now as Integer) as Boolean
    if column <= 0 then return false
    categories = invalid
    if m.historyArtworkOwner <> invalid then categories = m.historyArtworkOwner.categories
    if categories = invalid and m.catCache <> invalid then categories = ReadLiveCatalogCacheEntry(m.catCache,"vivo","categories",now)
    if Type(categories) <> "roArray" then return false
    matches = 0
    allowed = false
    for each category in categories
        if Type(category) = "roAssociativeArray"
            id = LiveFavoriteColumn(category.id)
            alternate = LiveFavoriteColumn(category.columnId)
            if id = column or alternate = column
                matches++
                if (category.id <> invalid and id = invalid) or (category.columnId <> invalid and alternate = invalid) then return false
                if (id <> invalid and alternate <> invalid and id <> alternate) then return false
                allowed = HasVodSeasonRestrictionShape(category) and CatalogRowLocalScopeAllowed(category) and HistoryDescriptorText(category.name,128) <> invalid and not IsCatAdult(category) and not IsLocked(category)
            end if
        end if
    end for
    return matches = 1 and allowed
end function

function HistoryArtworkRowMissing(row as Dynamic, scope as String) as Boolean
    if Type(row) <> "roAssociativeArray" then return false
    if row._historyKind <> "live" or row._historyScope <> scope or not CatalogRowLocalScopeAllowed(row) then return false
    if not HasVodSeasonRestrictionShape(row) or IsLocked(row) then return false
    if HistoryDescriptorId(row.channelCode) = invalid or LiveFavoriteColumn(row._historyColumnId) = invalid then return false
    for each field in ["id","contentId"]
        if row[field] <> invalid and HistoryDescriptorId(row[field]) = invalid then return false
    end for
    if ImageUrlsForItem(row).Count() <> 0 then return false
    count = 0
    for each other in m.rawItems
        if Type(other) = "roAssociativeArray" and other._historyScope = scope and other._historyKind = "live"
            if HistoryDescriptorId(other.channelCode) = HistoryDescriptorId(row.channelCode)
                count++
            end if
        end if
    end for
    return count = 1
end function

function HistoryArtworkCandidate(row as Object, channels as Object, scope as String) as Dynamic
    if CurrentWatchScope() <> scope then return invalid
    expected = HistoryDescriptorId(row.channelCode)
    expectedId = HistoryDescriptorId(row.id)
    selected = invalid
    matches = 0
    for each channel in channels
        if Type(channel) = "roAssociativeArray"
            code = HistoryDescriptorId(channel.channelCode)
            id = HistoryDescriptorId(channel.id)
            if code = expected or (expectedId <> invalid and id = expectedId)
                matches++
                if code <> expected or (expectedId <> invalid and id <> expectedId) then return invalid
                if not CatalogRowLocalScopeAllowed(channel) or not HasVodSeasonRestrictionShape(channel) or IsLocked(channel) then return invalid
                if row.contentId <> invalid and HistoryDescriptorId(channel.contentId) <> HistoryDescriptorId(row.contentId) then return invalid
                selected = channel
            end if
        end if
    end for
    if matches <> 1 or selected = invalid then return invalid
    return HistoryArtworkSafeUri(selected)
end function

function HomeOverviewLiveArtwork(row as Object) as Object
    ' Sólo una copia visual de una caché pública vigente; nunca actualizar
    ' el historial, los favoritos ni las tarjetas que poseen la navegación.
    if row._historyKind <> "live" or row._historyLiveConfirmed <> true then return row
    scope = CurrentWatchScope()
    context = CurrentPortalCatalogContext()
    if not IsWatchScope(scope) or context = invalid or row._historyScope <> scope then return row
    if not CatalogRowLocalScopeAllowed(row) or not HasVodSeasonRestrictionShape(row) or IsLocked(row) then return row
    if HistoryDescriptorId(row.channelCode) = invalid or ImageUrlsForItem(row).Count() > 0 then return row
    column = LiveFavoriteColumn(row._historyColumnId)
    if column = invalid or m.catCache = invalid or m.itemCache = invalid then return row
    if m.historyArtworkOwner <> invalid then return row
    now = HistoryArtworkNow()
    if not HistoryArtworkColumnAllowed(column,now) then return row
    channels = ReadLiveCatalogCacheEntry(m.itemCache,"vivo:"+SafeStr(column),"items",now)
    if Type(channels) <> "roArray" then return row
    url = HistoryArtworkCandidate(row,channels,scope)
    if url = invalid then return row
    if not VodCacheArtwork(url) or CurrentWatchScope() <> scope or CurrentPortalCatalogContext() <> context then return row
    visual = ParseJson(FormatJson(row))
    visual.posterUrl = url
    return visual
end function

function HistoryArtworkSafeUri(selected as Object) as Dynamic
    for each url in ImageUrlsForItem(selected)
        if Len(url) <= 2048
            ' La query se conserva intacta en memoria; sólo validamos su ruta
            ' como imagen, sin convertirla en una URL persistible.
            base = url
            query = Instr(1,url,"?")
            if query > 0 then base = Left(url,query-1)
            if base <> "" and VodCacheArtwork(base)
                safe = true
                for each bad in ["@","#"," ","\"]
                    if Instr(1,url,bad) > 0 then safe = false
                end for
                for index = 1 to Len(url)
                    code = Asc(Mid(url,index,1))
                    if code < 32 or code = 127 then safe = false : exit for
                end for
                if safe and IsSafeArtworkHost(UrlHost(base)) then return url
            end if
        end if
    end for
    return invalid
end function

function HistoryVodArtworkRowMissing(row as Dynamic, scope as String) as Boolean
    if Type(row) <> "roAssociativeArray" then return false
    if row._historyKind <> "vod" or row._historyScope <> scope or not CatalogRowLocalScopeAllowed(row) then return false
    if not HasVodSeasonRestrictionShape(row) or IsLocked(row) then return false
    contentId = HistoryDescriptorId(row.contentId)
    if contentId = invalid or ImageUrlsForItem(row).Count() <> 0 then return false
    if row.type <> invalid
        evidence = HistoryDescriptorId(row.type)
        if evidence <> "0" and evidence <> "1" then return false
    end if
    if row._historySeriesMode = true and HistoryDescriptorId(row._historySeriesContentId) = invalid then return false
    count = 0
    for each other in m.rawItems
        if Type(other) = "roAssociativeArray" and other._historyScope = scope and other._historyKind = "vod"
            if HistoryDescriptorId(other.contentId) = contentId
                ' El registro conserva cada episodio por título y padre. Sólo
                ' separar IDs repetidos si ambos padres son inequívocos;
                ' una película o un padre ausente siguen siendo ambiguos.
                distinctEpisode = false
                if row._historySeriesMode = true and other._historySeriesMode = true
                    parent = HistoryDescriptorId(row._historySeriesContentId)
                    otherParent = HistoryDescriptorId(other._historySeriesContentId)
                    distinctEpisode = parent <> invalid and otherParent <> invalid and parent <> otherParent
                end if
                if not distinctEpisode then count++
            end if
        end if
    end for
    return count = 1
end function

function HistoryArtworkRows() as Object
    ' Coincide con la ventana de diez filas entregada por HistoryItems.
    ' El propietario visita cada destino una vez y nunca amplía esta ventana.
    rows = []
    if Type(m.rawItems) <> "roArray" then return rows
    for each row in m.rawItems
        rows.Push(row)
        if rows.Count() >= 10 then exit for
    end for
    return rows
end function

function HistoryArtworkVodTargets(scope as String) as Object
    targets = []
    for each row in HistoryArtworkRows()
        if HistoryVodArtworkRowMissing(row,scope)
            typeEvidence = HistoryDescriptorId(row.type)
            itemType = typeEvidence
            if itemType = invalid then itemType = "1"
            targets.Push({contentId:HistoryDescriptorId(row.contentId),itemType:itemType,typeEvidence:typeEvidence,parent:HistoryDescriptorId(row._historySeriesContentId),episode:row._historySeriesMode=true})
        end if
    end for
    return targets
end function

function HistoryVodArtworkCandidate(row as Object, data as Dynamic, target as Object, scope as String) as Dynamic
    if CurrentWatchScope() <> scope or Type(data) <> "roAssociativeArray" then return invalid
    identityVerified = false
    parentVerified = false
    outerArtwork = invalid
    if Type(data.assetData) = "roAssociativeArray"
        if data.contentId <> invalid
            if HistoryDescriptorId(data.contentId) <> target.contentId then return invalid
            identityVerified = true
        end if
        if data.type <> invalid and HistoryDescriptorId(data.type) <> target.itemType then return invalid
        if not CatalogRowLocalScopeAllowed(data) or not HasVodSeasonRestrictionShape(data) or IsLocked(data) then return invalid
        for each field in ["seasonId","seriesContentId"]
            if data[field] <> invalid
                outerParent = HistoryDescriptorId(data[field])
                if outerParent = invalid then return invalid
                if target.episode
                    if outerParent <> target.parent then return invalid
                    parentVerified = true
                end if
                if data.assetData[field] <> invalid and HistoryDescriptorId(data.assetData[field]) <> outerParent then return invalid
            end if
        end for
        ' El arte del sobre sólo pertenece al título si el propio sobre
        ' acredita su identidad y, para episodios, su padre exacto.
        if identityVerified and (not target.episode or parentVerified)
            outerArtwork = HistoryArtworkSafeUri(data)
        end if
        data = data.assetData
    else if data.assetData <> invalid
        return invalid
    end if
    if data.contentId <> invalid
        if HistoryDescriptorId(data.contentId) <> target.contentId then return invalid
        identityVerified = true
    end if
    if not identityVerified then return invalid
    if data.type <> invalid and HistoryDescriptorId(data.type) <> target.itemType then return invalid
    if not CatalogRowLocalScopeAllowed(data) or not HasVodSeasonRestrictionShape(data) or IsLocked(data) then return invalid
    if HistoryDescriptorId(row.contentId) <> target.contentId or (row._historySeriesMode=true) <> target.episode then return invalid
    ' La evidencia explícita no se sustituye por el tipo de respaldo.
    typeEvidence = HistoryDescriptorId(row.type)
    if typeEvidence <> target.typeEvidence then return invalid
    itemType = typeEvidence
    if itemType = invalid then itemType = "1"
    if itemType <> target.itemType then return invalid
    if target.episode
        if HistoryDescriptorId(row._historySeriesContentId) <> target.parent then return invalid
        for each field in ["seasonId","seriesContentId"]
            if data[field] <> invalid
                if HistoryDescriptorId(data[field]) <> target.parent then return invalid
                parentVerified = true
            end if
        end for
        if not parentVerified then return invalid
    end if
    artwork = HistoryArtworkSafeUri(data)
    if artwork <> invalid then return artwork
    return outerArtwork
end function

function HistoryArtworkViewCurrent(owner as Object) as Boolean
    if owner = invalid or m.top.visible <> true or m.historyArtworkOwner = invalid then return false
    if owner.generation <> m.historyArtworkOwner.generation then return false
    if m.NAV[m.navIdx].id <> "history" or m.vodDetailMode <> "" then return false
    if m.player <> invalid and m.player.visible then return false
    now = HistoryArtworkNow()
    return owner.scope = CurrentWatchScope() and owner.context = CurrentPortalCatalogContext() and now >= owner.started and now < owner.deadline
end function

sub RetireHistoryArtwork()
    owner = m.historyArtworkOwner
    m.historyArtworkOwner = invalid
    if owner = invalid then return
    if owner.task <> invalid
        owner.task.UnobserveField("rawResp")
        owner.task.UnobserveField("error")
        owner.task.control = "STOP"
    end if
    if owner.timer <> invalid
        owner.timer.UnobserveField("fire")
        owner.timer.control = "stop"
    end if
    changed = false
    for each item in owner.hydrated
        if item.row.posterUrl = item.uri
            item.row.Delete("posterUrl")
            changed = true
        end if
    end for
    if changed
        m.tileGridSignature = ""
        if m.gridArtworkOwners <> invalid then RetireGridPosterArtwork()
        if m.NAV[m.navIdx].id = "history"
            if m.gridArea <> invalid then m.gridArea.RemoveChildren(m.gridArea.GetChildren(-1,0))
            if owner.scope = CurrentWatchScope() and m.vodDetailMode = "" and (m.player = invalid or not m.player.visible) then RenderGrid()
        end if
    end if
end sub

sub OnHistoryArtworkDeadline(event as Object)
    owner = m.historyArtworkOwner
    sender = event.GetRoSGNode()
    if owner = invalid or owner.timer = invalid or sender = invalid then return
    if owner.timer.IsSameNode(sender) then RetireHistoryArtwork()
end sub

function HistoryArtworkReturnContext() as Dynamic
    if m.NAV = invalid or m.navIdx < 0 or m.navIdx >= m.NAV.Count() then return invalid
    if m.NAV[m.navIdx].id <> "history" or m.historyScopeNeedsReload = true then return invalid
    if m.historyRenderScope <> CurrentWatchScope() then return invalid
    if m.vodDetailMode = "" and m.vodRetainedDetail = invalid and (m.player = invalid or not m.player.visible) then return invalid
    return {scope:m.historyRenderScope,context:CurrentPortalCatalogContext()}
end function

sub ResumeReturnedHistoryArtwork(origin as Object)
    if origin.scope <> CurrentWatchScope() or origin.context <> CurrentPortalCatalogContext() then return
    if m.content = invalid or m.content.visible <> true or m.vodRetainedDetail <> invalid then return
    if m.vodErrorActive = true then return
    ResumeHistoryArtwork()
end sub

sub ResumeHistoryArtwork()
    if m.top.visible <> true or m.NAV = invalid then return
    if m.navIdx < 0 or m.navIdx >= m.NAV.Count() then return
    if m.NAV[m.navIdx].id <> "history" or m.historyScopeNeedsReload = true then return
    if m.historyRenderScope <> CurrentWatchScope() or m.vodDetailMode <> "" then return
    if m.player <> invalid and m.player.visible then return
    if m.historyArtworkOwner <> invalid then return
    StartHistoryArtworkHydration()
end sub

sub StartHistoryArtworkHydration()
    RetireHistoryArtwork()
    scope = CurrentWatchScope()
    context = CurrentPortalCatalogContext()
    if not IsWatchScope(scope) or context = invalid then return
    if m.top.visible <> true or m.NAV = invalid or m.navIdx < 0 or m.navIdx >= m.NAV.Count() then return
    if m.NAV[m.navIdx].id <> "history" or m.vodDetailMode <> "" then return
    if m.player <> invalid and m.player.visible then return
    now = HistoryArtworkNow()
    categories = invalid
    if m.catCache <> invalid then categories = ReadLiveCatalogCacheEntry(m.catCache,"vivo","categories",now)
    columns = []
    vodTargets = HistoryArtworkVodTargets(scope)
    loadCategories = false
    if categories <> invalid
        columns = HistoryArtworkEligibleColumns(scope,now)
        if columns.Count() = 0 and vodTargets.Count() = 0 then return
        stamp = m.liveCatalogCacheStamps["categories:vivo"]
        if columns.Count() > 0 and stamp <> invalid
            deadline = stamp.at + 120
        else
            columns = []
            deadline = now + 120
        end if
    else
        ' La columna raíz proviene de la configuración de navegación vigente.
        ' Sin una fila local válida no iniciar una solicitud de catálogo.
        rootColumn = invalid
        for each nav in m.NAV
            if nav.id = "vivo" then rootColumn = LiveFavoriteColumn(nav.rootCol)
        end for
        needed = false
        for each row in HistoryArtworkRows()
            if HistoryArtworkRowMissing(row,scope) then needed = true : exit for
        end for
        loadCategories = needed and rootColumn <> invalid
        if not loadCategories and vodTargets.Count() = 0 then return
        deadline = now + 120
    end if
    remaining = deadline - now
    if remaining <= 0 or remaining > 120 then return
    timer = CreateObject("roSGNode","Timer")
    if timer = invalid then return
    timer.duration = remaining
    timer.repeat = false
    if not timer.ObserveField("fire","OnHistoryArtworkDeadline")
        timer.UnobserveField("fire")
        timer.control = "stop"
        return
    end if
    if m.historyArtworkGeneration = invalid then m.historyArtworkGeneration = 0
    m.historyArtworkGeneration++
    m.historyArtworkOwner = {scope:scope,context:context,started:now,columns:columns,task:invalid,column:invalid,generation:m.historyArtworkGeneration,timer:timer,deadline:deadline,hydrated:[],categories:invalid,loadingCategories:loadCategories,vodTargets:vodTargets,vodTarget:invalid}
    timer.control = "start"
    if loadCategories
        owner = m.historyArtworkOwner
        task = Api_OpTask("columns",{columnId:rootColumn})
        if task <> invalid
            responseObserved = task.ObserveField("rawResp","OnHistoryArtworkResponse")
            errorObserved = task.ObserveField("error","OnHistoryArtworkError")
            if responseObserved and errorObserved and HistoryArtworkViewCurrent(owner)
                owner.task = task
                task.control = "RUN"
                return
            end if
            task.UnobserveField("rawResp")
            task.UnobserveField("error")
            task.control = "STOP"
        end if
        if HistoryArtworkViewCurrent(owner)
            owner.loadingCategories = false
            AdvanceHistoryArtwork()
        else if m.historyArtworkOwner <> invalid and m.historyArtworkOwner.generation = owner.generation
            RetireHistoryArtwork()
        end if
        return
    end if
    AdvanceHistoryArtwork()
end sub

function HistoryArtworkEligibleColumns(scope as String, now as Integer) as Object
    columns = []
    for each row in HistoryArtworkRows()
        if HistoryArtworkRowMissing(row,scope)
            column = LiveFavoriteColumn(row._historyColumnId)
            if HistoryArtworkColumnAllowed(column,now)
                duplicate = false
                for each known in columns
                    if known = column then duplicate = true
                end for
                if not duplicate then columns.Push(column)
            end if
        end if
    end for
    return columns
end function

function HistoryArtworkColumnNeeded(column as Integer, scope as String) as Boolean
    for each row in HistoryArtworkRows()
        if HistoryArtworkRowMissing(row,scope) and LiveFavoriteColumn(row._historyColumnId) = column then return true
    end for
    return false
end function

function HistoryArtworkVodTargetCurrent(target as Object, scope as String) as Boolean
    for each row in HistoryArtworkRows()
        if HistoryVodArtworkRowMissing(row,scope)
            if HistoryDescriptorId(row.contentId) = target.contentId and HistoryDescriptorId(row.type) = target.typeEvidence and (row._historySeriesMode=true) = target.episode
                if not target.episode or HistoryDescriptorId(row._historySeriesContentId) = target.parent then return true
            end if
        end if
    end for
    return false
end function

sub AdvanceHistoryArtwork()
    owner = m.historyArtworkOwner
    if owner = invalid then return
    if not HistoryArtworkViewCurrent(owner)
        RetireHistoryArtwork()
        return
    end if
    while owner.columns.Count() > 0
        if not HistoryArtworkViewCurrent(owner)
            if m.historyArtworkOwner <> invalid and m.historyArtworkOwner.generation = owner.generation then RetireHistoryArtwork()
            return
        end if
        column = owner.columns.Shift()
        if HistoryArtworkColumnAllowed(column,HistoryArtworkNow()) and HistoryArtworkColumnNeeded(column,owner.scope)
            task = Api_OpTask("channels",{columnId:column})
            if task <> invalid
                responseObserved = task.ObserveField("rawResp","OnHistoryArtworkResponse")
                errorObserved = task.ObserveField("error","OnHistoryArtworkError")
                if responseObserved and errorObserved and HistoryArtworkViewCurrent(owner)
                    owner.task = task
                    owner.column = column
                    owner.vodTarget = invalid
                    task.control = "RUN"
                    return
                end if
                task.UnobserveField("rawResp")
                task.UnobserveField("error")
                task.control = "STOP"
            end if
        end if
    end while
    while owner.vodTargets.Count() > 0
        if not HistoryArtworkViewCurrent(owner)
            if m.historyArtworkOwner <> invalid and m.historyArtworkOwner.generation = owner.generation then RetireHistoryArtwork()
            return
        end if
        target = owner.vodTargets.Shift()
        task = invalid
        if HistoryArtworkVodTargetCurrent(target,owner.scope) then task = Api_OpTask("itemData",{contentId:target.contentId,itemType:target.itemType})
        if task <> invalid
            responseObserved = task.ObserveField("rawResp","OnHistoryArtworkResponse")
            errorObserved = task.ObserveField("error","OnHistoryArtworkError")
            if responseObserved and errorObserved and HistoryArtworkViewCurrent(owner)
                owner.task = task
                owner.vodTarget = target
                owner.column = invalid
                task.control = "RUN"
                return
            end if
            task.UnobserveField("rawResp")
            task.UnobserveField("error")
            task.control = "STOP"
        end if
    end while
    if owner.hydrated.Count() = 0 then RetireHistoryArtwork()
end sub

function TakeHistoryArtworkTask(event as Object) as Dynamic
    owner = m.historyArtworkOwner
    if owner = invalid or owner.task = invalid then return invalid
    sender = event.GetRoSGNode()
    if sender = invalid or not owner.task.IsSameNode(sender) then return invalid
    if not HistoryArtworkViewCurrent(owner)
        RetireHistoryArtwork()
        return invalid
    end if
    owner.task = invalid
    sender.UnobserveField("rawResp")
    sender.UnobserveField("error")
    return owner
end function

sub OnHistoryArtworkResponse(event as Object)
    owner = TakeHistoryArtworkTask(event)
    if owner = invalid then return
    if owner.loadingCategories = true
        data = Api_ParseOp(event.GetData())
        if not HistoryArtworkViewCurrent(owner)
            if m.historyArtworkOwner <> invalid and m.historyArtworkOwner.generation = owner.generation then RetireHistoryArtwork()
            return
        end if
        rows = HistoryArtworkStrictRows(data,["childColumnList","list"])
        if rows <> invalid
            if Len(FormatJson(rows)) > 131072 then rows = invalid
        end if
        if rows = invalid
            owner.loadingCategories = false
            AdvanceHistoryArtwork()
            return
        end if
        owner.loadingCategories = false
        owner.categories = rows
        owner.columns = HistoryArtworkEligibleColumns(owner.scope,HistoryArtworkNow())
        AdvanceHistoryArtwork()
        return
    end if
    if owner.vodTarget <> invalid
        target = owner.vodTarget
        data = Api_ParseOp(event.GetData())
        if not HistoryArtworkViewCurrent(owner)
            if m.historyArtworkOwner <> invalid and m.historyArtworkOwner.generation = owner.generation then RetireHistoryArtwork()
            return
        end if
        for each row in HistoryArtworkRows()
            if HistoryVodArtworkRowMissing(row,owner.scope)
                url = HistoryVodArtworkCandidate(row,data,target,owner.scope)
                if url <> invalid
                    row.posterUrl = url
                    owner.hydrated.Push({row:row,uri:url})
                    m.tileGridSignature = ""
                    RenderGrid()
                    exit for
                end if
            end if
        end for
        if HistoryArtworkViewCurrent(owner)
            AdvanceHistoryArtwork()
        else if m.historyArtworkOwner <> invalid and m.historyArtworkOwner.generation = owner.generation
            RetireHistoryArtwork()
        end if
        return
    end if
    if HistoryArtworkColumnAllowed(owner.column,HistoryArtworkNow())
        data = Api_ParseOp(event.GetData())
        if not HistoryArtworkViewCurrent(owner)
            if m.historyArtworkOwner <> invalid and m.historyArtworkOwner.generation = owner.generation then RetireHistoryArtwork()
            return
        end if
        rows = HistoryArtworkResponseRows(data)
        if rows <> invalid and HistoryArtworkColumnAllowed(owner.column,HistoryArtworkNow())
            changed = false
            for each row in HistoryArtworkRows()
                if HistoryArtworkRowMissing(row,owner.scope) and LiveFavoriteColumn(row._historyColumnId) = owner.column
                    url = HistoryArtworkCandidate(row,rows,owner.scope)
                    if url <> invalid
                        ' Sólo la colección visual, nunca HistoryAdd ni registry.
                        row.posterUrl = url
                        owner.hydrated.Push({row:row,uri:url})
                        changed = true
                    end if
                end if
            end for
            if changed and HistoryArtworkViewCurrent(owner)
                m.tileGridSignature = ""
                RenderGrid()
            end if
        end if
    end if
    if HistoryArtworkViewCurrent(owner)
        AdvanceHistoryArtwork()
    else if m.historyArtworkOwner <> invalid and m.historyArtworkOwner.generation = owner.generation
        RetireHistoryArtwork()
    end if
end sub

sub OnHistoryArtworkError(event as Object)
    owner = TakeHistoryArtworkTask(event)
    if owner <> invalid and HistoryArtworkViewCurrent(owner)
        owner.loadingCategories = false
        AdvanceHistoryArtwork()
    end if
end sub

function HistoryArtworkResponseRows(data as Dynamic) as Dynamic
    return HistoryArtworkStrictRows(data,["channelList","liveList","list"])
end function

function HistoryArtworkStrictRows(data as Dynamic, fields as Object) as Dynamic
    ' No elegir entre aliases contradictorios ni descartar una fila ajena
    ' antes de verificar unicidad. Una respuesta parcial no acredita logos.
    if Type(data) <> "roAssociativeArray" then return invalid
    if not CatalogRowLocalScopeAllowed(data) or not HasVodSeasonRestrictionShape(data) or IsLocked(data) then return invalid
    rows = invalid
    for each field in fields
        if data.DoesExist(field)
            candidate = data[field]
            if Type(candidate) <> "roArray" or candidate.Count() > 512 then return invalid
            if candidate.Count() > 0
                if rows <> invalid then return invalid
                for each channel in candidate
                    if Type(channel) <> "roAssociativeArray" or not CatalogRowLocalScopeAllowed(channel) then return invalid
                end for
                rows = candidate
            end if
        end if
    end for
    return rows
end function
