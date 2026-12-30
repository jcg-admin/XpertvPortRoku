function WatchContextId(value as Dynamic) as Boolean
    if Type(value) <> "String" and Type(value) <> "roString" then return false
    if Len(value) = 0 or Len(value) > 128 then return false
    allowed = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789._-"
    for i = 1 to Len(value)
        if Instr(1, allowed, Mid(value,i,1)) = 0 then return false
    end for
    return true
end function

function WatchScopePair(provider as Dynamic, account as Dynamic) as Dynamic
    if not WatchContextId(provider) or not WatchContextId(account) then return invalid
    return "watch-v1:" + Len(provider).ToStr() + ":" + provider + Len(account).ToStr() + ":" + account
end function

function IsWatchScope(value as Dynamic) as Boolean
    if Type(value) <> "String" and Type(value) <> "roString" then return false
    if Len(value) <> 67 or Left(value,3) <> "v1:" then return false
    for i = 4 to Len(value)
        if Instr(1,"0123456789abcdef",Mid(value,i,1)) = 0 then return false
    end for
    return true
end function

function WatchScopeDigest(pair as String) as Dynamic
    digest = CreateObject("roEVPDigest")
    bytes = CreateObject("roByteArray")
    if digest = invalid or bytes = invalid then return invalid
    if digest.Setup("sha256") <> 0 then return invalid
    bytes.FromAsciiString(pair)
    encoded = digest.Process(bytes)
    if Type(encoded) <> "String" and Type(encoded) <> "roString" then return invalid
    scope = "v1:" + LCase(encoded)
    if not IsWatchScope(scope) then return invalid
    return scope
end function

function BuildVerifiedWatchScope(data as Object, selectedProvider as String) as Dynamic
    if Type(data) <> "roAssociativeArray" then return invalid
    pair = WatchScopePair(selectedProvider,data.userId)
    if pair = invalid then return invalid
    explicitProvider = false
    if data.portalCode <> invalid
        if not WatchContextId(data.portalCode) or data.portalCode <> selectedProvider then return invalid
        explicitProvider = true
    end if
    entries = data.portalCodeList
    if entries <> invalid
        if Type(entries) <> "roArray" then return invalid
        for each entry in entries
            if Type(entry) <> "roAssociativeArray" then return invalid
            if not WatchContextId(entry.portalCode) or entry.portalCode <> selectedProvider then return invalid
            explicitProvider = true
        end for
    end if
    if not explicitProvider then return invalid
    return WatchScopeDigest(pair)
end function

function CurrentWatchScope() as Dynamic
    ' El marcador sólo se emite tras la activación que posee la respuesta.
    ' No sustituye la autorización del Portal ni convierte un token en identidad.
    if not v4a26() then return invalid
    session = v4a25()
    if Type(session) <> "roAssociativeArray" or not IsWatchScope(session.watchScope) then return invalid
    pair = WatchScopePair(session.portalCode,session.userId)
    if pair = invalid then return invalid
    computed = WatchScopeDigest(pair)
    if computed = invalid or computed <> session.watchScope then return invalid
    return computed
end function
