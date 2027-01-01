' Inicio reutiliza proyecciones y contratos de las colecciones reales.
function HomeOverviewItemKey(kind as String, item as Dynamic) as String
    if Type(item) <> "roAssociativeArray" then return ""
    if kind = "continue" or kind = "recent"
        title = HomeHistoryVodContentId(item)
        parent = HomeHistoryVodParent(item)
        if title = "" or parent = invalid then return ""
        return FormatJson([kind,title,parent])
    else if kind = "favorite-movie" or kind = "favorite-series"
        if (kind = "favorite-movie" and VodFavoriteKind(item) <> "movie") or (kind = "favorite-series" and VodFavoriteKind(item) <> "series") then return ""
        key = VodFavoriteKey(item)
        if key <> "" then return FormatJson([kind,key])
    else if kind = "recent-live" and item._historyLiveConfirmed = true
        if item.channelCode <> invalid and item._historyColumnId <> invalid then return FormatJson([kind,item.channelCode,item.id,item._historyColumnId])
    end if
    return ""
end function

function HomeOverviewFilterAdmits(kind as String, item as Object) as Boolean
    if kind = "recent-live" then return true
    ' Es la preferencia de catálogo elegida por el usuario, no un dictamen
    ' de compatibilidad nativa. El reproductor conserva su propia decisión.
    if m.vodFilter = "hide_hevc" then return VodCodecForItem(item) <> "H.265/HEVC"
    if m.vodFilter = "only_h264" then return VodCodecForItem(item) = "H.264/AVC"
    return true
end function

function HomeOverviewProgress(item as Object, records as Object, scope as String) as Dynamic
    if item._homeContinueScope <> scope or not IsWatchScope(scope) then return invalid
    contentId = HomeHistoryVodContentId(item)
    seriesId = HomeHistoryVodParent(item)
    if contentId = "" or seriesId = invalid then return invalid
    selected = invalid
    for each record in records
        if IsWatchProgressRecord(record) and record.scope = scope and record.contentId = contentId and record.seriesId = seriesId
            if selected <> invalid then return invalid
            selected = record
        end if
    end for
    if selected = invalid then return invalid
    if selected.completed = true or selected.duration = invalid or selected.position <> item._homeWatchPosition then return invalid
    return {position:selected.position,duration:selected.duration}
end function

function BuildHomeOverviewRows() as Object
    scope = CurrentWatchScope()
    rows = []
    if not IsWatchScope(scope) then return rows
    history = HistoryItems()
    progress = []
    if history.Count() > 0 then progress = ReadVodWatchSnapshot()
    for each source in [
        {kind:"continue",label:"Continuar viendo",items:ProjectHomeContinueWatching(history,progress,scope,IsAvailableVodSeasonRow)}
        {kind:"recent",label:"Vistos recientemente",items:ProjectHomeRecentWatching(history,scope,IsAvailableVodSeasonRow)}
        {kind:"favorite-movie",label:"Películas favoritas",items:FavoriteVodRows("movie")}
        {kind:"favorite-series",label:"Series favoritas",items:FavoriteVodRows("series")}
        {kind:"recent-live",label:"Últimos canales",items:HomeRecentLiveRows(history)}
    ]
        counts = {}
        counts.SetModeCaseSensitive()
        for each item in source.items
            key = HomeOverviewItemKey(source.kind,item)
            if key <> ""
                if counts[key] = invalid then counts[key] = 0
                counts[key]++
            end if
        end for
        cards = []
        for each item in source.items
            key = HomeOverviewItemKey(source.kind,item)
            if key <> ""
                if counts[key] = 1 and SafeStr(item.name).Trim() <> "" and HomeOverviewFilterAdmits(source.kind,item)
                    card = {key:key,item:item}
                    if source.kind = "continue" then card.progress = HomeOverviewProgress(item,progress,scope)
                    cards.Push(card)
                end if
            end if
            if cards.Count() >= 10 then exit for
        end for
        if cards.Count() > 0 then rows.Push({scope:scope,kind:source.kind,label:source.label,cards:cards})
    end for
    if scope <> CurrentWatchScope() then return []
    return rows
end function

function HomeOverviewHeroOffer(owner as Dynamic) as Dynamic
    if owner = invalid or owner.scope <> CurrentWatchScope() then return invalid
    if owner.topRow <> 0 or owner.rows.Count() = 0 then return invalid
    row = owner.rows[0]
    if row.scope <> owner.scope or row.kind = "recent-live" or row.cards.Count() = 0 then return invalid
    card = row.cards[0]
    if HomeOverviewItemKey(row.kind,card.item) <> card.key or not HomeOverviewFilterAdmits(row.kind,card.item) then return invalid
    return card
end function

function HomeOverviewCategoryIndex(kind as String) as Integer
    for i = 0 to m.categories.Count() - 1
        if m.categories[i].homeShelf = kind then return i
    end for
    return -1
end function

function HomeOverviewCardIndex(row as Object, key as Dynamic) as Integer
    if key = invalid then return 0
    for i = 0 to row.cards.Count() - 1
        if row.cards[i].key = key then return i
    end for
    return 0
end function

function CopyHomeOverviewSelections(previous as Object) as Object
    selections = {}
    for each kind in previous
        selections[kind] = previous[kind]
    end for
    return selections
end function

function ProjectHomeOverviewFocus(owner as Dynamic, scope as Dynamic, rowIndex as Integer, cardIndex as Integer) as Dynamic
    if owner = invalid or not IsWatchScope(scope) or owner.scope <> scope then return invalid
    if rowIndex < 0 or rowIndex >= owner.rows.Count() then return invalid
    row = owner.rows[rowIndex]
    if row.scope <> scope or cardIndex < 0 or cardIndex >= row.cards.Count() then return invalid
    ' La transición devuelve un valor nuevo; la selección anterior no se
    ' modifica por alias ni se puede proyectar desde un contexto retirado.
    selections = CopyHomeOverviewSelections(owner.selections)
    selections[row.kind] = row.cards[cardIndex].key
    topRow = owner.topRow
    if rowIndex < topRow then topRow = rowIndex
    if rowIndex > topRow + 1 then topRow = rowIndex - 1
    nextOwner = {scope:scope,rows:owner.rows,rowIndex:rowIndex,cardIndex:cardIndex,topRow:topRow,selections:selections}
    items = []
    for each card in row.cards
        items.Push(card.item)
    end for
    return {owner:nextOwner,items:items,gridIndex:cardIndex}
end function

sub SetHomeOverviewFocus(rowIndex as Integer, cardIndex as Integer)
    transition = ProjectHomeOverviewFocus(m.homeOverview, CurrentWatchScope(), rowIndex, cardIndex)
    if transition = invalid then return
    m.homeOverview = transition.owner
    ' Adaptador único al contrato existente de navegación del catálogo.
    m.items = transition.items
    m.rawItems = m.items
    m.gridIdx = transition.gridIndex
    m.rowOffset = 0
end sub

sub LoadHomeOverviewShelf(rows = invalid as Dynamic, preferred = invalid as Dynamic)
    RetireCatalogItemTask()
    m.vodCacheActiveKey = invalid
    m.vodLoadingMore = false
    m.vodTotal = invalid
    m.vodPage = 0
    m.pendingVodPage = invalid
    scope = CurrentWatchScope()
    if rows = invalid then rows = BuildHomeOverviewRows()
    if not IsWatchScope(scope) or CurrentWatchScope() <> scope then rows = []
    for each row in rows
        if row.scope <> scope
            rows = []
            exit for
        end if
    end for
    previous = m.homeOverview
    selections = {}
    selectedKind = ""
    previousRow = 0
    if previous <> invalid and previous.scope = scope
        selections = CopyHomeOverviewSelections(previous.selections)
        previousRow = previous.rowIndex
        if previousRow >= 0 and previousRow < previous.rows.Count() then selectedKind = previous.rows[previousRow].kind
    end if
    if preferred <> invalid and preferred.scope = scope
        selectedKind = preferred.kind
        selections[preferred.kind] = preferred.key
    end if
    m.homeOverviewHeroFocused = false
    m.homeOverview = {scope:scope,rows:rows,rowIndex:0,cardIndex:0,topRow:0,selections:selections}
    m.items = [] : m.rawItems = []
    m.gridIdx = 0 : m.rowOffset = 0
    m.gridState = Tern(rows.Count() > 0,"ready","empty")
    if rows.Count() > 0
        chosen = previousRow
        if chosen >= rows.Count() then chosen = rows.Count()-1
        for i = 0 to rows.Count()-1
            if rows[i].kind = selectedKind then chosen = i : exit for
        end for
        SetHomeOverviewFocus(chosen,HomeOverviewCardIndex(rows[chosen],selections[rows[chosen].kind]))
        if preferred <> invalid and preferred.hero = true and chosen = 0
            offer = HomeOverviewHeroOffer(m.homeOverview)
            if offer <> invalid and offer.key = preferred.key then m.homeOverviewHeroFocused = true
        end if
    else if m.region = "grid"
        ' Sin tarjetas, devolver el foco a la categoría y conservar la vista local.
        m.region = "cats"
    end if
    m.tileGridSignature = ""
    RenderHeader() : RenderCategories() : RenderGrid()
    MaybeEnterPending()
end sub

sub MoveHomeOverview(direction as String)
    owner = m.homeOverview
    if owner = invalid or owner.scope <> CurrentWatchScope() then LoadHomeOverviewShelf() : return
    if m.homeOverviewHeroFocused = true
        if direction = "down" or direction = "up"
            m.homeOverviewHeroFocused = false
            if direction = "up" then m.region = "cats" : RenderCategories()
            RenderGrid()
        end if
        return
    end if
    rowIndex = owner.rowIndex
    cardIndex = owner.cardIndex
    if rowIndex < 0 or rowIndex >= owner.rows.Count() then return
    if direction = "up"
        if rowIndex > 0
            rowIndex--
        else
            if HomeOverviewHeroOffer(owner) <> invalid
                m.homeOverviewHeroFocused = true
                RenderGrid()
                return
            end if
            m.region = "cats"
            RenderCategories() : RenderGrid()
            return
        end if
    else if direction = "down" and rowIndex+1 < owner.rows.Count()
        rowIndex++
    else if direction = "left" and cardIndex > 0
        cardIndex--
    else if direction = "right" and cardIndex+1 < owner.rows[rowIndex].cards.Count()
        cardIndex++
    end if
    if rowIndex <> owner.rowIndex then cardIndex = HomeOverviewCardIndex(owner.rows[rowIndex],owner.selections[owner.rows[rowIndex].kind])
    SetHomeOverviewFocus(rowIndex,cardIndex)
    RenderGrid()
end sub

function HomeOverviewHeroArtwork(item as Object, scope as String) as Object
    ' Reutilizar sólo una ficha ya admitida; no iniciar transporte ni
    ' confundir la identidad de un episodio con la de otra temporada.
    if not IsWatchScope(scope) or scope <> CurrentWatchScope() then return item
    context = CurrentPortalCatalogContext()
    if context = invalid or m.vodMetadataScope <> scope or m.vodMetadataCache = invalid then return item
    kind = VodFavoriteKind(item)
    if kind = "" or item._historySeriesMode = true then return item
    contentId = HomeHistoryVodContentId(item)
    itemType = Tern(kind = "series","0","1")
    if kind = "movie" and (SafeStr(item.type) = "0" or SafeStr(item.type) = "1") then itemType = SafeStr(item.type)
    key = VodMetadataCacheKey("detail",item,contentId,itemType)
    if key = invalid then return item
    detail = ReadVodMetadataCache(key)
    if Type(detail) <> "roAssociativeArray" then return item
    if HomeHistoryVodContentId(detail) <> contentId or not IsAvailableVodSeasonRow(detail) then return item
    if scope <> CurrentWatchScope() or context <> CurrentPortalCatalogContext() then return item
    for each uri in ImageUrlsForItem(VodPanoramicSources(detail))
        if IsVodFavoriteArtwork(uri) and IsSafeArtworkHost(UrlHost(uri))
            return {name:item.name,posterUrl:uri}
        end if
    end for
    return item
end function

function HomeOverviewHeroHeight() as Integer
    ' Reservar 10 px arriba y abajo de una panorámica 16:9 de 368×207.
    return 227
end function

sub RenderHomeOverviewHero(group as Object, label as String, item as Object, cardStep as Integer, actionAvailable as Boolean)
    ' La acción superior reutiliza la tarjeta real de la primera fila.
    ' No iniciar transporte ni exponer un acceso falso para canales.
    surface = group.CreateChild("Rectangle")
    surface.width = (GRID_COLS()-1)*cardStep+TILE_W()
    surface.height = HomeOverviewHeroHeight()
    surface.color = THEME_SURFACE()
    artwork = group.CreateChild("Poster")
    artwork.id = "homeOverviewHeroArtwork"
    artwork.translation = [surface.width-378,10]
    SetupGridPoster(artwork,item,368,207,"scaleToFit")
    eyebrow = group.CreateChild("Label")
    eyebrow.text = label
    eyebrow.translation = [24,12] : eyebrow.width = surface.width-460 : eyebrow.height = 30
    eyebrow.font = ThemeFont(20,true) : eyebrow.color = THEME_ACCENT_LT()
    title = group.CreateChild("Label")
    title.id = "homeOverviewHeroTitle"
    title.text = SafeStr(item.name)
    title.translation = [24,45] : title.width = surface.width-460 : title.height = 92
    title.wrap = true : title.maxLines = 2
    title.font = ThemeFont(36,true) : title.color = THEME_TEXT()
    title.ellipsisText = "..."
    if actionAvailable
        actionBg = group.CreateChild("Rectangle")
        actionBg.translation = [24,150] : actionBg.width = 350 : actionBg.height = 52
        actionBg.color = THEME_SURFACE()
        m.homeOverviewHeroFrame = group.CreateChild("FocusFrame")
        m.homeOverviewHeroFrame.translation = actionBg.translation
        m.homeOverviewHeroFrame.frameWidth = 350 : m.homeOverviewHeroFrame.frameHeight = 52
        m.homeOverviewHeroFrame.visible = m.region = "grid" and m.homeOverviewHeroFocused = true
        action = group.CreateChild("Label")
        action.id = "homeOverviewHeroAction"
        action.text = "Ver información"
        action.translation = actionBg.translation : action.width = 350 : action.height = 52
        action.horizAlign = "center" : action.vertAlign = "center"
        action.font = ThemeFont(20,true) : action.color = THEME_TEXT()
    else
        hint = group.CreateChild("Label")
        hint.text = "Explora tus tarjetas"
        hint.translation = [24,150] : hint.width = surface.width-460 : hint.height = 30
        hint.font = ThemeFont(22,false) : hint.color = THEME_TEXT()
    end if
end sub

sub RenderHomeOverview()
    owner = m.homeOverview
    if owner = invalid or owner.scope <> CurrentWatchScope() then ClearGridArea() : return
    viewport = []
    for rowIndex = owner.topRow to owner.topRow+1
        if rowIndex >= owner.rows.Count() then exit for
        row = owner.rows[rowIndex]
        selected = HomeOverviewCardIndex(row,owner.selections[row.kind])
        first = selected - GRID_COLS() + 1
        if first < 0 then first = 0
        cards = []
        for idx = first to first + GRID_COLS()-1
            if idx >= row.cards.Count() then exit for
            cards.Push({index:idx,card:row.cards[idx],artworkItem:ParseJson(FormatJson(HomeOverviewLiveArtwork(row.cards[idx].item)))})
        end for
        viewport.Push({index:rowIndex,label:row.label,cards:cards})
    end for
    cardStep = TILE_W()+GRID_GAP()
    if m.railExtraContentWidth <> invalid then cardStep += Int(m.railExtraContentWidth/(GRID_COLS()-1))
    heroArtwork = invalid
    heroOffer = HomeOverviewHeroOffer(owner)
    if heroOffer <> invalid
        heroArtwork = HomeOverviewHeroArtwork(heroOffer.item,owner.scope)
    else
        m.homeOverviewHeroFocused = false
        if viewport.Count() > 0 and viewport[0].cards.Count() > 0 then heroArtwork = HomeOverviewHeroArtwork(viewport[0].cards[0].artworkItem,owner.scope)
    end if
    stamp = FormatJson([owner.scope,cardStep,viewport,FormatJson(heroArtwork),heroOffer<>invalid])
    if m.homeOverviewRenderStamp = stamp and m.homeOverviewRendered <> invalid
        for each visual in m.homeOverviewRendered
            visual.frame.visible = m.region = "grid" and m.homeOverviewHeroFocused <> true and visual.row = owner.rowIndex and visual.card = owner.cardIndex
        end for
        if m.homeOverviewHeroFrame <> invalid then m.homeOverviewHeroFrame.visible = m.region = "grid" and m.homeOverviewHeroFocused = true
        return
    end if
    ClearGridArea()
    m.homeOverviewHeroFrame = invalid
    m.homeOverviewRendered = []
    m.homeOverviewRenderStamp = stamp
    artHeight = CH_TILE_H()
    cardHeight = artHeight + TILE_LABEL_H()
    rowStep = cardHeight+66
    for each projected in viewport
        group = m.gridArea.CreateChild("Group")
        rowOrigin = (projected.index-owner.topRow)*rowStep
        group.translation = [0,rowOrigin]
        rowTop = HomeOverviewHeroHeight()+10
        if projected.index = owner.topRow and projected.cards.Count() > 0
            RenderHomeOverviewHero(group, projected.label, heroArtwork, cardStep,heroOffer<>invalid)
        else
            group.translation = [0,rowOrigin+rowTop]
            rowTop = 0
        end if
        heading = group.CreateChild("Label")
        heading.text = projected.label
        heading.font = ThemeFont(25,true)
        heading.color = THEME_TEXT()
        heading.width = 1200 : heading.height = 34
        heading.translation = [0,rowTop]
        column = 0
        for each entry in projected.cards
            item = entry.card.item
            tile = group.CreateChild("Group")
            tile.translation = [column*cardStep,rowTop+44]
            surface = tile.CreateChild("Rectangle")
            surface.width = TILE_W() : surface.height = cardHeight
            surface.color = THEME_SURFACE()
            artwork = tile.CreateChild("Poster")
            SetupGridPoster(artwork,entry.artworkItem,TILE_W(),artHeight,"scaleToFit")
            title = tile.CreateChild("Label")
            title.text = SafeStr(item.name)
            title.translation = [10,artHeight]
            title.width = TILE_W()-20 : title.height = TILE_LABEL_H()
            title.ellipsisText = "..." : title.vertAlign = "center"
            title.color = THEME_TEXT() : title.font = ThemeFont(18,true)
            if item._homeWatchPosition <> invalid and item._homeWatchPosition > 0
                title.height = 28
                elapsed = Int(item._homeWatchPosition/60).ToStr()+" min"
                if item._homeWatchPosition < 60 then elapsed = item._homeWatchPosition.ToStr()+" s"
                progress = tile.CreateChild("Label")
                progress.text = "Continuar · "+elapsed
                progress.translation = [10,artHeight+28] : progress.width = TILE_W()-20 : progress.height = 24
                progress.font = ThemeFont(15,false) : progress.color = THEME_ACCENT_LT()
                measurement = entry.card.progress
                if measurement <> invalid
                    track = tile.CreateChild("Rectangle")
                    track.id = "homeOverviewProgressTrack"
                    track.translation = [0,artHeight-6]
                    track.width = TILE_W() : track.height = 6
                    track.color = THEME_SURFACE()
                    fill = tile.CreateChild("Rectangle")
                    fill.id = "homeOverviewProgressFill"
                    fill.translation = [0,artHeight-6]
                    fill.width = Int(TILE_W()*CDbl(measurement.position)/CDbl(measurement.duration))
                    fill.height = 6
                    fill.color = THEME_ACCENT_LT()
                end if
            end if
            frame = tile.CreateChild("FocusFrame")
            frame.translation = [-4,-4]
            frame.frameWidth = TILE_W()+8 : frame.frameHeight = cardHeight+8
            frame.visible = m.region = "grid" and m.homeOverviewHeroFocused <> true and owner.rowIndex = projected.index and owner.cardIndex = entry.index
            m.homeOverviewRendered.Push({row:projected.index,card:entry.index,frame:frame})
            column++
        end for
    end for
end sub

function EnterHomeOverviewShelf(index as Integer, intent as String) as Integer
    owner = m.homeOverview
    scope = CurrentWatchScope()
    if owner = invalid or owner.scope <> scope or not IsWatchScope(scope) then LoadHomeOverviewShelf() : return -1
    if owner.rowIndex < 0 or owner.rowIndex >= owner.rows.Count() or index <> owner.cardIndex then return -1
    source = owner.rows[owner.rowIndex]
    key = owner.selections[source.kind]
    items = []
    if source.kind = "continue" then items = HomeContinueWatchingRows()
    if source.kind = "recent" then items = HomeRecentWatchingRows()
    if source.kind = "favorite-movie" then items = FavoriteVodRows("movie")
    if source.kind = "favorite-series" then items = FavoriteVodRows("series")
    if source.kind = "recent-live" then items = HomeRecentLiveRows()
    matches = 0
    for each item in items
        if HomeOverviewItemKey(source.kind,item) = key and HomeOverviewFilterAdmits(source.kind,item) then matches++
    end for
    shelf = HomeOverviewCategoryIndex(source.kind)
    if matches <> 1 or shelf < 0 or CurrentWatchScope() <> scope then LoadHomeOverviewShelf() : return -1
    m.homeOverviewReturn = {scope:scope,kind:source.kind,key:key,navIdx:m.navIdx,shelf:shelf,intent:intent,hero:m.homeOverviewHeroFocused=true}
    m.catIdx = shelf
    LoadItemsForCurrentCategory()
    target = -1
    for idx = 0 to m.items.Count()-1
        if HomeOverviewItemKey(source.kind,m.items[idx]) = key
            if target >= 0
                target = -1
                exit for
            end if
            target = idx
        end if
    end for
    if target < 0 or CurrentWatchScope() <> scope then RestoreHomeOverview() : return -1
    m.region = "grid"
    m.gridIdx = target
    return target
end function

sub OpenHomeOverviewItem(index as Integer)
    if m.homeOverviewHeroFocused = true
        offer = HomeOverviewHeroOffer(m.homeOverview)
        if offer = invalid then LoadHomeOverviewShelf() : return
        SetHomeOverviewFocus(0,0)
        index = 0
    end if
    target = EnterHomeOverviewShelf(index,"open")
    if target < 0 then return
    OpenItem(target)
    if m.vodDetailMode = "" and not m.player.visible then RestoreHomeOverview()
end sub

sub ShowHomeOverviewOptions()
    if m.homeOverviewHeroFocused = true then return
    if m.top.visible <> true or m.region <> "grid" or m.gridState <> "ready" then return
    if m.vodDetailMode <> "" or m.vodRetainedDetail <> invalid then return
    if m.player = invalid or m.player.visible then return
    scene = m.top.GetScene()
    if scene = invalid or scene.dialog <> invalid then return
    if EnterHomeOverviewShelf(m.gridIdx,"options") < 0 then return
    origin = m.homeOverviewReturn
    if origin = invalid then return
    if origin.kind = "continue"
        ShowHomeContinueOptions()
    else if origin.kind = "recent-live"
        item = m.items[m.gridIdx]
        if LiveFavoriteRestrictionAllowed(item)
            added = ToggleFavItem(item)
            if added = invalid
                ShowUiNotice("No se pudo guardar Favoritos")
            else
                ShowUiNotice(Tern(added,"Agregado a Favoritos","Quitado de Favoritos"))
            end if
        end if
    else
        ShowVodFavoriteOptions()
    end if
    RestoreHomeOverviewOptions()
end sub

sub RestoreHomeOverviewOptions()
    origin = m.homeOverviewReturn
    if origin = invalid or origin.intent <> "options" then return
    if m.homeContinueDialog <> invalid or m.vodFavoriteDialog <> invalid then return
    if origin.shelf <> m.catIdx or origin.navIdx <> m.navIdx then
        m.homeOverviewReturn = invalid
        return
    end if
    if origin.scope <> CurrentWatchScope()
        m.homeOverviewReturn = invalid
        overview = HomeOverviewCategoryIndex("overview")
        if overview >= 0 and m.NAV[m.navIdx].id = "home"
            m.homeOverview = invalid
            m.catIdx = overview
            m.region = "grid"
            LoadHomeOverviewShelf()
        end if
        return
    end if
    RestoreHomeOverview()
end sub

function RestoreHomeOverview() as Boolean
    origin = m.homeOverviewReturn
    if origin = invalid then return false
    if m.vodDetailMode <> "" or (m.player <> invalid and m.player.visible) then return false
    if origin.intent = "options" and (m.homeContinueDialog <> invalid or m.vodFavoriteDialog <> invalid) then return false
    m.homeOverviewReturn = invalid
    if origin.scope <> CurrentWatchScope() or origin.navIdx <> m.navIdx or m.NAV[m.navIdx].id <> "home" then return false
    overview = HomeOverviewCategoryIndex("overview")
    if overview < 0 then return false
    m.catIdx = overview
    m.region = "grid"
    LoadHomeOverviewShelf(invalid,origin)
    return true
end function
