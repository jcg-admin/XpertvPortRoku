' El anfitrión establece un lienzo lógico FHD. El borde de foco de
' cuatro píxeles forma parte de las dimensiones que deben caber.
function CatalogPosterGridLayout(gridOrigin as Dynamic, railWidth as Dynamic, rows as Integer) as Object
    if gridOrigin = invalid then gridOrigin = [40, 250]
    if railWidth = invalid then railWidth = RAIL_W_EXPANDED()
    inset = 4
    columns = GRID_COLS()
    gap = GRID_GAP()
    viewportWidth = 1920 - railWidth - gridOrigin[0] - 40
    viewportHeight = 1080 - gridOrigin[1] - 40
    labelHeight = TILE_LABEL_H()
    posterHeight = POSTER_TILE_H()
    if rows > 0
        availableHeight = Int((viewportHeight - 2 * inset - (rows - 1) * gap) / rows) - labelHeight
        if availableHeight > 0 and availableHeight < posterHeight then posterHeight = availableHeight
    end if
    stepX = TILE_W() + gap
    if columns > 1
        stepX += Int((RAIL_W_EXPANDED() - railWidth) / (columns - 1))
        maximumStepX = Int((viewportWidth - 2 * inset - TILE_W()) / (columns - 1))
        if maximumStepX < stepX then stepX = maximumStepX
    end if
    return {posterHeight:posterHeight, stepX:stepX, inset:inset}
end function
