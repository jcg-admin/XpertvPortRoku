function CatalogViewportOffset(selection as Integer, offset as Integer, visibleRows as Integer) as Integer
    if selection < offset then return selection
    if selection > offset + visibleRows - 1 then return selection - visibleRows + 1
    return offset
end function
