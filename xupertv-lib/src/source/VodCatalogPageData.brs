function ResolveVodPageAdmission(data as Dynamic, page as Integer, previousRows as Object, previousTotal as Dynamic, retrying as Boolean, recommended as Boolean) as Object
    ' El resultado sólo contiene datos de catálogo y su admisión. La vista
    ' posee el cursor, los observadores, la caché y las acciones de reintento.
    if recommended then data = NormalizeRecommendedPage(data)
    failure = VodPageValidationError(data, page)
    if failure <> ""
        return {state:"invalid", detail:failure, rows:previousRows, acceptedPage:invalid, total:previousTotal, advanced:false}
    end if
    ' Copia únicamente la lista de referencias: ninguna fila se modifica.
    ' Los resultados ya publicados no cambian durante el cálculo.
    rows = []
    rows.Append(previousRows)
    if retrying
        MergeRetriedVodPageRows(rows, data.assetList)
    else
        MergeVodPageRows(rows, data.assetList)
    end if
    if HasMalformedVodPageRows(data.assetList)
        return {state:"partial", detail:"invalid_list", rows:rows, acceptedPage:invalid, total:previousTotal, advanced:false}
    end if
    progress = ResolveVodPageProgress(page, data.totalSize, previousTotal, previousRows.Count(), rows.Count())
    return {state:"complete", detail:"", rows:rows, acceptedPage:page, total:progress.total, advanced:progress.advanced}
end function

function NormalizeRecommendedPage(data as Dynamic) as Dynamic
    if Type(data) <> "roAssociativeArray" then return data
    ' No sustituir una lista directa declarada pero inválida.
    if data.DoesExist("assetList") or Type(data.recommendList) <> "roArray" then return data
    items = []
    for each row in data.recommendList
        if Type(row) <> "roAssociativeArray" or Type(row.assetList) <> "roArray" then return data
        for each item in row.assetList
            items.Push(item)
        end for
    end for
    normalized = {}
    normalized.Append(data)
    normalized.assetList = items
    return normalized
end function

function VodPageValidationError(data as Dynamic, page as Integer) as String
    if data = invalid then return "invalid_response"
    if Type(data) <> "roAssociativeArray" then return "invalid_list"
    rows = data.assetList
    if Type(rows) <> "roArray" then return "invalid_list"
    if rows.Count() = 0
        if page = 1 and ResolveVodPageTotal(data.totalSize, 0) > 0 then return "invalid_list"
        return ""
    end if
    for each row in rows
        if IsMergeableVodRow(row) then return ""
    end for
    return "invalid_list"
end function

function ResolveVodPageProgress(page as Integer, reportedTotal as Dynamic, previousTotal as Dynamic, previousCount as Integer, mergedCount as Integer) as Object
    if page = 1 then previousTotal = invalid
    total = ResolveVodPageTotal(reportedTotal, previousTotal)
    advanced = mergedCount <> previousCount
    ' Una página vacía o repetida sin total conocido detiene la continuación.
    if total = invalid and not advanced then total = mergedCount
    return {total:total, advanced:advanced}
end function

function ResolveVodPageTotal(total as Dynamic, previousTotal as Dynamic) as Dynamic
    totalType = LCase(Type(total))
    if IsVodCatalogIntegerType(totalType)
        integerTotal% = NonnegativeVodCatalogInteger(total)
        if integerTotal% >= 0 then return integerTotal%
    else if totalType = "longinteger" or totalType = "rolonginteger"
        if total >= 0 then return total
    end if
    if totalType = "float" or totalType = "rofloat" or totalType = "double" or totalType = "rodouble"
        ' Los conteos fraccionarios no acreditan el final del catálogo.
        if total >= 0 and total = Fix(total) then return total
    end if
    if totalType = "string" or totalType = "rostring"
        digits = total.Trim()
        if digits <> ""
            for digit = 1 to Len(digits)
                if Instr(1, "0123456789", Mid(digits, digit, 1)) = 0 then return previousTotal
            end for
            count = Val(digits)
            if count >= 0 then return count
        end if
    end if
    return previousTotal
end function

function CatalogRowLocalScopeAllowed(row as Object) as Boolean
    ' El proveedor no requiere marcadores locales. Si una fila los declara,
    ' no mostrarla ni combinarla bajo un contexto distinto o no comprobado.
    if row._historyScope <> invalid or row._homeContinueScope <> invalid
        scope = CurrentWatchScope()
        if not IsWatchScope(scope) then return false
        for each field in ["_historyScope","_homeContinueScope"]
            owner = row[field]
            if owner <> invalid
                if not IsWatchScope(owner) or owner <> scope then return false
            end if
        end for
        if CurrentWatchScope() <> scope then return false
    end if
    return true
end function

function VodCatalogRowContextAllowed(row as Dynamic) as Boolean
    if not HasVodSeasonRestrictionShape(row) then return false
    return CatalogRowLocalScopeAllowed(row)
end function

function IsMergeableVodRow(row as Dynamic) as Boolean
    if not VodCatalogRowContextAllowed(row) then return false
    identityType = Type(row.contentId)
    return identityType <> "roAssociativeArray" and identityType <> "roArray"
end function

sub MergeVodPageRows(currentRows as Object, pageRows as Object)
    ' Conserva el primero; no colapsa IDs con distinta capitalización.
    seenIds = {}
    seenIds.SetModeCaseSensitive()
    for each item in currentRows
        if IsMergeableVodRow(item)
            contentId = SafeStr(item.contentId)
            if contentId <> "" then seenIds[contentId] = true
        end if
    end for
    for each item in pageRows
        if IsMergeableVodRow(item)
            contentId = SafeStr(item.contentId)
            if contentId = "" or not seenIds.DoesExist(contentId)
                currentRows.Push(item)
                if contentId <> "" then seenIds[contentId] = true
            end if
        end if
    end for
end sub

function HasMalformedVodPageRows(rows as Object) as Boolean
    ' Una fila inválida no invalida sus hermanas, pero requiere reintentar la página.
    for each row in rows
        if Type(row) <> "roAssociativeArray" then return true
        if not HasVodSeasonRestrictionShape(row) then return true
        identityType = Type(row.contentId)
        if identityType = "roAssociativeArray" or identityType = "roArray" then return true
    end for
    return false
end function

sub MergeRetriedVodPageRows(currentRows as Object, pageRows as Object)
    ' Las filas legadas sin ID no tienen clave de deduplicación estable.
    ' En un reintento sólo evitar su repetición idéntica, sin fusionar títulos.
    accepted = []
    anonymous = {}
    anonymous.SetModeCaseSensitive()
    for each row in currentRows
        if IsMergeableVodRow(row)
            if SafeStr(row.contentId) = "" then anonymous[FormatJson(row)] = true
        end if
    end for
    for each row in pageRows
        if IsMergeableVodRow(row)
            if SafeStr(row.contentId) = ""
                key = FormatJson(row)
                if not anonymous.DoesExist(key)
                    accepted.Push(row)
                    anonymous[key] = true
                end if
            else
                accepted.Push(row)
            end if
        end if
    end for
    MergeVodPageRows(currentRows, accepted)
end sub
