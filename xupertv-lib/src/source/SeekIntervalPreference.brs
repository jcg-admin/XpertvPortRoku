function SeekIntervalPreference() as Integer
    reg = CreateObject("roRegistrySection", "xuper_prefs")
    if reg = invalid then return 15
    if not reg.Exists("seek_interval_seconds") then return 15
    value = reg.Read("seek_interval_seconds")
    if value = "10" then return 10
    if value = "30" then return 30
    if value = "60" then return 60
    return 15
end function

function SaveSeekIntervalPreference(seconds as Dynamic) as Boolean
    kind = Type(seconds)
    if kind <> "Integer" and kind <> "roInt" and kind <> "roInteger" and kind <> "LongInteger" and kind <> "roLongInteger" then return false
    if seconds <> 10 and seconds <> 15 and seconds <> 30 and seconds <> 60 then return false
    reg = CreateObject("roRegistrySection", "xuper_prefs")
    if reg = invalid then return false
    hadPrevious = reg.Exists("seek_interval_seconds")
    previous = ""
    if hadPrevious then previous = reg.Read("seek_interval_seconds")
    if not reg.Write("seek_interval_seconds", seconds.ToStr()) then return false
    if reg.Flush() then return true
    ' Un guardado fallido no debe cambiar la preferencia en memoria.
    if hadPrevious
        reg.Write("seek_interval_seconds", previous)
    else
        reg.Delete("seek_interval_seconds")
    end if
    reg.Flush()
    return false
end function
