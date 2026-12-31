function v4a01() as String : return "des-ede3" : end function
function v4a02(keyStr as String) as String
    if Len(keyStr) = 48 and v4a03(keyStr) then return LCase(keyStr)
    stripped = keyStr.Replace("-", "")
    rawBytes = CreateObject("roByteArray")
    rawBytes.FromBase64String(stripped)
    if rawBytes.Count() <> 24 then return ""
    return v4a07(rawBytes)
end function
function v4a03(s as String) as Boolean
    for i = 1 to Len(s)
        c = Mid(s, i, 1)
        isDigit = (c >= "0" and c <= "9")
        isLow   = (c >= "a" and c <= "f")
        isUp    = (c >= "A" and c <= "F")
        if not (isDigit or isLow or isUp) then return false
    end for
    return true
end function
function v4a04(jsonStr as String, keyStr as String) as String
    keyHex = v4a02(keyStr)
    if Len(keyHex) <> 48 then return ""
    cipher = CreateObject("roEVPCipher")
    if cipher = invalid then return ""
    if cipher.Setup(true, v4a01(), keyHex, "", 1) <> 0 then return ""
    plainBytes = CreateObject("roByteArray")
    plainBytes.FromAsciiString(jsonStr)
    encBytes = cipher.Process(plainBytes)
    if encBytes = invalid then return ""
    b64 = encBytes.ToBase64String()
    b64Bytes = CreateObject("roByteArray")
    b64Bytes.FromAsciiString(b64)
    return v4a07(b64Bytes)
end function
function v4a05(hexStr as String, keyStr as String) as String
    hexBytes = CreateObject("roByteArray")
    hexBytes.FromHexString(hexStr)
    if hexBytes.Count() = 0 then return ""
    b64 = hexBytes.ToAsciiString()
    encBytes = CreateObject("roByteArray")
    encBytes.FromBase64String(b64)
    keyHex = v4a02(keyStr)
    if Len(keyHex) <> 48 then return ""
    cipher = CreateObject("roEVPCipher")
    if cipher = invalid then return ""
    if cipher.Setup(false, v4a01(), keyHex, "", 1) <> 0 then return ""
    decBytes = cipher.Process(encBytes)
    if decBytes = invalid then return ""
    return decBytes.ToAsciiString()
end function
function v4a06(hex as String) as Object
    n = Len(hex)
    if n mod 2 <> 0 then return invalid
    ba = CreateObject("roByteArray")
    ba.SetResize(n / 2, true)
    for i = 0 to n - 1 step 2
        ba[i / 2] = Val("&H" + Mid(hex, i + 1, 2))
    end for
    return ba
end function
function v4a07(ba as Object) as String
    if ba = invalid then return ""
    valueType = Type(ba)
    if valueType = "String" or valueType = "roString"
        encoded = LCase(ba.ToStr())
        if Len(encoded) > 0 and Len(encoded) mod 2 = 0 and v4a03(encoded) then return encoded
        return ""
    end if
    hex = ""
    for i = 0 to ba.Count() - 1
        hex += Right("0" + StrI(ba[i], 16), 2)
    end for
    return hex
end function
function v4a08(value as String) as String
    bytes = CreateObject("roByteArray")
    bytes.FromAsciiString(value)
    digest = CreateObject("roEVPDigest")
    if digest = invalid or digest.Setup("sha256") <> 0 then return ""
    result = digest.Process(bytes)
    if result = invalid then return ""
    encoded = v4a07(result)
    if Len(encoded) <> 64 then return ""
    return encoded
end function
function v4a09() as Object
    return CreateObject("roRegistrySection", "rucotv_parental")
end function
function v4a10() as Boolean
    ' Esta consulta elige verificación o alta inicial, no prueba la credencial.
    ' Un registro inaccesible, parcial o legado nunca acredita ausencia de PIN.
    reg = v4a09()
    if reg = invalid or ParentalStorageUnavailable() then return true
    if reg.Exists("pin_hash") or reg.Exists("pin_salt") or reg.Exists("pin_version") then return true
    if reg.Exists("adult_pin")
        oldPin = reg.Read("adult_pin")
        if Len(oldPin) = 4 and ValidParentalCounter(oldPin) then v4a11(oldPin)
        return true
    end if
    return false
end function
function v4a11(pin as String) as Boolean
    if Len(pin) <> 4 or not ValidParentalCounter(pin) or ParentalStorageUnavailable() then return false
    di = CreateObject("roDeviceInfo")
    salt = ""
    if di <> invalid then salt = di.GetRandomUUID().Replace("-", "")
    if salt = "" then return false
    hash = v4a08("jglcustoms|pin|v2|" + salt + "|" + pin)
    if hash = "" then return false
    return PersistParentalPin(v4a09(), salt, hash)
end function
function PersistParentalPin(reg as Dynamic, salt as String, hash as String) as Boolean
    if reg = invalid then return false
    fields = ["pin_salt", "pin_hash", "pin_version", "adult_pin"]
    previous = {}
    for each key in fields
        if reg.Exists(key) then previous[key] = reg.Read(key)
    end for
    saved = reg.Write("pin_salt", salt)
    if saved then saved = reg.Write("pin_hash", hash)
    if saved then saved = reg.Write("pin_version", "2")
    if saved and reg.Exists("adult_pin") then saved = reg.Delete("adult_pin")
    expected = {pin_salt:salt,pin_hash:hash,pin_version:"2"}
    if saved then saved = ParentalPinFieldsMatch(reg,fields,expected)
    if saved then saved = reg.Flush()
    if saved then saved = ParentalPinFieldsMatch(reg,fields,expected)
    if saved then return true
    ' No confirmar una escritura parcial. Restaurar la configuración anterior.
    if not RestoreParentalPinFields(reg,fields,previous) then MarkParentalStorageUnavailable()
    return false
end function
function ParentalPinFieldsMatch(reg as Object, fields as Object, expected as Object) as Boolean
    for each key in fields
        if reg.Exists(key) <> expected.DoesExist(key) then return false
        if expected.DoesExist(key) and reg.Read(key) <> expected[key] then return false
    end for
    return true
end function
function RestoreParentalPinFields(reg as Object, fields as Object, previous as Object) as Boolean
    restored = true
    for each key in fields
        if previous.DoesExist(key)
            if not reg.Write(key, previous[key]) then restored = false
        else if reg.Exists(key)
            if not reg.Delete(key) then restored = false
        end if
    end for
    ' Nunca confirmar una restauración parcial en almacenamiento persistente.
    if restored then restored = ParentalPinFieldsMatch(reg,fields,previous)
    if restored then restored = reg.Flush()
    if restored then restored = ParentalPinFieldsMatch(reg,fields,previous)
    return restored
end function
function v4a12(pin as String) as Boolean
    if Len(pin) <> 4 or not ValidParentalCounter(pin) then return false
    if v4a13() > 0 then return false
    if not v4a10() or ParentalStorageUnavailable() then return false
    reg = v4a09()
    if reg = invalid then return false
    if not reg.Exists("pin_hash") or not reg.Exists("pin_salt") then return false
    if reg.Exists("pin_version") and reg.Read("pin_version") <> "2" then return false
    expected = reg.Read("pin_hash")
    salt = reg.Read("pin_salt")
    if expected = "" or salt = "" then return false
    actual = v4a08("jglcustoms|pin|v2|" + salt + "|" + pin)
    return actual <> "" and actual = expected
end function
function ValidParentalCounter(value as String) as Boolean
    if Len(value) = 0 or Len(value) > 10 then return false
    for index = 1 to Len(value)
        digit = Mid(value, index, 1)
        if digit < "0" or digit > "9" then return false
    end for
    return true
end function
function ParentalStorageUnavailable() as Boolean
    if m.parentalStorageUnavailable = true then return true
    if m.global = invalid then return false
    if not m.global.HasField("xprParentalStorageUnavailable") then return false
    return m.global.xprParentalStorageUnavailable = true
end function
sub MarkParentalStorageUnavailable()
    m.parentalStorageUnavailable = true
    if m.global = invalid then return
    if m.global.HasField("xprParentalStorageUnavailable")
        m.global.SetField("xprParentalStorageUnavailable", true)
    else
        m.global.AddFields({xprParentalStorageUnavailable:true})
    end if
end sub
function v4a13() as Integer
    reg = v4a09()
    if reg = invalid or ParentalStorageUnavailable() then return 30
    if reg.Exists("failed_count")
        countText = reg.Read("failed_count")
        if not ValidParentalCounter(countText) then return 30
        if Val(countText) > 4 then return 30
    end if
    if not reg.Exists("lock_until") then return 0
    untilText = reg.Read("lock_until")
    if not ValidParentalCounter(untilText) then return 30
    remain = Val(untilText) - CreateObject("roDateTime").AsSeconds()
    if remain <= 0
        if not v4a15() then return 30
        return 0
    end if
    if remain > 30 then return 30
    return remain
end function
function RestoreParentalAttemptFields(reg as Object, fields as Object, attempted as Object, previous as Object, expected as Object) as Boolean
    restored = true
    for each key in attempted
        if not ParentalPinFieldsMatch(reg, [key], previous)
            ' Una representación que no coincide con nuestra operación no
            ' pertenece a esta restauración, aunque el campo sea el mismo.
            if not ParentalPinFieldsMatch(reg, [key], expected)
                restored = false
            else
                if previous.DoesExist(key)
                    if not reg.Write(key, previous[key]) then restored = false
                else
                    if not reg.Delete(key) then restored = false
                end if
            end if
        end if
    end for
    ' No consolidar valores ajenos, incluso en campos sin cambios propios.
    if not restored or not ParentalPinFieldsMatch(reg, fields, previous) then return false
    if attempted.Count() = 0 then return true
    if not reg.Flush() then return false
    return ParentalPinFieldsMatch(reg, fields, previous)
end function

function CommitParentalAttemptFields(reg as Object, fields as Object, changes as Object, previous as Object, expected as Object) as Boolean
    current = {}
    for each key in previous
        current[key] = previous[key]
    end for
    attempted = []
    saved = ParentalPinFieldsMatch(reg, fields, current)
    for each key in changes
        if not saved then exit for
        if not ParentalPinFieldsMatch(reg, fields, current)
            saved = false
            exit for
        end if
        attempted.Push(key)
        if expected.DoesExist(key)
            saved = reg.Write(key, expected[key])
            current[key] = expected[key]
        else
            saved = reg.Delete(key)
            current.Delete(key)
        end if
        if saved then saved = ParentalPinFieldsMatch(reg, fields, current)
    end for
    if saved then saved = ParentalPinFieldsMatch(reg, fields, expected)
    if saved and attempted.Count() > 0 then saved = reg.Flush()
    if saved then saved = ParentalPinFieldsMatch(reg, fields, expected)
    if saved then return true
    ' La exclusión del runtime permanece aunque se confirme la restauración.
    RestoreParentalAttemptFields(reg, fields, attempted, previous, expected)
    MarkParentalStorageUnavailable()
    return false
end function

function v4a14() as Integer
    existingLock = v4a13()
    if existingLock > 0 then return existingLock
    reg = v4a09()
    if reg = invalid or ParentalStorageUnavailable()
        MarkParentalStorageUnavailable()
        return 30
    end if
    fields = ["failed_count", "lock_until"]
    previous = {}
    count = 0
    if reg.Exists("failed_count")
        value = reg.Read("failed_count")
        if not ValidParentalCounter(value) or Val(value) > 4
            MarkParentalStorageUnavailable()
            return 30
        end if
        previous.failed_count = value
        count = Val(value)
    end if
    ' Otro intento pudo bloquear el registro después de consultar su estado.
    ' No reemplazar ese bloqueo ni asumir que el contador anterior sigue vigente.
    if reg.Exists("lock_until") then return 30
    count = count + 1
    expected = {}
    if count >= 5
        expected.lock_until = (CreateObject("roDateTime").AsSeconds() + 30).ToStr()
        count = 0
    end if
    expected.failed_count = count.ToStr()
    changes = []
    if expected.DoesExist("lock_until") then changes.Push("lock_until")
    changes.Push("failed_count")
    if not CommitParentalAttemptFields(reg, fields, changes, previous, expected) then return 30
    return v4a13()
end function
function v4a15() as Boolean
    ' El permiso parental sólo continúa tras verificar el retiro persistente.
    reg = v4a09()
    if reg = invalid or ParentalStorageUnavailable()
        MarkParentalStorageUnavailable()
        return false
    end if
    fields = ["failed_count", "lock_until"]
    previous = {}
    for each key in fields
        if reg.Exists(key)
            value = reg.Read(key)
            if not ValidParentalCounter(value)
                MarkParentalStorageUnavailable()
                return false
            end if
            if key = "failed_count" and Val(value) > 4
                MarkParentalStorageUnavailable()
                return false
            end if
            if key = "lock_until" and Val(value) > CreateObject("roDateTime").AsSeconds() then return false
            previous[key] = value
        end if
    end for
    changes = []
    for each key in fields
        if previous.DoesExist(key) then changes.Push(key)
    end for
    return CommitParentalAttemptFields(reg, fields, changes, previous, {})
end function

function HasVodSeasonRestrictionShape(row as Object) as Boolean
    if Type(row) <> "roAssociativeArray" then return false
    ' Ausencia válida; un valor desconocido nunca equivale a contenido público.
    if row.isLock <> invalid
        lockType = LCase(Type(row.isLock))
        if lockType <> "boolean" and lockType <> "roboolean" then return false
    end if
    if row.restricted <> invalid
        kind = LCase(Type(row.restricted))
        if kind <> "string" and kind <> "rostring" and kind <> "integer" and kind <> "roint" and kind <> "rointeger" and kind <> "longinteger" and kind <> "rolonginteger" then return false
        value = SafeStr(row.restricted)
        if value <> "0" and value <> "1" then return false
    end if
    return true
end function
