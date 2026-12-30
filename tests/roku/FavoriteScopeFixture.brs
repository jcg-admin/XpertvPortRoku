function CurrentWatchScope() as Dynamic
    return m.scope
end function
function RegistryExists(key as String) as Boolean
    return m.data.DoesExist(key)
end function
function RegistryRead(key as String) as String
    return m.data[key]
end function
function RegistryWrite(key as String, value as String) as Boolean
    m.data[key] = value
    return true
end function
function RegistryFlush() as Boolean
    return true
end function
function FixtureRegistry() as Object
    return m.reg
end function
sub RemovePinField(field as String)
    m.removed.Push(field)
end sub
function SamePinOwner(other as Object) as Boolean
    return m.id = other.id
end function
function PinNode(id as String) as Object
    return {id:id,removed:[],UnobserveField:RemovePinField,IsSameNode:SamePinOwner,control:"start",close:false,pin:"1234"}
end function
function ReplyNode() as Object
    return m.node
end function
function ReplyData() as Integer
    return 0
end function
function Reply(node as Object) as Object
    return {node:node,GetRoSGNode:ReplyNode,GetData:ReplyData}
end function
function v4a13() as Integer
    return 0
end function
function v4a12(pin as String) as Boolean
    m.pinValidated++
    return false
end function
sub PinScheduleReset(dlg as Object, message as String)
end sub
sub UnlockAndOpenPending()
    m.pinValidated++
end sub
sub Main()
    m.failures = 0
    a = "v1:aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa"
    b = "v1:bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb"
    m.scope = a
    m.reg = {data:{favorites:FormatJson([{channelCode:"legacy"}])},Exists:RegistryExists,Read:RegistryRead,Write:RegistryWrite,Flush:RegistryFlush}
    legacy = m.reg.data.favorites
    FavLoad()
    check_value("Cold startup cannot load unbound favorites", 0, m.favList.Count())
    m.favList = [{channelCode:"same",name:"Account A"}]
    FavSave()
    m.scope = b
    FavLoad()
    check_value("A different account sees no prior favorite", 0, m.favList.Count())
    m.favList = [{channelCode:"same",name:"Account B"}]
    FavSave()
    m.scope = a
    FavLoad()
    check_value("Returning to first account restores its own favorite", "Account A", m.favList[0].name)
    m.scope = b
    FavSave()
    FavLoad()
    check_value("Stale in-memory favorite cannot overwrite new account", "Account B", m.favList[0].name)
    check_value("Legacy favorites bytes remain unchanged", legacy, m.reg.data.favorites)
    m.scope = invalid
    FavLoad()
    check_value("Logout exposes no favorites", 0, m.favList.Count())
    m.scope = a
    m.reg.data.favoritesScopedV1 = FormatJson([{scope:a,items:[{channelCode:"one"}]},{scope:a,items:[{channelCode:"two"}]}])
    corrupt = m.reg.data.favoritesScopedV1
    FavLoad(true)
    check_value("Ambiguous duplicate scope is denied", 0, m.favList.Count())
    m.favList = [{channelCode:"unbound"}]
    FavSave()
    check_value("Ambiguous persisted groups are preserved", corrupt, m.reg.data.favoritesScopedV1)
    m.pinDlg = PinNode("pin")
    m.pinErrorDlg = PinNode("error")
    m.pinResetTimer = PinNode("timer")
    m.pinResetDlg = m.pinDlg
    m.pinEntry1 = "1234"
    m.pinEntry2 = "5678"
    m.pinMode = "verify"
    m.adultPendingIdx = 3
    m.adultPendingCat = 5
    m.adultUnlocked = true
    p = m.pinDlg
    e = m.pinErrorDlg
    t = m.pinResetTimer
    m.pinValidated = 0
    RetirePinContext()
    check_value("PIN modal and timer owners are revoked", true, m.pinDlg=invalid and m.pinErrorDlg=invalid and m.pinResetTimer=invalid and m.pinResetDlg=invalid)
    check_value("Retired modal observations and reset timer are detached", true, p.close and e.close and t.control="stop" and p.removed.Count()>=2 and e.removed.Count()=2 and t.removed.Count()=1)
    check_value("Pending PIN input and route references are cleared", true, m.pinEntry1="" and m.pinEntry2="" and m.pinMode="" and m.adultPendingIdx=-1 and m.adultPendingCat=-1 and not m.adultUnlocked)
    OnPinVerifyButton(Reply(p))
    check_value("Late PIN confirmation cannot validate or open a route", 0, m.pinValidated)
    print "FAILURES=";m.failures
end sub
