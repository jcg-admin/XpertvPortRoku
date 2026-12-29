function BuildCategoryRailLayout(categories as Object, selected as Integer, fontSize as Integer, availableWidth as Integer, nameFor as Dynamic) as Object
    labels = []
    widths = []
    for each category in categories
        label = nameFor(category)
        labels.Push(label)
        widths.Push(TextW(label, fontSize) + 46)
    end for
    shift = 0
    if selected > 0
        endX = 0
        for i = 0 to selected
            endX = endX + widths[i] + 12
        end for
        if endX > availableWidth - 40 then shift = availableWidth - endX - 40
    end if
    placements = []
    x = shift
    for i = 0 to categories.Count() - 1
        width = widths[i]
        if x + width > -50 and x < availableWidth + 50
            placements.Push({index:i, label:labels[i], x:x, width:width})
        end if
        x = x + width + 12
    end for
    return placements
end function
