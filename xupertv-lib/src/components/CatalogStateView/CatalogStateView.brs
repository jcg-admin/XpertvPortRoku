sub PresentCatalogState(model as Object)
    if m.liveLoadingIndicator <> invalid
        m.liveLoadingIndicator.control = "stop"
        m.liveLoadingIndicator = invalid
    end if
    m.top.RemoveChildren(m.top.GetChildren(-1, 0))
    m.viewportWidth = model.viewportWidth
    m.viewportHeight = model.viewportHeight
    if m.viewportWidth = invalid then m.viewportWidth = 1540
    if m.viewportHeight = invalid then m.viewportHeight = 790
    if model.state = "loading"
        if model.isLive = true
            MakeLiveCatalogLoadingState()
        else
            MakeCatalogLoadingState(model)
        end if
    else if model.state = "empty"
        MakeCatalogEmptyState(model)
    else if model.state = "error"
        MakeCatalogErrorState(model)
    end if
end sub

sub MakeLiveCatalogLoadingState()
    ' El rectángulo coincide con la huella del video de la vista previa Live.
    panel = m.top.CreateChild("Group")
    panel.translation = [40, 146]
    background = panel.CreateChild("Rectangle")
    background.width = 1044
    background.height = 588
    background.color = "0x00000000"
    row = panel.CreateChild("LayoutGroup")
    row.layoutDirection = "horiz"
    row.horizAlignment = "center"
    row.vertAlignment = "center"
    row.itemSpacings = [20]
    row.translation = [background.width / 2, background.height / 2]
    m.liveLoadingIndicator = row.CreateChild("LoadingIndicator")
    m.liveLoadingIndicator.spinnerSize = 48
    m.liveLoadingIndicator.control = "start"
    label = row.CreateChild("Label")
    label.text = "Cargando canales…"
    label.width = 330
    label.height = 56
    label.vertAlign = "center"
    label.color = THEME_TEXT()
    label.font = ThemeFont(19, true)
end sub

sub MakeCatalogLoadingState(model as Object)
    tileH = model.tileHeight
    tileWidth = TILE_W()
    maxTileWidth = Int((m.viewportWidth - (GRID_COLS() - 1) * GRID_GAP()) / GRID_COLS())
    if tileWidth > maxTileWidth then tileWidth = maxTileWidth
    tileHeight = tileH + TILE_LABEL_H()
    if model.visibleRows <= 0 then return
    maxTileHeight = Int((m.viewportHeight - (model.visibleRows - 1) * GRID_GAP()) / model.visibleRows)
    if tileHeight > maxTileHeight then tileHeight = maxTileHeight
    stepX = tileWidth + GRID_GAP()
    stepY = tileHeight + GRID_GAP()
    for row = 0 to model.visibleRows - 1
        for col = 0 to GRID_COLS() - 1
            sk = m.top.CreateChild("Rectangle")
            sk.width  = tileWidth
            sk.height = tileHeight
            sk.translation = [col * stepX, row * stepY]
            sk.color = "0x101F38FF"
        end for
    end for
    row = m.top.CreateChild("LayoutGroup")
    row.layoutDirection = "horiz"
    row.horizAlignment = "center"
    row.vertAlignment = "center"
    row.itemSpacings = [20]
    row.translation = [m.viewportWidth / 2, m.viewportHeight / 2]
    m.liveLoadingIndicator = row.CreateChild("LoadingIndicator")
    m.liveLoadingIndicator.spinnerSize = 48
    m.liveLoadingIndicator.control = "start"
    lbl = row.CreateChild("Label")
    lbl.text = "Cargando..."
    lbl.font = ThemeFont(19, true)
    lbl.color = THEME_TEXT()
    lbl.width = 240
    lbl.height = 56
    lbl.vertAlign = "center"
end sub

sub MakeCatalogEmptyState(model as Object)
    isFavEmpty = model.isFavorites
    g = m.top.CreateChild("Group")
    g.translation = [0, Int((m.viewportHeight - 260) / 2)]
    badge = g.CreateChild("Rectangle")
    badge.width = 92
    badge.height = 92
    badge.translation = [Int((m.viewportWidth - 92) / 2), 0]
    badge.color = THEME_SURFACE()
    if isFavEmpty
        starEmpty = g.CreateChild("Poster")
        starEmpty.uri = "pkg:/images/ui/star_gold.png"
        starEmpty.width = 48
        starEmpty.height = 48
        starEmpty.translation = [Int((m.viewportWidth - 48) / 2), 22]
        starEmpty.loadDisplayMode = "scaleToFit"
    else
        icon = g.CreateChild("Label")
        icon.text = "—"
        icon.font = ThemeFont(38, true)
        icon.color = THEME_ACCENT_LT()
        icon.translation = [Int((m.viewportWidth - 92) / 2), 0]
        icon.width = 92
        icon.height = 92
        icon.horizAlign = "center"
        icon.vertAlign  = "center"
    end if
    title = g.CreateChild("Label")
    title.font = ThemeFont(30, true)
    title.color = THEME_TEXT()
    title.translation = [0, 116]
    title.width = m.viewportWidth
    title.horizAlign = "center"
    if isFavEmpty
        title.text = "Tu lista de Favoritos está vacía"
    else if model.searchTypeFiltered = true
        title.text = "Sin coincidencias con el tipo actual"
    else if model.searchCodecFiltered = true
        title.text = "Sin coincidencias con el filtro de códec"
    else if model.isFilteredEmpty = true
        title.text = "Sin coincidencias con el filtro actual"
    else if model.searchPrompt = true
        title.text = "Busca tus películas y series"
    else if model.isSearch = true
        title.text = "Sin resultados de búsqueda"
    else
        title.text = Tern(model.isHistory, "Aún no has reproducido contenido", "Sin contenido por aquí")
    end if
    sub_ = g.CreateChild("Label")
    sub_.font = ThemeFont(18, false)
    sub_.color = THEME_MUTED()
    sub_.translation = [Int((m.viewportWidth - 920) / 2), 166]
    sub_.width = 920
    sub_.horizAlign = "center"
    sub_.wrap = true
    if isFavEmpty
        sub_.text = "En TV en vivo, mueve con la flecha Derecha hacia la estrella de cualquier canal (o al botón Agregar favorito debajo del video) y presiona OK."
    else if model.searchTypeFiltered = true
        sub_.text = "Presiona Arriba para cambiar el tipo de resultado."
    else if model.searchCodecFiltered = true
        sub_.text = "Presiona OK para cambiar el filtro global de códec a Todas."
    else if model.isFilteredEmpty = true
        sub_.text = "Cambia el filtro de códec para ver los títulos disponibles."
    else if model.searchPrompt = true
        sub_.text = "Selecciona Buscar títulos y escribe tu consulta."
    else if model.isSearch = true
        sub_.text = "Edita la consulta desde Buscar cuando no haya más resultados."
    else
        sub_.text = Tern(model.isHistory, "Lo que veas en XuperTV aparecerá aquí para retomarlo rápidamente.", "No encontramos contenido en esta categoría. Prueba con otra.")
    end if
end sub

sub MakeCatalogErrorState(model as Object)
    g = m.top.CreateChild("Group")
    g.translation = [0, Int((m.viewportHeight - 388) / 2)]
    badge = g.CreateChild("Rectangle")
    badge.width = 84
    badge.height = 84
    badge.translation = [Int((m.viewportWidth - 84) / 2), 0]
    badge.color = THEME_ERR_BG()
    icon = g.CreateChild("Label")
    icon.text = "!"
    icon.font = ThemeFont(46, true)
    icon.color = THEME_ERR_ICON()
    icon.translation = [Int((m.viewportWidth - 84) / 2), 0]
    icon.width = 84
    icon.height = 84
    icon.horizAlign = "center"
    icon.vertAlign  = "center"
    title = g.CreateChild("Label")
    title.text = Tern(model.isLive, "No pudimos cargar esta sección", "No pudimos cargar el contenido")
    title.font = ThemeFont(30, true)
    title.color = THEME_TEXT()
    title.translation = [0, 110]
    title.width = m.viewportWidth
    title.horizAlign = "center"
    sub_ = g.CreateChild("Label")
    sub_.text = "Revisa la red o vuelve a intentar. Debajo está el detalle técnico para diagnosticarlo."
    sub_.font = ThemeFont(18, false)
    sub_.color = THEME_MUTED()
    sub_.translation = [Int((m.viewportWidth - 820) / 2), 158]
    sub_.width = 820
    sub_.horizAlign = "center"
    sub_.wrap = true
    detailBg = g.CreateChild("Rectangle")
    detailBg.width = 1000
    detailBg.height = 96
    detailBg.translation = [Int((m.viewportWidth - 1000) / 2), 210]
    detailBg.color = "0x101F38FF"
    detail = g.CreateChild("Label")
    detail.text = model.errorDetail
    detail.font = ThemeFont(16, false)
    detail.color = "0xFF8B92FF"
    detail.translation = [Int((m.viewportWidth - 952) / 2), 224]
    detail.width = 952
    detail.height = 70
    detail.wrap = true
    detail.maxLines = 3
    btn = g.CreateChild("Rectangle")
    btn.width = 240
    btn.height = 54
    btn.translation = [Int((m.viewportWidth - 240) / 2), 334]
    btn.color = THEME_ACCENT()
    btnLbl = g.CreateChild("Label")
    btnLbl.text = "Reintentar  .  OK"
    btnLbl.font = ThemeFont(18, true)
    btnLbl.color = "0xFFFFFFFF"
    btnLbl.translation = [Int((m.viewportWidth - 240) / 2), 334]
    btnLbl.width = 240
    btnLbl.height = 54
    btnLbl.horizAlign = "center"
    btnLbl.vertAlign  = "center"
end sub
