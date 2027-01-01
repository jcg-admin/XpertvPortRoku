function NextVisibleSettingsOption(labels as Object, index as Integer, delta as Integer, category = -1 as Integer) as Integer
    if category = 0
        ' El identificador de acción es estable, su orden visual no depende
        ' de la posición histórica en el arreglo de controles.
        ordered = [12,4,11,6]
        position = -1
        if index <> -1
            for i = 0 to ordered.Count()-1
                actionId% = ordered[i]
                if actionId% = index then position = i : exit for
            end for
            if position = -1 then return index
        end if
        cursor = position + delta
        while cursor >= 0 and cursor < ordered.Count()
            candidate% = ordered[cursor]
            if candidate% < labels.Count()
                if labels[candidate%].visible then return candidate%
            end if
            cursor += delta
        end while
        return index
    end if
    cursor = index + delta
    while cursor >= 0 and cursor < labels.Count()
        if labels[cursor].visible then return cursor
        cursor = cursor + delta
    end while
    return index
end function
