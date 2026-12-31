' Sonda temporal del límite de página; no registra campos del proveedor.
function CatalogPageProbeCode(page as Dynamic, present = true as Boolean) as Integer
    if not present then return 170000
    kind = LCase(Type(page))
    kinds = ["integer","roint","rointeger","longinteger","rolonginteger","float","rofloat","double","rodouble","rointrinsicdouble","string","rostring","invalid","boolean","roboolean"]
    index = 0
    for each known in kinds
        index++
        if kind = known then exit for
    end for
    if kind <> kinds[index-1] then index = 16
    value = 9999
    ' Nunca convertir ni registrar texto, incluso si contiene dígitos.
    if index <= 10 and index <> 3 and index <> 10
        numeric# = page
        if numeric# >= 0# and numeric# < 9999#
            bounded% = numeric#
            if bounded% = numeric# then value = bounded%
        end if
    end if
    return index * 10000 + value
end function

function CatalogPageProbeText(code as Dynamic) as String
    kind = LCase(Type(code))
    if kind <> "integer" and kind <> "roint" and kind <> "rointeger" and kind <> "longinteger" and kind <> "rolonginteger" and kind <> "float" and kind <> "rofloat" and kind <> "double" and kind <> "rodouble" and kind <> "rointrinsicdouble" then return "-"
    numeric# = code
    if not (numeric# >= 10000# and numeric# <= 170000#) then return "-"
    raw% = numeric#
    if raw% <> numeric# then return "-"
    if raw% = 170000 then return "_"
    names = ["I","i","j","L","l","F","f","D","d","x","S","s","N","B","b","O"]
    index = Int(raw% / 10000)
    value = raw% - index * 10000
    text = names[index-1]
    if index > 10 or value = 9999 then return text+"?"
    return text+value.ToStr()
end function

function CatalogPageProbeSummary(trace as Dynamic, compact = false as Boolean) as String
    if Type(trace) <> "roAssociativeArray" then return ""
    summary = ""
    ' Las claves y etiquetas son fijas. Los valores externos nunca se copian.
    stages = ["load","identity","identityOut","create","wire","configure","stored","homeAppend","getIn","getOut","childTerminal","take","match","matchOut","response"]
    if compact
        identityStage = "identityOut"
        if trace.identityOut = invalid then identityStage = "identity"
        stages = ["load",identityStage,"create","wire","configure","stored","homeAppend","getIn","getOut","childTerminal","take","match"]
    end if
    for each stage in stages
        if trace[stage] <> invalid
            labels = {load:"L",identity:"I",identityOut:"i",create:"C",wire:"W",configure:"F",stored:"B",homeAppend:"A",getIn:"G",getOut:"g",childTerminal:"E",take:"T",match:"M",matchOut:"m",response:"R"}
            if summary <> "" then summary += " "
            summary += labels[stage]+":"+CatalogPageProbeText(trace[stage])
        end if
    end for
    for each flag in ["owner","bindingOwner","generation","context"]
        labels = {owner:"O",bindingOwner:"V",generation:"G",context:"K"}
        value = trace[flag]
        flagKind = LCase(Type(value))
        if flagKind = "roboolean" then value = value.GetBoolean()
        if Type(value) = "Boolean"
            suffix = "-"
            if value then suffix = "+"
            if not compact or not value
                if summary <> "" then summary += " "
                summary += labels[flag]+suffix
            end if
        end if
    end for
    return summary
end function
