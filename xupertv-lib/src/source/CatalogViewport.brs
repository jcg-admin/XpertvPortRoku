function CatalogViewportOffset(selection as Integer, offset as Integer, visibleRows as Integer) as Integer
    if selection < offset then return selection
    if selection > offset + visibleRows - 1 then return selection - visibleRows + 1
    return offset
end function

function NextCatalogGridIndex(index as Integer, itemCount as Integer, columns as Integer, direction as String) as Integer
    column = index mod columns
    if direction = "left" and column > 0 then return index - 1
    if direction = "right" and column < columns - 1 and index + 1 < itemCount then return index + 1
    if direction = "up" and index - columns >= 0 then return index - columns
    if direction = "down" and index + columns < itemCount then return index + columns
    return index
end function

function CatalogGridBackRegion(sectionId as String, liveSection as Boolean) as String
    if liveSection or sectionId = "home" or sectionId = "history" or sectionId = "search" then return "nav"
    return "cats"
end function
