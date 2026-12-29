function NextVisibleSettingsOption(labels as Object, index as Integer, delta as Integer) as Integer
    cursor = index + delta
    while cursor >= 0 and cursor < labels.Count()
        if labels[cursor].visible then return cursor
        cursor = cursor + delta
    end while
    return index
end function
