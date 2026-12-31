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
    if m.fail or m.writeFailKey = key then return false
    if m.silentWriteKey = key then return true
    m.data[key] = value
    if m.replaceAfterWriteKey <> invalid
        m.data[m.replaceAfterWriteKey] = m.replaceAfterWriteValue
        m.replaceAfterWriteKey = invalid
    end if
    return true
end function
function RegDelete(key as String) as Boolean
    if m.fail or m.deleteFailKey = key then return false
    if m.silentDeleteKey = key then return true
    m.data.Delete(key)
    if m.replaceAfterDeleteKey <> invalid
        m.data[m.replaceAfterDeleteKey] = m.replaceAfterDeleteValue
        m.replaceAfterDeleteKey = invalid
    end if
    return true
end function
function RegFlush() as Boolean
    if m.flushRejectOnce = true
        m.flushRejectOnce = false
        if m.failRollback then m.fail = true
        return false
    end if
    if m.restoreOnFlushKey <> invalid
        m.data[m.restoreOnFlushKey] = m.restoreOnFlushValue
        m.restoreOnFlushKey = invalid
    end if
    if m.removeOnFlushKey <> invalid
        m.data.Delete(m.removeOnFlushKey)
        m.removeOnFlushKey=invalid
    end if
    if not m.fail then m.durable = FormatJson(m.data)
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
    if IncludeAttemptWriteCases() then CheckAttemptWrite()
    if IncludeAttemptOwnershipCases() then CheckAttemptOwnership()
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

sub CheckAttemptWrite()
    ArrangeCounterDialog()
    m.pinDlg.pin="1357"
    OnPinVerifyButton(AcceptCounterDialog())
    check_value("Wrong PIN records exactly one verified attempt without unlocking",true,m.unlocks=0 and m.resetNotices=1 and m.registry.data.failed_count="3" and not ParentalStorageUnavailable())
    Fixture()
    m.registry.silentWriteKey="failed_count"
    check_value("Silent first-attempt write is a conservative lock, not no wait",30,v4a14())
    check_value("Silent first attempt preserves absent counter and blocks further PIN",true,not m.registry.Exists("failed_count") and ParentalStorageUnavailable() and not v4a12("2468"))
    ArrangeCounterDialog()
    m.pinDlg.pin="1357"
    m.registry.silentWriteKey="failed_count"
    OnPinVerifyButton(AcceptCounterDialog())
    check_value("Home wrong PIN with silent write permits no subsequent access",true,m.unlocks=0 and m.resetNotices=1 and ParentalStorageUnavailable() and not v4a12("2468"))
    ArrangeCounterDialog()
    m.pinDlg.pin="1357"
    m.registry.silentWriteKey="failed_count"
    OnSettingsPinButton(AcceptCounterDialog())
    check_value("Settings wrong PIN with silent write permits no subsequent replacement",true,m.opens=0 and m.resetNotices=1 and ParentalStorageUnavailable() and not v4a12("2468"))
    for each failure in ["silent-count","silent-lock","failed-count","flush","readback-count","readback-lock"]
        Fixture()
        m.registry.data.failed_count="4"
        m.registry.data.adult_pin="private-legacy"
        m.registry.data.other_setting="keep"
        if failure="silent-count" then m.registry.silentWriteKey="failed_count"
        if failure="silent-lock" then m.registry.silentWriteKey="lock_until"
        if failure="failed-count" then m.registry.writeFailKey="failed_count"
        if failure="flush" then m.registry.flushRejectOnce=true
        if failure="readback-count"
            m.registry.restoreOnFlushKey="failed_count"
            m.registry.restoreOnFlushValue="4"
        end if
        if failure="readback-lock" then m.registry.removeOnFlushKey="lock_until"
        check_value("Unverified fifth attempt reports conservative wait: "+failure,30,v4a14())
        check_value("Unverified attempt restores original counters and credential: "+failure,true,m.registry.data.failed_count="4" and not m.registry.Exists("lock_until") and m.registry.data.pin_hash="digest:jglcustoms|pin|v2|salt|2468" and m.registry.data.adult_pin="private-legacy" and m.registry.data.other_setting="keep")
        m.parentalStorageUnavailable=false
        check_value("Unverified attempt blocks another component: "+failure,true,ParentalStorageUnavailable() and not v4a12("2468"))
    end for
    Fixture()
    m.registry.data.failed_count="4"
    m.registry.flushRejectOnce=true
    m.registry.failRollback=true
    check_value("Rollback storage failure does not unblock PIN",true,v4a14()=30 and ParentalStorageUnavailable() and not v4a12("2468") and m.registry.data.pin_hash="digest:jglcustoms|pin|v2|salt|2468")
    Fixture()
    m.registry.data.failed_count="2"
    m.registry.restoreOnFlushKey="lock_until"
    m.registry.restoreOnFlushValue="125"
    check_value("Unexpected lock readback is preserved rather than deleted as our write",true,v4a14()=30 and m.registry.data.failed_count="2" and m.registry.data.lock_until="125" and ParentalStorageUnavailable())
    Fixture()
    m.registry.data.failed_count="4"
    check_value("Verified fifth attempt records both lock and reset count",true,v4a14()=30 and m.registry.data.failed_count="0" and m.registry.data.lock_until="130" and not ParentalStorageUnavailable())
    check_value("Active lock cannot be extended or reset by another wrong attempt",true,v4a14()=30 and m.registry.data.failed_count="0" and m.registry.data.lock_until="130")
end sub


sub RestartAttemptFixture()
    ' Releer únicamente la última representación que el doble hizo persistente.
    m.registry.data = ParseJson(m.registry.durable)
    m.parentalStorageUnavailable = false
    m.global = {HasField:GlobalHasField,SetField:GlobalSetField,AddFields:GlobalAddFields}
end sub

sub CheckAttemptOwnership()
    for each expired in [false,true]
        ArrangeCounterDialog()
        label = "absent"
        if expired
            m.registry.data.lock_until = "95"
            label = "expired"
        end if
        m.registry.restoreOnFlushKey = "lock_until"
        m.registry.restoreOnFlushValue = "125"
        check_value("Reset rejects a new active lock: "+label,true,not v4a15() and ParentalStorageUnavailable())
        check_value("Reset preserves the replacement lock: "+label,"125",m.registry.data.lock_until)
        check_value("Reset denies another component: "+label,true,ParentalStorageUnavailable() and not v4a12("2468"))
        RestartAttemptFixture()
        check_value("Replacement lock survives fresh runtime: "+label,true,v4a13()=25 and not v4a12("2468"))
    end for

    Fixture()
    m.registry.data.failed_count = "4"
    m.registry.restoreOnFlushKey = "lock_until"
    m.registry.restoreOnFlushValue = "125"
    check_value("Fifth write rejects a replaced active lock",true,v4a14()=30 and ParentalStorageUnavailable())
    check_value("Fifth write preserves the replacement lock","125",m.registry.data.lock_until)
    RestartAttemptFixture()
    check_value("Fifth write replacement remains locked after restart",true,v4a13()=25 and not v4a12("2468"))

    ArrangeCounterDialog()
    m.registry.restoreOnFlushKey = "failed_count"
    m.registry.restoreOnFlushValue = "4"
    check_value("Reset preserves a newer counter",true,not v4a15() and m.registry.data.failed_count="4" and ParentalStorageUnavailable())
    RestartAttemptFixture()
    check_value("Newer counter remains after reloading","4",m.registry.data.failed_count)

    Fixture()
    m.registry.data.failed_count = "2"
    m.registry.restoreOnFlushKey = "failed_count"
    m.registry.restoreOnFlushValue = "4"
    check_value("Attempt write preserves a newer counter",true,v4a14()=30 and m.registry.data.failed_count="4" and ParentalStorageUnavailable())
    RestartAttemptFixture()
    check_value("Attempt replacement remains after reloading","4",m.registry.data.failed_count)

    ArrangeCounterDialog()
    m.registry.data.lock_until = "95"
    m.registry.replaceAfterDeleteKey = "lock_until"
    m.registry.replaceAfterDeleteValue = "125"
    check_value("Reset stops before deleting a replaced lock",true,not v4a15() and m.registry.data.lock_until="125" and ParentalStorageUnavailable())
    check_value("Reset restores its deleted counter only","2",m.registry.data.failed_count)

    Fixture()
    m.registry.data.failed_count = "4"
    m.registry.replaceAfterWriteKey = "failed_count"
    m.registry.replaceAfterWriteValue = "3"
    check_value("Fifth write stops before changing a replaced counter",true,v4a14()=30 and m.registry.data.failed_count="3" and ParentalStorageUnavailable())
    check_value("Fifth write restores only its lock",false,m.registry.Exists("lock_until"))
end sub
