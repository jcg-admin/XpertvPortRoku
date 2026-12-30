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
    if m.fail then return false
    m.data.Delete(key)
    return true
end function
function RegFlush() as Boolean
    return not m.fail
end function
function v4a11(pin as String) as Boolean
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
    print "FAILURES="; m.failures
end sub
