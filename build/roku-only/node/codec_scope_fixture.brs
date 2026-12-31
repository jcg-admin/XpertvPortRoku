function CurrentPortalCatalogContext() as Dynamic
    if m.codecFixtureContextMissing = true then return invalid
    if m.codecFixtureContext <> invalid then return m.codecFixtureContext
    return FormatJson(["provider", "configuration"])
end function

function WatchScopeDigest(pair as String) as Dynamic
    ' Doble determinista de identidad; no pretende verificar SHA-256.
    if m.codecFixtureDigests = invalid
        m.codecFixtureDigests = CreateObject("roAssociativeArray")
        m.codecFixtureDigests.SetModeCaseSensitive()
    end if
    if not m.codecFixtureDigests.DoesExist(pair)
        ordinal = m.codecFixtureDigests.Count() + 1
        m.codecFixtureDigests[pair] = "v1:" + Right(String(64,"0") + ordinal.ToStr(),64)
    end if
    return m.codecFixtureDigests[pair]
end function
