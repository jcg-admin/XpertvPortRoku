sub init()
    m.lastGeneration = 0
    m.retired = false
    m.ticket = invalid
end sub

function PreviewIdentity(item as Dynamic) as String
    if Type(item) <> "roAssociativeArray" then return ""
    if IsValidStr(SafeStr(item.id)) then return SafeStr(item.id)
    if IsValidStr(SafeStr(item.channelCode)) then return SafeStr(item.channelCode)
    return ""
end function

function ProjectPreviewItem(item as Dynamic) as Dynamic
    if Type(item) <> "roAssociativeArray" then return invalid
    ' Sólo datos necesarios para identidad, autorización y Favoritos.
    projected = {}
    for each key in ["id","contentId","channelCode","name","title","restricted","isLock","_historyScope","_homeContinueScope","_historyKind","_favColumnId","_historyColumnId","_favCategoryName","showIconUrl","posterUrl","showPosterUrl","iconUrl","imageUrl"]
        value = item[key]
        if value <> invalid
            kind = LCase(Type(value))
            if kind = "string" or kind = "rostring" or kind = "boolean" or kind = "roboolean" or kind = "integer" or kind = "roint" or kind = "rointeger" or kind = "longinteger" or kind = "rolonginteger"
                projected[key] = value
            else if key = "restricted" or key = "isLock" or key = "channelCode" or key = "id" or key = "_historyScope" or key = "_homeContinueScope"
                return invalid
            end if
        end if
    end for
    if SafeStr(projected.channelCode) = "" or PreviewIdentity(projected) = "" then return invalid
    return projected
end function

function PreviewScopeAllowed(item as Object, scope as Dynamic) as Boolean
    for each key in ["_historyScope","_homeContinueScope"]
        value = item[key]
        if value <> invalid and (scope = invalid or value <> scope) then return false
    end for
    return true
end function

function ConfigureLivePreview(ticket as Dynamic) as Boolean
    if Type(ticket) <> "roAssociativeArray" then return false
    if Type(ticket.catalogContext) <> "String" and Type(ticket.catalogContext) <> "roString" then return false
    if ticket.catalogContext = "" then return false
    if Type(ticket.generation) <> "Integer" and Type(ticket.generation) <> "roInt" then return false
    if ticket.generation <= m.lastGeneration then return false
    item = ProjectPreviewItem(ticket.item)
    if item = invalid then return false
    if not PreviewScopeAllowed(item,ticket.scope) then return false
    m.ticket = {item:item,identity:PreviewIdentity(item),channelCode:SafeStr(item.channelCode),scope:ticket.scope,catalogContext:ticket.catalogContext,generation:ticket.generation,navId:ticket.navId,categoryKey:ticket.categoryKey,originRegion:ticket.originRegion,protected:ticket.protected = true,columnId:ticket.columnId,categoryName:ticket.categoryName,directSelection:ticket.directSelection = true}
    m.lastGeneration = ticket.generation
    m.retired = false
    return true
end function

function ReadLivePreview() as Dynamic
    if m.ticket = invalid or m.retired then return invalid
    owner = {}
    owner.Append(m.ticket)
    item = {}
    item.Append(m.ticket.item)
    owner.item = item
    return owner
end function

function RetireLivePreview() as Boolean
    m.retired = true
    m.ticket = invalid
    return true
end function

function ResolvePreviewRow(rows as Object, code as String, generation as Dynamic, scope as Dynamic, catalogContext as Dynamic) as Object
    owner = m.ticket
    if owner = invalid or m.retired or owner.channelCode <> code or owner.generation <> generation or owner.scope <> scope or owner.catalogContext <> catalogContext
        return {state:"stale",index:-1}
    end if
    index = -1
    for i = 0 to rows.Count()-1
        row = rows[i]
        if Type(row) = "roAssociativeArray"
            if SafeStr(row.channelCode) = code
                if index >= 0 or PreviewIdentity(row) <> owner.identity or not PreviewScopeAllowed(row,scope) then return {state:"ambiguous",index:-1}
                index = i
            end if
        end if
    end for
    if index < 0 then return {state:"missing",index:-1}
    return {state:"matched",index:index}
end function

function ResolvePreviewReturn(rows as Object, code as String, generation as Dynamic, scope as Dynamic, catalogContext as Dynamic, navId as String, categoryKey as String) as Dynamic
    result = ResolvePreviewRow(rows,code,generation,scope,catalogContext)
    if result.state <> "matched" or m.ticket = invalid then return invalid
    if m.ticket.navId <> navId or m.ticket.categoryKey <> categoryKey then return invalid
    region = m.ticket.originRegion
    if region <> "grid" and region <> "preview" then region = "grid"
    return {index:result.index,region:region}
end function
