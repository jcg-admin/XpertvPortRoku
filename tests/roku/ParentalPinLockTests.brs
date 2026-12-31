function v4a09() as Object
    return m.registry
end function
function v4a08(value as String) as String
    return "digest:" + value
end function
function FixtureClock() as Object
    return {AsSeconds:FixtureSeconds}
end function
function FixtureSeconds() as Integer
    return 100
end function
function RegExists(key as String) as Boolean
    return m.data.DoesExist(key)
end function
function RegRead(key as String) as String
    if not m.data.DoesExist(key) then return ""
    return m.data[key]
end function
function RegWrite(key as String, value as String) as Boolean
    if m.fail then return false
    m.data[key] = value
    return true
end function
function RegDelete(key as String) as Boolean
    if m.fail or m.deleteFailKey = key then return false
    if m.silentDeleteKey = key then return true
    m.data.Delete(key)
    return true
end function
function RegFlush() as Boolean
    if m.flushRejectOnce = true
        m.flushRejectOnce = false
        return false
    end if
    if m.restoreOnFlushKey <> invalid
        m.data[m.restoreOnFlushKey] = m.restoreOnFlushValue
        m.restoreOnFlushKey = invalid
    end if
    return not m.fail
end function
function v4a11(pin as String) as Boolean
    if m.migrationAllowed = true
        m.registry.data.pin_salt="salt"
        m.registry.data.pin_hash=v4a08("jglcustoms|pin|v2|salt|" + pin)
        m.registry.data.pin_version="2"
        m.registry.data.Delete("adult_pin")
        return true
    end if
    return false
end function
function GlobalHasField(key as String) as Boolean
    return m.DoesExist(key)
end function
function GlobalSetField(key as String, value as Dynamic) as Boolean
    m[key]=value
    return true
end function
function GlobalAddFields(fields as Object) as Boolean
    for each key in fields
        m[key]=fields[key]
    end for
    return true
end function
sub Fixture()
    m.global={HasField:GlobalHasField,SetField:GlobalSetField,AddFields:GlobalAddFields}
    m.parentalStorageUnavailable = false
    m.migrationAllowed = false
    m.registry = {data:{pin_salt:"salt",pin_hash:"digest:jglcustoms|pin|v2|salt|2468",pin_version:"2"},fail:false,Exists:RegExists,Read:RegRead,Write:RegWrite,Delete:RegDelete,Flush:RegFlush}
end sub
sub Main()
    m.failures = 0
    Fixture()
    check_value("Valid PIN when unlocked",true,v4a12("2468"))
    check_value("Wrong PIN when unlocked",false,v4a12("1357"))
    m.registry.data.lock_until = "125"
    check_value("Active lock remains enforced inside verification",false,v4a12("2468"))
    check_value("Active lock reports remaining time",25,v4a13())
    Fixture()
    m.registry.data.lock_until = "95"
    check_value("Expired lock permits correct PIN",true,v4a12("2468"))
    check_value("Expired lock retired",false,m.registry.Exists("lock_until"))
    Fixture()
    m.registry.data.lock_until="unreadable"
    check_value("Malformed lock never authorizes PIN",false,v4a12("2468"))
    check_value("Malformed lock preserved for diagnosis",true,m.registry.Exists("lock_until"))
    Fixture()
    m.registry.data.failed_count="unexpected"
    check_value("Corrupt attempt counter cannot clear lockout",true,v4a13()>0)
    Fixture()
    m.registry.data.failed_count="4"
    check_value("Fifth failure activates durable lock",30,v4a14())
    check_value("Lock still rejects correct PIN",false,v4a12("2468"))
    Fixture()
    m.registry.fail=true
    check_value("Failed persistence reports conservative lock",true,v4a14()>0)
    check_value("Failed persistence cannot authorize subsequent PIN",false,v4a12("2468"))
    ' Simula otro componente con el mismo nodo global pero sin estado local.
    m.parentalStorageUnavailable=false
    check_value("Shared storage failure rejects a second component",false,v4a12("2468"))
    Fixture()
    m.registry.data={}
    check_value("Only a readable empty parental registry permits first PIN setup",false,v4a10())
    Fixture()
    m.registry.data={adult_pin:"2468"}
    check_value("Failed legacy migration preserves the configured PIN route",true,v4a10() and m.registry.data.adult_pin="2468")
    check_value("Legacy migration failure cannot authorize an arbitrary PIN",false,v4a12("1357"))
    Fixture()
    m.registry.data={adult_pin:"damaged"}
    check_value("Malformed legacy marker does not authorize first PIN setup",true,v4a10())
    check_value("Malformed legacy credential cannot verify",false,v4a12("2468"))
    Fixture()
    m.registry.data={pin_hash:"digest:jglcustoms|pin|v2||2468"}
    check_value("Partial hash is an existing credential, not an empty registry",true,v4a10())
    check_value("Missing salt never verifies against a digest of an empty salt",false,v4a12("2468"))
    Fixture()
    m.registry.data={pin_hash:"digest:jglcustoms|pin|v2||2468",pin_salt:"",pin_version:"2"}
    check_value("Empty salt does not authorize a PIN",false,v4a12("2468"))
    Fixture()
    m.registry.data.pin_version="unknown"
    check_value("Unrecognized declared PIN format does not authorize a PIN",false,v4a12("2468"))
    Fixture()
    m.registry=invalid
    check_value("Unreadable parental registry cannot authorize first PIN setup",true,v4a10())
    check_value("Unreadable parental registry cannot authorize playback",false,v4a12("2468"))
    Fixture()
    m.registry.data={adult_pin:"2468"}
    m.migrationAllowed=true
    check_value("Successful legacy migration still requires the original PIN",false,v4a12("1357"))
    check_value("Migration preserves the exact credential and retires plaintext",true,v4a12("2468") and not m.registry.Exists("adult_pin"))
    Fixture()
    m.registry.data.Delete("pin_version")
    check_value("Historical v2 credential without version marker still verifies",true,v4a12("2468"))
    Fixture()
    m.registry.data={pin_version:"2"}
    check_value("Orphaned version marker cannot authorize first PIN setup",true,v4a10())
    if IncludeAttemptResetCases() then CheckAttemptReset()
    print "FAILURES="; m.failures
end sub

function SafeStr(x as Dynamic) as String
    if x=invalid then return ""
    return x.ToStr()
end function
function Tern(value as Boolean,yes as Dynamic,no as Dynamic) as Dynamic
    if value then return yes
    return no
end function
function PinSame(other as Object) as Boolean
    return m.id=other.id
end function
sub PinUnobserve(field as String)
    m.detached++
end sub
function ResetEventNode() as Object
    return m.dialog
end function
function ResetEventButton() as Integer
    return 0
end function
function ResetScene() as Object
    return m.scene
end function
sub PinScheduleReset(dlg as Object, message as String)
    m.resetNotices++
end sub
sub SettingsPinScheduleReset(dlg as Object, message as String)
    m.resetNotices++
end sub
sub UnlockAndOpenPending()
    m.unlocks++
end sub
sub PinCancel()
    m.cancels++
end sub
sub PinShowCreate()
end sub
sub ShowUiNotice(message as String)
    m.resetNotices++
end sub
sub CloseSettingsPin(dlg as Object)
    m.pinDlg=invalid
end sub
sub OpenPin(stage as String,title as String,message as String)
    m.opens++
end sub
sub RefreshParentalOptions()
end sub
sub ArrangeCounterDialog()
    Fixture()
    m.registry.data.failed_count="2"
    m.pinDlg={id:"active",pin:"2468",detached:0,IsSameNode:PinSame,UnobserveField:PinUnobserve,close:false}
    m.top={visible:true,scene:{dialog:m.pinDlg},GetScene:ResetScene}
    m.pinMode="verify"
    m.pinEntry1=""
    m.firstPin=""
    m.pinStage="current"
    m.unlocks=0 : m.opens=0 : m.cancels=0 : m.resetNotices=0
    m.status={}
end sub
function AcceptCounterDialog() as Object
    return {dialog:m.pinDlg,GetRoSGNode:ResetEventNode,GetData:ResetEventButton}
end function
sub CheckAttemptReset()
    ArrangeCounterDialog()
    OnPinVerifyButton(AcceptCounterDialog())
    check_value("Correct PIN with durable counter reset authorizes one playback request",true,m.unlocks=1 and m.pinDlg=invalid and not m.registry.Exists("failed_count"))
    ArrangeCounterDialog()
    m.registry.data.adult_pin="legacy-marker"
    m.registry.data.other_setting="keep"
    v4a15()
    check_value("Reset touches only attempt fields, preserving unrelated and legacy bytes",true,not m.registry.Exists("failed_count") and m.registry.data.adult_pin="legacy-marker" and m.registry.data.other_setting="keep" and m.registry.data.pin_salt="salt")
    for each failure in ["delete","silent-delete","flush","readback"]
        ArrangeCounterDialog()
        if failure="delete" then m.registry.deleteFailKey="failed_count"
        if failure="silent-delete" then m.registry.silentDeleteKey="failed_count"
        if failure="flush" then m.registry.flushRejectOnce=true
        if failure="readback"
            m.registry.restoreOnFlushKey="failed_count"
            m.registry.restoreOnFlushValue="2"
        end if
        OnPinVerifyButton(AcceptCounterDialog())
        check_value("Reset failure denies protected playback: "+failure,true,m.unlocks=0 and m.resetNotices=1 and ParentalStorageUnavailable())
        check_value("Reset failure retains attempts and credential: "+failure,true,m.registry.data.failed_count="2" and m.registry.data.pin_hash="digest:jglcustoms|pin|v2|salt|2468")
        m.parentalStorageUnavailable=false
        check_value("Shared storage failure denies subsequent component: "+failure,false,v4a12("2468"))
    end for
    ArrangeCounterDialog()
    m.registry.data.lock_until="95"
    m.registry.deleteFailKey="failed_count"
    check_value("Partial expired-lock retirement preserves both markers",true,v4a13()>0 and m.registry.data.failed_count="2" and m.registry.data.lock_until="95")
    ArrangeCounterDialog()
    m.registry.data.lock_until="95"
    m.registry.deleteFailKey="lock_until"
    check_value("Failure after deleting the first marker restores both expired-lock fields",true,v4a13()>0 and m.registry.data.failed_count="2" and m.registry.data.lock_until="95" and ParentalStorageUnavailable())
    ArrangeCounterDialog()
    m.registry.data.lock_until="125"
    v4a15()
    check_value("Reset alone cannot clear an active lock or attempt counter",true,m.registry.data.failed_count="2" and m.registry.data.lock_until="125" and v4a13()=25)
    ArrangeCounterDialog()
    m.registry.data.lock_until="95"
    m.registry.restoreOnFlushKey="lock_until"
    m.registry.restoreOnFlushValue="95"
    check_value("Expired lock readback failure never authorizes PIN",false,v4a12("2468"))
    ArrangeCounterDialog()
    m.registry.flushRejectOnce=true
    OnSettingsPinButton(AcceptCounterDialog())
    check_value("Settings cannot enter PIN replacement after reset failure",true,m.opens=0 and m.resetNotices=1 and ParentalStorageUnavailable())
    ArrangeCounterDialog()
    m.registry.flushRejectOnce=true
    m.pinMode="create_confirm"
    m.pinEntry1="2468"
    m.migrationAllowed=true
    OnPinCreateButton(AcceptCounterDialog())
    check_value("PIN persisted but failed reset cannot open protected content",true,m.unlocks=0 and m.pinDlg=invalid and m.cancels=1 and m.resetNotices=1 and ParentalStorageUnavailable())
    ArrangeCounterDialog()
    m.registry.flushRejectOnce=true
    m.pinStage="new2"
    m.firstPin="2468"
    m.migrationAllowed=true
    OnSettingsPinButton(AcceptCounterDialog())
    check_value("Settings cannot report full PIN success when reset was not verified",true,m.status.color="0xFF5A6EFF" and ParentalStorageUnavailable())
end sub
