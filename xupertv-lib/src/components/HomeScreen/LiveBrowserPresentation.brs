' Renderiza la proyección de HomeScreen sin cambiar selección ni sintonía.
sub RenderLiveBrowser(target as Object, view as Object)
    categoryStatus = view.categoryStatus
    activePreview = view.activePreview
    canExpandPreview = view.canExpandPreview
    canFavoritePreview = view.canFavoritePreview
    playingCode = view.playingCode
    previewTitle = view.previewTitle
    previewArtwork = view.previewArtwork
    isFav = view.isFavorite
    preview = target.CreateChild("Group")
    preview.translation = [40, 146]
    previewBorder = preview.CreateChild("Rectangle")
    previewBorder.width = 1052
    previewBorder.height = 804
    previewBorder.translation = [-4, -4]
    previewBorder.color = Tern(view.region = "preview", "0x39BBFFFF", "0xFFFFFF30")

    previewBg = preview.CreateChild("Rectangle")
    previewBg.width = 1044
    previewBg.height = 796
    previewBg.color = "0x101F38EE"

    frame = preview.CreateChild("Rectangle")
    frame.width = 1044
    frame.height = 588
    frame.color = "0x081321FF"

    art = preview.CreateChild("Poster")
    art.translation = [307, 149]
    SetupGridPoster(art, previewArtwork, 430, 290, "scaleToFit")

    if not activePreview
        idleLabel = preview.CreateChild("Label")
        idleLabel.text = "Vista previa sin sintonizar"
        idleLabel.translation = [28, 510]
        idleLabel.width = 988
        idleLabel.height = 44
        idleLabel.horizAlign = "center"
        idleLabel.color = THEME_MUTED()
        idleLabel.font = ThemeFont(16, true)
    end if

    shade = preview.CreateChild("Rectangle")
    shade.width = 1044
    shade.height = 208
    shade.translation = [0, 588]
    shade.color = "0x101F38F2"

    divider = preview.CreateChild("Rectangle")
    divider.width = 1044
    divider.height = 2
    divider.translation = [0, 588]
    divider.color = "0xFFFFFF2E"

    livePill = preview.CreateChild("Rectangle")
    livePill.width = 112
    livePill.height = 28
    livePill.translation = [28, 608]
    livePill.color = Tern(activePreview, THEME_LIVE(), "0x101F38FF")
    livePillLbl = preview.CreateChild("Label")
    livePillLbl.text = Tern(activePreview, "EN VIVO", "CANAL " + (view.gridIdx + 1).ToStr())
    livePillLbl.font = ThemeFont(12, true)
    livePillLbl.color = "0xFFFFFFFF"
    livePillLbl.translation = [28, 608]
    livePillLbl.width = 112
    livePillLbl.height = 28
    livePillLbl.horizAlign = "center"
    livePillLbl.vertAlign = "center"

    catTag = preview.CreateChild("Label")
    catTag.text = view.previewCategory
    catTag.font = ThemeFont(14, true)
    catTag.color = THEME_ACCENT_LT()
    catTag.translation = [152, 608]
    catTag.width = 660
    catTag.height = 28
    catTag.vertAlign = "center"

    if isFav
        favPillBg = preview.CreateChild("Rectangle")
        favPillBg.width = 190
        favPillBg.height = 28
        favPillBg.translation = [826, 608]
        favPillBg.color = "0x382B0FFF"
        favPillIc = preview.CreateChild("Poster")
        favPillIc.uri = "pkg:/images/ui/star_gold.png"
        favPillIc.width = 16 : favPillIc.height = 16
        favPillIc.translation = [836, 614]
        favPillIc.loadDisplayMode = "scaleToFit"
        favPillLbl = preview.CreateChild("Label")
        favPillLbl.text = "EN FAVORITOS"
        favPillLbl.font = ThemeFont(12, true)
        favPillLbl.color = THEME_GOLD()
        favPillLbl.translation = [858, 608]
        favPillLbl.width = 152
        favPillLbl.height = 28
        favPillLbl.vertAlign = "center"
    end if

    name = preview.CreateChild("Label")
    name.text = previewTitle
    name.font = ThemeFont(29, true)
    name.color = THEME_TEXT()
    name.translation = [28, 646]
    name.width = 988
    name.height = 44
    name.ellipsisText = "..."

    if categoryStatus <> ""
        pending = target.CreateChild("Label")
        pending.text = "Cargando canales…"
        if categoryStatus = "empty" then pending.text = "No hay canales en esta categoría. Prueba con otra."
        if categoryStatus = "error" then pending.text = "No pudimos cargar los canales. Presiona OK para reintentar."
        pending.translation = [1108, 122]
        pending.width = 480
        pending.height = 96
        pending.wrap = true
        pending.color = THEME_MUTED()
        pending.font = ThemeFont(16, true)
        return
    end if
    btnCount = view.buttonCount
    primaryAction = "Sintonizar canal"
    if activePreview then primaryAction = Tern(canExpandPreview, "Pantalla completa", "Vista previa activa")

    btnTexts = [
        primaryAction,
        Tern(canFavoritePreview, Tern(isFav, "Quitar favorito", "Agregar favorito"), "Favorito no disponible")
    ]
    btnIcons = [
        Tern(activePreview, Tern(canExpandPreview, "pkg:/images/ui/fullscreen.png", ""), "pkg:/images/ui/play.png"),
        Tern(canFavoritePreview, Tern(isFav, "pkg:/images/ui/star_gold.png", "pkg:/images/ui/star_outline.png"), "")
    ]
    btnWidths = [332, 320]
    if btnCount = 3
        btnTexts.Push("Categorías")
        btnIcons.Push("pkg:/images/ui/categories.png")
        btnWidths.Push(248)
    end if

    bx = 28
    for b = 0 to btnCount - 1
        bfoc = (view.region = "preview" and view.previewBtnIdx = b)
        bw = btnWidths[b]
        if bfoc
            ring = preview.CreateChild("Rectangle")
            ring.translation = [bx - 2, 708]
            ring.width = bw + 4
            ring.height = 60
            ring.color = "0xFFFFFFFF"
        end if
        bbg = preview.CreateChild("Rectangle")
        bbg.translation = [bx, 710]
        bbg.width = bw
        bbg.height = 56
        if bfoc
            bbg.color = Tern(b = 1 and isFav, THEME_GOLD(), THEME_ACCENT())
        else if b = 1 and isFav
            bbg.color = "0x2E2410FF"
        else
            bbg.color = "0x101F38FF"
        end if

        bic = preview.CreateChild("Poster")
        iconUri = btnIcons[b]
        if canFavoritePreview and b = 1 and bfoc and isFav
            iconUri = "pkg:/images/ui/star_dark.png"
        else if canFavoritePreview and b = 1 and bfoc and not isFav
            iconUri = "pkg:/images/ui/star_white.png"
        end if
        bic.uri = iconUri
        bic.width = 24
        bic.height = 24
        bic.translation = [bx + 20, 726]
        bic.loadDisplayMode = "scaleToFit"

        btxt = preview.CreateChild("Label")
        btxt.translation = [bx + 54, 710]
        btxt.width = bw - 66
        btxt.height = 56
        btxt.text = btnTexts[b]
        btxt.font = ThemeFont(17, true)
        if bfoc and b = 1 and isFav
            btxt.color = "0x081321FF"
        else if not bfoc and b = 1 and isFav
            btxt.color = THEME_GOLD()
        else
            btxt.color = "0xFFFFFFFF"
        end if
        btxt.vertAlign = "center"
        bx = bx + bw + 16
    end for

    list = target.CreateChild("Group")
    list.translation = [1108, 122]

    title = list.CreateChild("Label")
    title.text = UCase(view.categoryName) + "  •  " + view.rows.Count().ToStr() + Tern(view.rows.Count() = 1, " CANAL", " CANALES")
    title.font = ThemeFont(16, true)
    title.color = Tern(view.favoriteSection, THEME_GOLD(), THEME_ACCENT_LT())
    title.width = 396
    if view.searchAvailable = true then title.width = 214
    title.ellipsisText = "..."
    title.height = 36

    favHdrBg = list.CreateChild("Rectangle")
    favHdrBg.translation = [406, 2]
    favHdrBg.width = 62
    favHdrBg.height = 28
    favHdrBg.color = Tern(view.region = "grid_fav", "0x362A10FF", "0x101F38FF")
    favHdrLbl = list.CreateChild("Label")
    favHdrLbl.text = "FAV"
    favHdrLbl.font = ThemeFont(13, true)
    favHdrLbl.color = Tern(view.region = "grid_fav", THEME_GOLD(), THEME_MUTED())
    favHdrLbl.translation = [406, 2]
    favHdrLbl.width = 62
    favHdrLbl.height = 28
    favHdrLbl.horizAlign = "center"
    favHdrLbl.vertAlign = "center"

    VISIBLE = 11
    startI = view.rowOffset
    if startI < 0 then startI = 0
    maxStart = view.rows.Count() - VISIBLE
    if maxStart < 0 then maxStart = 0
    if startI > maxStart then startI = maxStart
    lastI = startI + VISIBLE - 1
    if lastI > view.rows.Count() - 1 then lastI = view.rows.Count() - 1

    for i = startI to lastI
        channel = view.rows[i]
        y = 44 + (i - startI) * 72
        rowFocused = (view.region = "grid") and (i = view.gridIdx)
        favFocused = (view.region = "grid_fav") and (i = view.gridIdx)
        isPlayingNow = (view.playerVisible and playingCode <> "" and SafeStr(channel.channelCode) = playingCode)
        code = ItemCode(channel)
        chFav = code <> "" and view.favorites[code] <> invalid

        row = list.CreateChild("Group")
        row.translation = [0, y]

        bg = row.CreateChild("Rectangle")
        bg.width = 400
        bg.height = 64
        bg.color = Tern(rowFocused, THEME_ACCENT(), Tern(favFocused, "0x174D76AA", Tern(isPlayingNow, "0x174D76FF", "0x101F38FF")))

        bar = row.CreateChild("Rectangle")
        bar.width = 4
        bar.height = 64
        bar.color = Tern(rowFocused, "0xFFFFFFFF", Tern(isPlayingNow, THEME_ACCENT_LT(), "0x00000000"))

        numLbl = row.CreateChild("Label")
        numStr = (i + 1).ToStr()
        if i + 1 < 10 then numStr = "0" + numStr
        numLbl.text = numStr
        numLbl.font = ThemeFont(14, true)
        numLbl.color = Tern(rowFocused, "0xFFFFFFFF", Tern(isPlayingNow, THEME_ACCENT_LT(), THEME_MUTED2()))
        numLbl.translation = [12, 0]
        numLbl.width = 28
        numLbl.height = 64
        numLbl.vertAlign = "center"

        logoBg = row.CreateChild("Rectangle")
        logoBg.width = 54
        logoBg.height = 46
        logoBg.translation = [44, 9]
        logoBg.color = "0x081321CC"

        logo = row.CreateChild("Poster")
        logo.translation = [46, 11]
        SetupGridPoster(logo, channel, 50, 42, "scaleToFit")

        label = row.CreateChild("Label")
        label.text = SafeStr(channel.name)
        label.font = ThemeFont(17, rowFocused or favFocused or isPlayingNow)
        label.color = THEME_TEXT()
        label.translation = [108, 0]
        label.width = 282
        label.height = 64
        label.vertAlign = "center"
        label.ellipsisText = "..."

        if favFocused
            favRing = row.CreateChild("Rectangle")
            favRing.translation = [404, -2]
            favRing.width = 66
            favRing.height = 68
            favRing.color = "0xFFFFFFFF"
        end if

        favBtnBg = row.CreateChild("Rectangle")
        favBtnBg.translation = [406, 0]
        favBtnBg.width = 62
        favBtnBg.height = 64
        if favFocused
            favBtnBg.color = Tern(chFav, THEME_GOLD(), THEME_ACCENT())
        else if chFav
            favBtnBg.color = "0x2E2410FF"
        else
            favBtnBg.color = "0x101F38FF"
        end if

        favStar = row.CreateChild("Poster")
        if favFocused and chFav
            favStar.uri = "pkg:/images/ui/star_dark.png"
        else if favFocused
            favStar.uri = "pkg:/images/ui/star_white.png"
        else if chFav
            favStar.uri = "pkg:/images/ui/star_gold.png"
        else
            favStar.uri = "pkg:/images/ui/star_outline.png"
        end if
        favStar.width = 28
        favStar.height = 28
        favStar.translation = [423, 18]
        favStar.loadDisplayMode = "scaleToFit"
    end for

    if view.searchAvailable = true
        if view.region = "live_search"
            focus = list.CreateChild("Rectangle")
            focus.translation = [216, 0]
            focus.width = 182 : focus.height = 34
            focus.color = "0xFFFFFFFF"
        end if
        search = list.CreateChild("Rectangle")
        search.translation = [218, 2]
        search.width = 178 : search.height = 30
        search.color = Tern(view.region = "live_search", THEME_ACCENT(), THEME_SURFACE())
        searchLabel = list.CreateChild("Label")
        searchLabel.translation = [224, 2]
        searchLabel.width = 166 : searchLabel.height = 30
        searchLabel.color = THEME_TEXT()
        searchLabel.font = ThemeFont(14, true)
        searchLabel.text = "Buscar canales"
        if view.searchQuery <> "" then searchLabel.text = "Buscar: " + view.searchQuery
        searchLabel.ellipsisText = "..."
        searchLabel.vertAlign = "center"
        if view.rows.Count() = 0
            noMatches = list.CreateChild("Label")
            noMatches.translation = [0, 48]
            noMatches.width = 468 : noMatches.height = 72
            noMatches.wrap = true
            noMatches.color = THEME_MUTED()
            noMatches.text = "No hay coincidencias. OK para editar; Atrás para volver."
            noMatches.font = ThemeFont(16, false)
        end if
    end if

    if view.rows.Count() > VISIBLE
        trackH = VISIBLE * 72 - 8
        track = list.CreateChild("Rectangle")
        track.translation = [476, 44]
        track.width = 4
        track.height = trackH
        track.color = "0x101F38FF"
        thumbH = Int(trackH * VISIBLE / view.rows.Count())
        if thumbH < 36 then thumbH = 36
        maxScroll = view.rows.Count() - VISIBLE
        thumbY = 44
        if maxScroll > 0
            thumbY = 44 + Int((trackH - thumbH) * startI / maxScroll)
        end if
        thumb = list.CreateChild("Rectangle")
        thumb.translation = [476, thumbY]
        thumb.width = 4
        thumb.height = thumbH
        thumb.color = THEME_ACCENT()
    end if
end sub
