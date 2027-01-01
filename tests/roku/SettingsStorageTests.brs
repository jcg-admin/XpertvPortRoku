function CurrentWatchScope() as Dynamic
    return m.scope
end function
function IsWatchScope(scope as Dynamic) as Boolean
    return scope = "account-a" or scope = "account-b"
end function
sub Main()
    m.failures = 0
    ResetRegistryFixture("", true)
    ClearLocalHistory()
    check_value("history clear emits result", "historyCleared", m.top.action)
    check_value("history preserves other account and ambiguous row", true, m.fixture.keys.historyScopedV1 = "[{""_historyScope"":""account-b""},{""legacy"":true}]" )
    check_value("progress preserves other account and unbound row", true, m.fixture.keys.watchProgress = "[{""scope"":""account-b""},{""legacy"":true}]" )
    check_value("legacy keys preserved byte for byte", true, m.fixture.keys.history = "legacy-history" and m.fixture.keys.lastSearch = "legacy-search" and m.fixture.keys.favorites = "legacy-favorites")
    check_value("history never removes favorites", true, m.fixture.keys.DoesExist("favoritesScopedV1"))
    ResetRegistryFixture("", true)
    ClearLocalFavorites()
    check_value("favorite clear emits result", "favoritesCleared", m.top.action)
    check_value("favorite clear retains other account", true, OtherFavoritesRemain() and m.fixture.keys.favorites = "legacy-favorites")
    check_value("favorite clear preserves history", true, m.fixture.keys.DoesExist("historyScopedV1"))
    ResetRegistryFixture("", true)
    m.scope = invalid
    ClearLocalHistory(): ClearLocalFavorites()
    check_value("invalid scope never deletes data or reports success", true, m.fixture.writes = 0 and m.top.action = "" and m.fixture.keys.DoesExist("history"))
    ResetRegistryFixture("watchProgress", true)
    ClearLocalHistory()
    check_value("write failure cannot report completion", "", m.top.action)
    ResetRegistryFixture("", false)
    ClearLocalHistory()
    check_value("flush failure cannot report completion", "", m.top.action)
    ResetRegistryFixture("", true)
    m.fixture.keys.watchProgress = "{}"
    ClearLocalHistory()
    check_value("malformed second key prevents any writes", true, m.top.action = "" and m.fixture.writes = 0 and m.fixture.keys.DoesExist("historyScopedV1"))
    ResetRegistryFixture("", true)
    m.top.visible = true
    m.confirmAction = "history"
    m.confirmScope = "account-a"
    m.confirmDlg = {id:1,IsSameNode:FixtureSame,UnobserveField:FixtureUnobserve}
    m.top.scene.dialog = m.confirmDlg
    m.scope = "account-b"
    OnConfirmChoice({node:m.confirmDlg,GetRoSGNode:FixtureNode,GetData:FixtureAccepted})
    check_value("Stale dialog cannot erase replacement account", true, m.fixture.writes=0 and m.top.action="" and m.confirmDlg=invalid)
    if IncludeScopedCancellationFeedback()
        check_value("Confirmed but stale destructive action explains no deletion",true,m.status.text="El contexto local cambió o no está disponible. No se eliminaron datos.")
        ResetRegistryFixture("",true)
        m.top.visible=true
        m.confirmAction="favorites" : m.confirmScope="account-a"
        m.confirmDlg={id:2,IsSameNode:FixtureSame,UnobserveField:FixtureUnobserve}
        m.top.scene.dialog=m.confirmDlg
        m.scope=invalid
        OnConfirmChoice({node:m.confirmDlg,GetRoSGNode:FixtureNode,GetData:FixtureAccepted})
        check_value("Unbound scope never reports success or hides cancellation feedback",true,m.fixture.writes=0 and m.top.action="" and m.confirmDlg=invalid and m.status.text="El contexto local cambió o no está disponible. No se eliminaron datos.")
    end if
    print "FAILURES="; m.failures
end sub
sub ResetRegistryFixture(failedKey as String, flushSucceeds as Boolean)
    m.scope = "account-a"
    m.settingsStorageRecovery = invalid
    m.top = {action:"",SetFocus:FixtureFocus,scene:{dialog:invalid},GetScene:FixtureStorageScene}
    m.status = {}
    m.fixture = {keys:{history:"legacy-history",lastSearch:"legacy-search",favorites:"legacy-favorites",historyScopedV1:"[{""_historyScope"":""account-a""},{""_historyScope"":""account-b""},{""legacy"":true}]",watchProgress:"[{""scope"":""account-a""},{""scope"":""account-b""},{""legacy"":true}]",favoritesScopedV1:"[{""scope"":""account-a"",""items"":[]},{""scope"":""account-b"",""items"":[]}]"},failedKey:failedKey,flushSucceeds:flushSucceeds,writes:0,Exists:FixtureExists,Delete:FixtureDelete,Read:FixtureRead,Write:FixtureWrite,Flush:FixtureFlush}
end sub
function FixtureRegistry() as Object
    return m.fixture
end function
function FixtureExists(key as String) as Boolean
    return m.keys.DoesExist(key)
end function
function FixtureDelete(key as String) as Boolean
    m.writes++
    return m.keys.Delete(key)
end function
function FixtureRead(key as String) as Dynamic
    return m.keys[key]
end function
function FixtureWrite(key as String, value as String) as Boolean
    m.writes++
    if key = m.failedKey then return false
    m.keys[key] = value
    return true
end function
function FixtureFlush() as Boolean
    return m.flushSucceeds
end function

function OtherFavoritesRemain() as Boolean
    if not m.fixture.keys.DoesExist("favoritesScopedV1") then return false
    groups = ParseJSON(m.fixture.keys.favoritesScopedV1)
    return groups.Count() = 1 and groups[0].scope = "account-b" and groups[0].items.Count() = 0
end function
function FixtureSame(other as Object) as Boolean
    return m.id = other.id
end function
sub FixtureUnobserve(field as String)
end sub
sub FixtureFocus(value as Boolean)
end sub
function FixtureNode() as Object
    return m.node
end function
function FixtureAccepted() as Integer
    return 1
end function

function FixtureStorageScene() as Object
    return m.scene
end function
