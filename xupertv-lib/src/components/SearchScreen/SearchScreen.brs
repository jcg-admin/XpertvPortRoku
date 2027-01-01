sub PresentSearchControls(model as Object)
    ' Vista visual independiente; Home conserva la navegación y resultados.
    m.top.RemoveChildren(m.top.GetChildren(-1, 0))
    hasQuery = model.hasQuery = true
    action = "Buscar títulos"
    if hasQuery then action = "Editar búsqueda"
    DrawSearchControl(0, 260, action, false, model.region = "search_entry")
    if hasQuery
        labels = ["Todos", "Películas", "Series"]
        for i = 0 to labels.Count() - 1
            DrawSearchControl(276 + i * 206, 190, labels[i], model.selected = i, model.region = "search_filters" and model.cursor = i)
        end for
    end if
    hint = m.top.CreateChild("Label")
    if hasQuery
        hint.translation = [902, 4] : hint.width = 598
        hint.text = "OK Aplicar · ↓ Resultados"
        if model.state = "loading"
            hint.text = "Buscando títulos…"
        else if model.state = "error"
            hint.text = "↓ y OK para reintentar"
            if model.region = "grid" then hint.text = "OK para reintentar la búsqueda"
        else if model.state = "empty"
            hint.text = "Edita la búsqueda o cambia el filtro"
        end if
    else
        hint.translation = [276, 4] : hint.width = 1180
        hint.text = "Escribe el nombre de una película o serie."
    end if
    hint.height = 56 : hint.font = ThemeFont(18, false)
    hint.color = THEME_MUTED() : hint.vertAlign = "center"
end sub

sub DrawSearchControl(x as Integer, width as Integer, text as String, selected as Boolean, focused as Boolean)
    chip = m.top.CreateChild("Group")
    chip.translation = [x, 4]
    surface = chip.CreateChild("Rectangle")
    surface.width = width : surface.height = 56
    surface.color = Tern(selected, THEME_ACCENT(), THEME_SURFACE())
    if focused
        frame = chip.CreateChild("FocusFrame")
        frame.frameWidth = width : frame.frameHeight = 56
    end if
    caption = chip.CreateChild("Label")
    caption.translation = [10, 0] : caption.width = width - 20 : caption.height = 56
    caption.text = text : caption.font = ThemeFont(22, true)
    caption.color = THEME_TEXT() : caption.vertAlign = "center" : caption.horizAlign = "center"
end sub
