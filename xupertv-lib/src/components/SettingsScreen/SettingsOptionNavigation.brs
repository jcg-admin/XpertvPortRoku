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

function SettingsPreferenceRow(index as Integer, text as Dynamic) as Dynamic
    if index < 4 or index > 12 then return invalid
    if Type(text) <> "String" and Type(text) <> "roString" then return invalid
    colon = Instr(1,text,": ")
    if colon <= 1 then return invalid
    title = Left(text,colon-1)
    value = Mid(text,colon+2)
    suffix = Instr(1,value," · OK: ")
    if suffix > 0 then value = Left(value,suffix-1)
    if value = "" then return invalid
    if index = 8 then title = "Reducir sincronía externa"
    if index = 9 then title = "Aumentar sincronía externa"
    return {title:title,value:value}
end function
